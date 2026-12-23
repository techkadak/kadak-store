import 'dart:async';
import 'dart:io';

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
  });

  final String slug;
  final String name;
  final String url;
  final String? version;
  int? totalBytes;
  int downloadedBytes;
  DownloadStatus status;
  String? filePath;
  String? error;
  final String? iconUrl;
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
    );
  }
}

/// Download manager — dio stream, Range resume, pause/cancel/retry.
/// Background download Android limit ki wajah se foreground service bina
/// guarantee nahi; app khula rehne par chalta hai, pause par partial file
/// bachi rehti hai aur resume wahi se aage badhta hai.
class DownloadManager extends ChangeNotifier {
  DownloadManager({Dio? dio, this.onPersist}) : _dio = dio ?? Dio();

  final Dio _dio;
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
    // Completed likha ho par APK file gayab ho toh Install button dead
    // lagta tha — aisi task ko failed bana do taaki Retry dikhe.
    for (final task in byKey.values) {
      if (task.status == DownloadStatus.completed &&
          !apkFileReady(task.filePath)) {
        task.status = DownloadStatus.failed;
        task.error = 'APK file nahi mili. Dobara download karo.';
        task.downloadedBytes = 0;
        task.filePath = null;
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
    final dir = await getApplicationSupportDirectory();
    final downloads = Directory('${dir.path}/downloads');
    if (!await downloads.exists()) await downloads.create(recursive: true);
    final safe = task.slug.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${downloads.path}/$safe.apk');
  }

  /// Catalog app ka direct APK download shuru karo.
  void startApp(CatalogApp app) {
    if (!app.hasDirectApk) return;
    startTask(
      slug: app.slug,
      name: app.name,
      url: app.apkUrl!,
      version: app.latestVersion,
      totalBytes: app.apkSizeBytes,
      iconUrl: app.iconUrl,
    );
  }

  /// Duplicate slug+version task kabhi nahi; chal raha/completed wapas.
  DownloadTask startTask({
    required String slug,
    required String name,
    required String url,
    String? version,
    int? totalBytes,
    String? iconUrl,
  }) {
    for (final t in tasks) {
      if (t.slug == slug && t.version == version) {
        if (t.status == DownloadStatus.downloading ||
            t.status == DownloadStatus.preparing) {
          return t;
        }
        if (t.status == DownloadStatus.completed && apkFileReady(t.filePath)) {
          return t;
        }
        if (t.status == DownloadStatus.completed) {
          t.downloadedBytes = 0;
          t.filePath = null;
        }
        t.error = null;
        unawaited(_run(t));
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
      status: DownloadStatus.preparing,
    );
    tasks.insert(0, task);
    notifyListeners();
    unawaited(_run(task));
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

  void retry(DownloadTask task) => resume(task);

  void pause(DownloadTask task) {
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

  Future<void> _run(DownloadTask task) async {
    final runId = (_runIds[task.slug] ?? 0) + 1;
    _runIds[task.slug] = runId;
    bool isCurrent() => _runIds[task.slug] == runId;
    final file = await _fileFor(task);
    if (!isCurrent()) return;
    task.filePath = file.path;
    var existing = 0;
    if (await file.exists()) existing = await file.length();
    task.downloadedBytes = existing;
    task.status = DownloadStatus.downloading;
    task.error = null;
    notifyListeners();
    await _persist();

    final token = CancelToken();
    _tokens[task.slug] = token;
    final stopwatch = Stopwatch()..start();
    var lastBytes = existing;
    var lastMs = 0;

    try {
      final response = await _dio.get<ResponseBody>(
        task.url,
        options: Options(
          responseType: ResponseType.stream,
          headers: existing > 0 ? {'Range': 'bytes=$existing-'} : null,
          followRedirects: true,
        ),
        cancelToken: token,
      );
      final body = response.data!;
      // Server Range na mane (200) toh shuru se likho.
      final resumed = response.statusCode == 206 && existing > 0;
      if (!resumed) {
        existing = 0;
        task.downloadedBytes = 0;
        lastBytes = 0;
      }
      final contentLength =
          int.tryParse(body.headers['content-length']?.first ?? '') ?? 0;
      if (contentLength > 0) task.totalBytes = existing + contentLength;

      final sink = file.openWrite(
        mode: resumed ? FileMode.append : FileMode.write,
      );
      try {
        await for (final chunk in body.stream) {
          if (!isCurrent()) break;
          sink.add(chunk);
          task.downloadedBytes += chunk.length;
          final nowMs = stopwatch.elapsedMilliseconds;
          if (nowMs - lastMs >= 500) {
            task.speedBytesPerSecond =
                (task.downloadedBytes - lastBytes) * 1000 / (nowMs - lastMs);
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
      // Asal APK ZIP hota hai (PK magic). HTML error page download
      // hokar "completed" ban jata tha aur installer khulta hi nahi tha.
      if (await file.exists()) {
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
          task.status = DownloadStatus.failed;
          task.error =
              'Download hui file asal APK nahi hai. Retry karo, phir bhi '
              'na ho toh Official Page se lo.';
          task.speedBytesPerSecond = 0;
          task.downloadedBytes = 0;
          try {
            await file.delete();
          } catch (_) {}
          return;
        }
      }
      final written = await file.exists() ? await file.length() : 0;
      if (written <= 0 ||
          (task.totalBytes != null &&
              task.totalBytes! > 0 &&
              written < task.totalBytes!)) {
        task.status = DownloadStatus.failed;
        task.error = 'Download adhoora raha. Retry karo.';
        task.speedBytesPerSecond = 0;
        return;
      }
      task.downloadedBytes = written;
      task.status = DownloadStatus.completed;
      task.speedBytesPerSecond = 0;
      if (task.totalBytes == null || task.totalBytes == 0) {
        task.totalBytes = task.downloadedBytes;
      }
    } on DioException catch (e) {
      if (!isCurrent()) return;
      if (CancelToken.isCancel(e)) {
        if (task.status == DownloadStatus.downloading) {
          task.status = DownloadStatus.paused;
        }
      } else {
        task.status = DownloadStatus.failed;
        task.error = 'Download fail hua. Internet check karke retry karo.';
        AppLogger.error('Download fail ${task.slug}', e);
      }
      task.speedBytesPerSecond = 0;
    } catch (e) {
      if (!isCurrent()) return;
      task.status = DownloadStatus.failed;
      task.error = 'Download fail hua. Dobara try karo.';
      task.speedBytesPerSecond = 0;
      AppLogger.error('Download fail ${task.slug}', e);
    } finally {
      // Purani run nayi run ka token/status na bigade (pause→resume race
      // se button beech mein dead ho jata tha).
      if (isCurrent()) {
        _tokens.remove(task.slug);
        notifyListeners();
        await _persist();
      }
    }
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
