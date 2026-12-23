import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/logging/app_logger.dart';
import '../../shared/models/catalog_app.dart';

enum DownloadStatus {
  preparing,
  queued,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

/// Ek download task — asal bytes/speed, fake progress kabhi nahi.
class DownloadTask {
  DownloadTask({
    required this.slug,
    required this.name,
    required this.url,
    this.version,
    this.totalBytes,
    this.downloadedBytes = 0,
    this.status = DownloadStatus.queued,
    this.filePath,
    this.error,
    this.iconUrl,
    this.expectedSha256,
    this.failureReason,
  });

  final String slug;
  final String name;
  String url;
  final String? version;
  int? totalBytes;
  int downloadedBytes;
  DownloadStatus status;
  String? filePath;
  String? error;
  final String? iconUrl;
  String? expectedSha256;
  String? failureReason;
  double speedBytesPerSecond = 0;

  Duration? get eta {
    final total = totalBytes;
    if (total == null || speedBytesPerSecond <= 0) return null;
    final remaining = total - downloadedBytes;
    if (remaining <= 0) return Duration.zero;
    return Duration(seconds: (remaining / speedBytesPerSecond).ceil());
  }

  double? get fraction => (totalBytes != null && totalBytes! > 0)
      ? (downloadedBytes / totalBytes!).clamp(0.0, 1.0)
      : null;

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'name': name,
    'url': url,
    'version': version,
    'totalBytes': totalBytes,
    'downloadedBytes': downloadedBytes,
    'status': status.name,
    'filePath': filePath,
    'iconUrl': iconUrl,
    'expectedSha256': expectedSha256,
    'failureReason': failureReason,
  };

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'failed';
    var status = DownloadStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => DownloadStatus.failed,
    );
    // App band hone par chal raha download asal mein ruka hua hai.
    if (status == DownloadStatus.downloading ||
        status == DownloadStatus.preparing ||
        status == DownloadStatus.queued) {
      status = DownloadStatus.paused;
    }
    return DownloadTask(
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String? ?? '',
      url: json['url'] as String? ?? '',
      version: json['version'] as String?,
      totalBytes: (json['totalBytes'] as num?)?.toInt(),
      downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
      status: status,
      filePath: json['filePath'] as String?,
      iconUrl: json['iconUrl'] as String?,
      expectedSha256: json['expectedSha256'] as String?,
      failureReason: json['failureReason'] as String?,
    );
  }
}

/// Download manager — dio stream, Range resume, pause/cancel/retry.
/// Background download Android limit ki wajah se foreground service bina
/// guarantee nahi; app khula rehne par chalta hai, pause par partial file
/// bachi rehti hai aur resume wahi se aage badhta hai.
class DownloadManager extends ChangeNotifier {
  DownloadManager({Dio? dio, this.onPersist, this.downloadDirectoryProvider})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              headers: {
                'User-Agent': 'KadakStore/5.7 (Android; Tech Kadak)',
                'Accept': 'application/vnd.android.package-archive, */*',
              },
            ),
          );

  final Dio _dio;
  final Future<Directory> Function()? downloadDirectoryProvider;
  final Future<void> Function(List<Map<String, dynamic>>)? onPersist;
  final List<DownloadTask> tasks = [];
  final Map<String, CancelToken> _tokens = {};
  final Map<String, int> _runIds = {};
  bool installInProgress = false;

  void setInstallInProgress(bool value) {
    if (installInProgress == value) return;
    installInProgress = value;
    notifyListeners();
  }

  static bool apkFileReady(String? path) {
    if (path == null || path.isEmpty) return false;
    try {
      final file = File(path);
      return file.existsSync() && file.lengthSync() > 0;
    } catch (_) {
      return false;
    }
  }

  /// Har slug+version+URL ki alag file. Pehle sirf slug naam tha, isliye
  /// purani version ki poori file par naye update ka tail jud jaata tha
  /// aur 100% par package invalid banta tha — yahi asal wajah thi.
  static String fileNameFor({
    required String slug,
    String? version,
    required String url,
  }) {
    String safe(String value) =>
        value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    // FNV-1a — URL badle toh file bhi badle, purana partial reuse na ho.
    var hash = 0x811c9dc5;
    for (final unit in url.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    final v = (version == null || version.isEmpty) ? 'latest' : safe(version);
    return '${safe(slug)}-$v-${hash.toRadixString(16).padLeft(8, '0')}.apk';
  }

  static String? _basename(String path) => path.split(RegExp(r'[/\\]')).last;

  /// File asal APK hai ya nahi — exact size, PK head, ZIP central
  /// directory mein AndroidManifest.xml, aur checksum (ho toh).
  /// Galti par wajah ka code, sahi ho toh null.
  static Future<String?> validateApkFile(
    File file, {
    int? expectedBytes,
    String? expectedSha256,
  }) async {
    if (!await file.exists()) return 'missing';
    final length = await file.length();
    if (length <= 0) return 'missing';
    if (expectedBytes != null && expectedBytes > 0 && length != expectedBytes) {
      return 'size_mismatch';
    }
    final raf = await file.open();
    try {
      final head = await raf.read(4);
      if (head.length < 4 ||
          head[0] != 0x50 ||
          head[1] != 0x4B ||
          head[2] != 0x03 ||
          head[3] != 0x04) {
        return 'not_apk';
      }
      // End-of-central-directory dhoondho (comment 64KB tak ho sakta hai).
      final tailLength = length < 66000 ? length : 66000;
      await raf.setPosition(length - tailLength);
      final tail = await raf.read(tailLength);
      var eocd = -1;
      for (var i = tail.length - 22; i >= 0; i--) {
        if (tail[i] == 0x50 &&
            tail[i + 1] == 0x4B &&
            tail[i + 2] == 0x05 &&
            tail[i + 3] == 0x06) {
          final commentLength = tail[i + 20] | (tail[i + 21] << 8);
          if (i + 22 + commentLength == tail.length) {
            eocd = i;
            break;
          }
        }
      }
      if (eocd < 0) return 'invalid_zip';
      int u16(int o) => tail[o] | (tail[o + 1] << 8);
      int u32(int o) =>
          tail[o] |
          (tail[o + 1] << 8) |
          (tail[o + 2] << 16) |
          (tail[o + 3] << 24);
      final entries = u16(eocd + 10);
      final cdSize = u32(eocd + 12);
      final cdOffset = u32(eocd + 16);
      final eocdPosition = length - tailLength + eocd;
      if (entries == 0 ||
          cdOffset < 0 ||
          cdSize <= 0 ||
          cdOffset + cdSize != eocdPosition) {
        return 'invalid_zip';
      }
      // Central directory parse karke AndroidManifest.xml pakka karo.
      // Mili-juli (purana prefix + naya tail) file yahin pakdi jaati hai.
      await raf.setPosition(cdOffset);
      final cd = await raf.read(cdSize);
      if (cd.length != cdSize) return 'invalid_zip';
      var pos = 0;
      var foundManifest = false;
      for (var entry = 0; entry < entries; entry++) {
        if (pos + 46 > cd.length ||
            cd[pos] != 0x50 ||
            cd[pos + 1] != 0x4B ||
            cd[pos + 2] != 0x01 ||
            cd[pos + 3] != 0x02) {
          return 'invalid_zip';
        }
        int c16(int o) => cd[o] | (cd[o + 1] << 8);
        int c32(int o) =>
            cd[o] | (cd[o + 1] << 8) | (cd[o + 2] << 16) | (cd[o + 3] << 24);
        final nameLength = c16(pos + 28);
        final extraLength = c16(pos + 30);
        final commentLength = c16(pos + 32);
        final localOffset = c32(pos + 42);
        if (localOffset < 0 || localOffset >= cdOffset) {
          return 'invalid_zip';
        }
        final nameEnd = pos + 46 + nameLength;
        if (nameEnd > cd.length) return 'invalid_zip';
        final name = String.fromCharCodes(cd.sublist(pos + 46, nameEnd));
        if (name == 'AndroidManifest.xml') foundManifest = true;
        pos = nameEnd + extraLength + commentLength;
      }
      if (!foundManifest || pos != cd.length) return 'invalid_zip';
    } finally {
      await raf.close();
    }
    final expected = expectedSha256?.trim().toLowerCase();
    if (expected != null && expected.isNotEmpty) {
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString().toLowerCase() != expected) {
        return 'checksum_mismatch';
      }
    }
    return null;
  }

  static String failureMessage(String reason) => switch (reason) {
    'size_mismatch' =>
      'Download ki file ka size server wale size se match nahi hua. '
          'Galat file delete kar di hai — Retry dabao, saaf download hoga.',
    'checksum_mismatch' =>
      'Download ki file ka checksum match nahi hua, matlab file beech '
          'mein kharab ho gayi. Galat file delete kar di hai — Retry '
          'dabao, saaf download hoga.',
    'not_apk' || 'invalid_zip' || 'invalid_apk' =>
      'Download hui file asal APK nahi nikli (purani/adhoori file se '
          'mil gayi thi). Galat file delete kar di hai — Retry dabao, '
          'saaf download hoga.',
    'range_mismatch' =>
      'Server ne resume galat jagah se bheja, isliye file kharab ho '
          'sakti thi. Purani file saaf kar di hai — Retry dabao.',
    'missing' => 'APK file nahi mili. Dobara download karo.',
    _ => 'Download fail hua. Dobara try karo.',
  };

  void restore(List<Map<String, dynamic>> history) {
    final byKey = <String, DownloadTask>{};
    for (final task in history.map(DownloadTask.fromJson)) {
      final key = '${task.slug}|${task.version ?? ''}';
      final old = byKey[key];
      if (old == null ||
          (task.status == DownloadStatus.completed &&
              old.status != DownloadStatus.completed)) {
        byKey[key] = task;
      }
    }
    for (final task in byKey.values) {
      // Purana shared-naam wala file (slug.apk) kisi bhi version ka ho
      // sakta hai — us par bharosa kabhi nahi. Delete karke saaf retry.
      final path = task.filePath;
      if (path != null &&
          path.isNotEmpty &&
          _basename(path) !=
              fileNameFor(
                slug: task.slug,
                version: task.version,
                url: task.url,
              )) {
        try {
          final legacy = File(path);
          if (legacy.existsSync()) legacy.deleteSync();
        } catch (_) {}
        task.status = DownloadStatus.failed;
        task.failureReason = 'invalid_apk';
        task.error =
            'Purani mili-juli download file saaf kar di hai. Retry '
            'dabao, is version ki file saaf download hogi.';
        task.downloadedBytes = 0;
        task.filePath = null;
        continue;
      }
      // Completed likha ho par APK file gayab/size galat ho toh Install
      // dead/invalid hota tha — failed bana do taaki Retry dikhe.
      if (task.status == DownloadStatus.completed) {
        var ready = apkFileReady(task.filePath);
        if (ready &&
            task.totalBytes != null &&
            task.totalBytes! > 0 &&
            task.filePath != null) {
          try {
            ready = File(task.filePath!).lengthSync() == task.totalBytes;
          } catch (_) {
            ready = false;
          }
        }
        if (!ready) {
          task.status = DownloadStatus.failed;
          task.failureReason = 'size_mismatch';
          task.error = failureMessage('size_mismatch');
          task.downloadedBytes = 0;
          task.filePath = null;
        }
      }
    }
    tasks
      ..clear()
      ..addAll(byKey.values);
    notifyListeners();
  }

  String? pendingInstallPath;

  Future<void> _persist() async {
    await onPersist?.call(tasks.map((t) => t.toJson()).toList());
  }

  DownloadTask? taskFor(String slug, {String? version}) {
    for (final t in tasks) {
      if (t.slug == slug && (version == null || t.version == version)) {
        return t;
      }
    }
    return null;
  }

  Future<File> _fileFor(DownloadTask task) async {
    // Support directory (files/) — file_paths.xml ke files-path se match
    // karta hai, isliye FileProvider installer ko URI de pata hai.
    // Documents folder (app_flutter/) root mismatch se install fail hota tha.
    final downloads =
        await downloadDirectoryProvider?.call() ??
        Directory('${(await getApplicationSupportDirectory()).path}/downloads');
    if (!await downloads.exists()) await downloads.create(recursive: true);
    return File(
      '${downloads.path}/${fileNameFor(slug: task.slug, version: task.version, url: task.url)}',
    );
  }

  /// Catalog app ka direct APK download shuru karo.
  void startApp(CatalogApp app, {bool forceFresh = false}) {
    if (!app.hasDirectApk) return;
    startTask(
      slug: app.slug,
      name: app.name,
      url: app.apkUrl!,
      version: app.latestVersion,
      totalBytes: app.apkSizeBytes,
      iconUrl: app.iconUrl,
      expectedSha256: app.apkSha256,
      forceFresh: forceFresh,
    );
  }

  /// Duplicate slug+version task kabhi nahi; chal raha wapas.
  /// Completed bhi pehle validate hota hai — kharab file completed
  /// bankar installer tak kabhi nahi jayegi.
  DownloadTask startTask({
    required String slug,
    required String name,
    required String url,
    String? version,
    int? totalBytes,
    String? iconUrl,
    String? expectedSha256,
    bool forceFresh = false,
  }) {
    for (final t in tasks) {
      if (t.slug == slug && t.version == version) {
        if (t.status == DownloadStatus.downloading ||
            t.status == DownloadStatus.preparing) {
          return t;
        }
        final changed =
            t.url != url ||
            (totalBytes != null && t.totalBytes != totalBytes) ||
            (expectedSha256 != null && t.expectedSha256 != expectedSha256);
        t.url = url;
        if (totalBytes != null) t.totalBytes = totalBytes;
        if (expectedSha256 != null) t.expectedSha256 = expectedSha256;
        t.error = null;
        t.failureReason = null;
        unawaited(_run(t, forceFresh: forceFresh || changed));
        return t;
      }
    }
    final task = DownloadTask(
      slug: slug,
      name: name,
      url: url,
      version: version,
      totalBytes: totalBytes,
      iconUrl: iconUrl,
      expectedSha256: expectedSha256,
      status: DownloadStatus.preparing,
    );
    tasks.insert(0, task);
    notifyListeners();
    unawaited(_run(task, forceFresh: forceFresh));
    return task;
  }

  void resume(DownloadTask task) {
    if (task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.preparing) {
      return;
    }
    task.error = null;
    unawaited(_run(task));
  }

  /// Galat file wali fail par retry hamesha saaf fresh download;
  /// network fail par partial se resume.
  void retry(DownloadTask task) {
    if (task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.preparing) {
      return;
    }
    const corrupt = {
      'size_mismatch',
      'checksum_mismatch',
      'not_apk',
      'invalid_zip',
      'invalid_apk',
      'range_mismatch',
      'missing',
    };
    task.error = null;
    unawaited(_run(task, forceFresh: corrupt.contains(task.failureReason)));
    task.failureReason = null;
  }

  void pause(DownloadTask task) {
    _runIds[task.slug] = (_runIds[task.slug] ?? 0) + 1;
    _tokens[task.slug]?.cancel('paused');
    task.status = DownloadStatus.paused;
    task.speedBytesPerSecond = 0;
    notifyListeners();
    _persist();
  }

  Future<void> cancel(DownloadTask task) async {
    _runIds[task.slug] = (_runIds[task.slug] ?? 0) + 1;
    _tokens[task.slug]?.cancel('cancelled');
    task.status = DownloadStatus.cancelled;
    task.speedBytesPerSecond = 0;
    final file = await _fileFor(task);
    if (await file.exists()) await file.delete();
    final stored = task.filePath;
    if (stored != null && stored != file.path) {
      try {
        final old = File(stored);
        if (await old.exists()) await old.delete();
      } catch (_) {}
    }
    task.downloadedBytes = 0;
    task.filePath = null;
    notifyListeners();
    await _persist();
  }

  Future<void> remove(DownloadTask task) async {
    _runIds[task.slug] = (_runIds[task.slug] ?? 0) + 1;
    _tokens[task.slug]?.cancel('removed');
    tasks.remove(task);
    notifyListeners();
    await _persist();
  }

  /// Completed downloads ki APK files + records saaf karo (Cleaner).
  /// Sirf Kadak Store ke apne download folder ki files; user ki koi
  /// file nahi chhuti. Kitne records hate, woh return hota hai.
  Future<int> clearCompleted() async {
    final completed = tasks
        .where((t) => t.status == DownloadStatus.completed)
        .toList();
    for (final task in completed) {
      final path = task.filePath;
      if (path != null && path.isNotEmpty) {
        try {
          final file = File(path);
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
      tasks.remove(task);
    }
    if (completed.isNotEmpty) {
      notifyListeners();
      await _persist();
    }
    return completed.length;
  }

  Future<void> _run(DownloadTask task, {bool forceFresh = false}) async {
    final runId = (_runIds[task.slug] ?? 0) + 1;
    _runIds[task.slug] = runId;
    bool isCurrent() => _runIds[task.slug] == runId;
    final file = await _fileFor(task);
    if (!isCurrent()) return;
    // Stored path purana/shared naam ho toh woh file kabhi reuse nahi.
    final stored = task.filePath;
    if (stored != null && stored != file.path) {
      try {
        final old = File(stored);
        if (await old.exists()) await old.delete();
      } catch (_) {}
      forceFresh = true;
    }
    task.filePath = file.path;

    Future<void> deleteFile() async {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }

    if (forceFresh) await deleteFile();

    var freshRestartUsed = false;
    var networkRetries = 0;
    const maxNetworkRetries = 3;
    while (true) {
      var existing = 0;
      if (await file.exists()) existing = await file.length();
      final expected = task.totalBytes;

      // Poori file pehle se hai — network se pehle validate karo.
      // Sahi ho toh completed, galat ho toh delete + saaf download.
      if (existing > 0 && expected != null && expected > 0) {
        if (existing == expected) {
          final problem = await _validate(task, file);
          if (!isCurrent()) return;
          if (problem == null) {
            task.downloadedBytes = existing;
            task.status = DownloadStatus.completed;
            task.error = null;
            task.failureReason = null;
            task.speedBytesPerSecond = 0;
            notifyListeners();
            await _persist();
            return;
          }
          await deleteFile();
          existing = 0;
          freshRestartUsed = true;
        } else if (existing > expected) {
          // Expected se badi file pakki galat hai (purani mili-juli).
          await deleteFile();
          existing = 0;
          freshRestartUsed = true;
        }
      }
      if (existing > 0) {
        // Partial ka head hi APK jaisa na ho toh resume bekaar hai.
        try {
          final raf = await file.open();
          final head = await raf.read(4);
          await raf.close();
          final isZip =
              head.length >= 4 &&
              head[0] == 0x50 &&
              head[1] == 0x4B &&
              head[2] == 0x03 &&
              head[3] == 0x04;
          if (!isZip) {
            await deleteFile();
            existing = 0;
            freshRestartUsed = true;
          }
        } catch (_) {
          await deleteFile();
          existing = 0;
          freshRestartUsed = true;
        }
      }

      task.downloadedBytes = existing;
      task.status = DownloadStatus.downloading;
      task.error = null;
      task.failureReason = null;
      notifyListeners();
      await _persist();

      final token = CancelToken();
      _tokens[task.slug] = token;
      final stopwatch = Stopwatch()..start();
      var lastBytes = existing;
      var lastMs = 0;
      String? restartReason;
      String? networkRetryReason;
      // Net atke (chunk aana band) toh hamesha latka na rahe — 45s
      // khamoshi par cancel karke partial se dobara resume hota hai.
      Timer? stallTimer;
      void armStallTimer() {
        stallTimer?.cancel();
        stallTimer = Timer(const Duration(seconds: 45), () {
          if (isCurrent()) token.cancel('stall');
        });
      }

      armStallTimer();
      try {
        final response = await _dio.get<ResponseBody>(
          task.url,
          options: Options(
            responseType: ResponseType.stream,
            headers: {
              'User-Agent': 'KadakStore/5.7 (Android; Tech Kadak)',
              'Accept': 'application/vnd.android.package-archive, */*',
              if (existing > 0) 'Range': 'bytes=$existing-',
            },
            followRedirects: true,
            maxRedirects: 8,
          ),
          cancelToken: token,
        );
        final body = response.data!;
        var resumed = false;
        if (existing > 0 && response.statusCode == 206) {
          // Content-Range pakka check — galat jagah se aaya tail purani
          // file par judna hi package-invalid ki wajah tha.
          final range = body.headers['content-range']?.first ?? '';
          final match = RegExp(
            r'bytes\s+(\d+)-(\d+)/(\d+|\*)',
          ).firstMatch(range);
          final contentLength =
              int.tryParse(body.headers['content-length']?.first ?? '') ?? 0;
          final start = match == null ? -1 : int.parse(match.group(1)!);
          final end = match == null ? -1 : int.parse(match.group(2)!);
          final total = (match == null || match.group(3) == '*')
              ? null
              : int.parse(match.group(3)!);
          final rangeOk =
              match != null &&
              start == existing &&
              end >= start &&
              (contentLength == 0 || contentLength == end - start + 1) &&
              (total == null ||
                  task.totalBytes == null ||
                  total == task.totalBytes);
          if (!rangeOk) {
            restartReason = 'range_mismatch';
          } else {
            resumed = true;
            if (total != null) task.totalBytes = total;
          }
        }
        if (restartReason == null) {
          if (!resumed) {
            existing = 0;
            task.downloadedBytes = 0;
            lastBytes = 0;
          }
          final contentLength =
              int.tryParse(body.headers['content-length']?.first ?? '') ?? 0;
          final expectedWritten = contentLength > 0
              ? existing + contentLength
              : null;
          if (contentLength > 0) task.totalBytes = expectedWritten;

          final sink = file.openWrite(
            mode: resumed ? FileMode.append : FileMode.write,
          );
          try {
            await for (final chunk in body.stream) {
              if (!isCurrent()) break;
              sink.add(chunk);
              armStallTimer();
              task.downloadedBytes += chunk.length;
              final nowMs = stopwatch.elapsedMilliseconds;
              if (nowMs - lastMs >= 500) {
                task.speedBytesPerSecond =
                    (task.downloadedBytes - lastBytes) *
                    1000 /
                    (nowMs - lastMs);
                lastBytes = task.downloadedBytes;
                lastMs = nowMs;
                notifyListeners();
              }
            }
            await sink.flush();
          } finally {
            await sink.close();
          }
          if (!isCurrent()) return;

          final written = await file.exists() ? await file.length() : 0;
          if (expectedWritten != null && written < expectedWritten) {
            if (networkRetries < maxNetworkRetries) {
              networkRetryReason = 'incomplete';
            } else {
              task.status = DownloadStatus.failed;
              task.failureReason = 'incomplete';
              task.error =
                  'Download adhoora raha ($written / $expectedWritten '
                  'bytes). Retry dabao, wahi se aage badhega.';
              task.speedBytesPerSecond = 0;
            }
          } else if (expectedWritten != null && written > expectedWritten) {
            restartReason = 'size_mismatch';
          } else {
            // Complete tabhi jab size + checksum + APK structure +
            // Android package check sab pass hon.
            final problem = await _validate(task, file);
            if (!isCurrent()) return;
            if (problem != null) {
              restartReason = problem;
            } else {
              task.downloadedBytes = written;
              if (task.totalBytes == null || task.totalBytes == 0) {
                task.totalBytes = written;
              }
              task.status = DownloadStatus.completed;
              task.error = null;
              task.failureReason = null;
              task.speedBytesPerSecond = 0;
            }
          }
        }
      } on DioException catch (e) {
        if (!isCurrent()) return;
        final code = e.response?.statusCode;
        final isStall = CancelToken.isCancel(e);
        if (code == 416 && existing > 0) {
          // Range file se aage ka hai — purani file saaf karke fresh.
          restartReason = 'range_mismatch';
        }
        final isNetwork =
            restartReason == null &&
            (isStall ||
                e.type == DioExceptionType.connectionError ||
                e.type == DioExceptionType.connectionTimeout ||
                e.type == DioExceptionType.receiveTimeout ||
                e.type == DioExceptionType.sendTimeout ||
                code == 408 ||
                code == 429 ||
                (code != null && code >= 500));
        if (isNetwork && networkRetries < maxNetworkRetries) {
          // Net atka/gira toh haar nahi — partial file se khud resume.
          networkRetryReason = isStall ? 'stall' : 'network';
        } else if (isStall) {
          task.status = DownloadStatus.failed;
          task.failureReason = 'stall';
          task.error =
              'Internet bahut slow/atka hua hai, download aage nahi '
              'badh raha. Net theek karke Retry dabao — partial file '
              'se hi aage badhega.';
          task.speedBytesPerSecond = 0;
        } else {
          task.status = DownloadStatus.failed;
          task.failureReason = code != null ? 'http_$code' : 'network';
          task.error = code != null
              ? 'Server ne download roka (HTTP $code). Thodi der baad '
                    'Retry karo; phir bhi na ho toh Official Page se lo.'
              : 'Download fail hua (${e.type.name}). Internet check '
                    'karke Retry karo — partial file se hi aage badhega.';
          task.speedBytesPerSecond = 0;
          AppLogger.error('Download fail ${task.slug}', e);
        }
      } catch (e) {
        if (!isCurrent()) return;
        task.status = DownloadStatus.failed;
        task.failureReason = 'unknown';
        task.error = 'Download fail hua. Dobara try karo.';
        task.speedBytesPerSecond = 0;
        AppLogger.error('Download fail ${task.slug}', e);
      }

      stallTimer?.cancel();
      if (networkRetryReason != null && isCurrent()) {
        networkRetries++;
        task.status = DownloadStatus.downloading;
        task.error =
            'Connection atka, dobara try kar raha hoon '
            '($networkRetries/$maxNetworkRetries)…';
        task.speedBytesPerSecond = 0;
        notifyListeners();
        await _persist();
        await Future<void>.delayed(Duration(seconds: 2 * networkRetries));
        if (!isCurrent()) return;
        continue;
      }
      if (restartReason != null && isCurrent()) {
        // Galat file hamesha delete. Ek baar khud saaf download dobara;
        // dusri baar wajah screen par, Retry bhi fresh hi karega.
        await deleteFile();
        task.downloadedBytes = 0;
        task.speedBytesPerSecond = 0;
        if (!freshRestartUsed) {
          freshRestartUsed = true;
          task.status = DownloadStatus.downloading;
          task.error = null;
          notifyListeners();
          await _persist();
          continue;
        }
        task.status = DownloadStatus.failed;
        task.failureReason = restartReason;
        task.error = failureMessage(restartReason);
        task.filePath = null;
      }
      break;
    }

    if (isCurrent()) {
      _tokens.remove(task.slug);
      notifyListeners();
      await _persist();
    }
  }

  /// Dart validation + Android package archive check (native ho toh).
  Future<String?> _validate(DownloadTask task, File file) async {
    final problem = await validateApkFile(
      file,
      expectedBytes: task.totalBytes,
      expectedSha256: task.expectedSha256,
    );
    if (problem != null) return problem;
    final nativeOk = await InstallerChannel.validateApk(file.path);
    if (nativeOk == false) return 'invalid_apk';
    return null;
  }
}

/// Android official installer handoff — Kotlin FileProvider channel.
/// Silent install kabhi nahi; user Android dialog mein confirm karta hai.
abstract final class InstallerChannel {
  static const _channel = MethodChannel('kadak_store/installer');

  /// APK install dialog kholo. Permission na ho toh settings khulti hai
  /// aur false milta hai.
  /// Installer khula ya nahi + asal wajah (missing / invalid_apk /
  /// no_permission / no_installer / fileprovider / stage_failed).
  static Future<({bool ok, String reason})> installApk(String filePath) async {
    try {
      final result = await _channel.invokeMethod<Object?>('installApk', {
        'path': filePath,
      });
      if (result is Map) {
        return (
          ok: result['ok'] == true,
          reason: result['reason']?.toString() ?? 'unknown',
        );
      }
      if (result is bool) {
        return (ok: result, reason: result ? 'opened' : 'unknown');
      }
      return (ok: false, reason: 'unknown');
    } on PlatformException catch (e) {
      AppLogger.error('Install handoff fail', e);
      return (ok: false, reason: 'platform_error');
    } on MissingPluginException {
      return (ok: false, reason: 'no_installer');
    }
  }

  /// Downloaded APK file manager/viewer mein kholo (Open File).
  /// Android package archive se asal APK check. Channel na ho toh
  /// null (unknown) — Dart ZIP/checksum check tab bhi chalta hai.
  static Future<bool?> validateApk(String filePath) async {
    try {
      return await _channel.invokeMethod<bool>('validateApk', {
        'path': filePath,
      });
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openApkFile(String filePath) async {
    try {
      return await _channel.invokeMethod<bool>('openApkFile', {
            'path': filePath,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Downloaded APK Android share sheet se bhejo.
  static Future<bool> shareApk(String filePath, String name) async {
    try {
      return await _channel.invokeMethod<bool>('shareApk', {
            'path': filePath,
            'name': name,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openInstallSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openInstallSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> appVersion() async {
    try {
      return await _channel.invokeMethod<String>('appVersion');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> canInstall() async {
    try {
      return await _channel.invokeMethod<bool>('canInstall') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> apkPackage(String filePath) async {
    try {
      return await _channel.invokeMethod<String>('apkPackage', {
        'path': filePath,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<({bool installed, String? version, bool launchable})?>
  installedState(String packageName) async {
    try {
      final result = await _channel.invokeMethod<Object?>('installedState', {
        'package': packageName,
      });
      if (result is Map) {
        return (
          installed: result['installed'] == true,
          version: result['version']?.toString(),
          launchable: result['launchable'] == true,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('openApp', {
            'package': packageName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> uninstallApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('uninstallApp', {
            'package': packageName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> installedVersion(String packageName) async {
    try {
      return await _channel.invokeMethod<String>('installedVersion', {
        'package': packageName,
      });
    } catch (_) {
      return null;
    }
  }
}
