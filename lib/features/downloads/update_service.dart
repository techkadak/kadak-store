import 'package:dio/dio.dart';

import '../../core/logging/app_logger.dart';

/// Kadak Store ka apna version — pubspec se milta rakho.
abstract final class KadakVersion {
  static const current = '6.1.0';
  static const currentCode = 60001;
}

class SelfUpdateInfo {
  const SelfUpdateInfo({
    required this.version,
    required this.changelog,
    required this.apkUrl,
    required this.apkSizeBytes,
    required this.releaseUrl,
    this.apkSha256,
  });

  final String version;
  final String changelog;
  final String? apkUrl;
  final int? apkSizeBytes;
  final String releaseUrl;
  final String? apkSha256;
}

/// GitHub Releases se Kadak Store self-update check — asal API, fake nahi.
class UpdateService {
  UpdateService([Dio? dio]) : _dio = dio ?? Dio();
  final Dio _dio;

  static const _latestReleaseUrl =
      'https://api.github.com/repos/techkadak/kadak-store/releases/latest';

  /// Naya version ho toh info, warna null. Network fail par bhi null
  /// (galat update pop-up kabhi nahi dikhta).
  Future<SelfUpdateInfo?> checkSelfUpdate({String? installedVersion}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        _latestReleaseUrl,
        options: Options(
          headers: {'Accept': 'application/vnd.github+json'},
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
      final data = response.data;
      if (data == null) return null;
      final tag = (data['tag_name'] as String? ?? '').replaceFirst('v', '');
      final installed = installedVersion ?? KadakVersion.current;
      if (tag.isEmpty || !isNewer(tag, installed)) return null;
      String? apkUrl;
      int? apkSize;
      String? apkSha256;
      String? checksumUrl;
      for (final asset in (data['assets'] as List? ?? const [])) {
        if (asset is! Map<String, dynamic>) continue;
        final name = asset['name'] as String? ?? '';
        if (name.endsWith('.apk') && apkUrl == null) {
          apkUrl = asset['browser_download_url'] as String?;
          apkSize = (asset['size'] as num?)?.toInt();
          apkSha256 = parseSha256Digest(asset['digest'] as String?);
        } else if (name.endsWith('.apk.sha256')) {
          checksumUrl = asset['browser_download_url'] as String?;
        }
      }
      // GitHub digest na mile toh release ki .sha256 file se lo —
      // bina checksum ke kharab mili-juli file pakadna mushkil tha.
      if (apkSha256 == null && checksumUrl != null) {
        try {
          final checksum = await _dio.get<String>(
            checksumUrl,
            options: Options(receiveTimeout: const Duration(seconds: 15)),
          );
          apkSha256 = parseChecksumText(checksum.data ?? '');
        } catch (_) {
          // Checksum na mile toh size+APK structure check phir bhi hoga.
        }
      }
      return SelfUpdateInfo(
        version: tag,
        changelog: data['body'] as String? ?? '',
        apkUrl: apkUrl,
        apkSizeBytes: apkSize,
        releaseUrl: data['html_url'] as String? ?? '',
        apkSha256: apkSha256,
      );
    } catch (e) {
      AppLogger.error('Self-update check fail', e);
      return null;
    }
  }

  static String? parseSha256Digest(String? digest) {
    if (digest == null) return null;
    final match = RegExp(
      r'^(?:sha256:)?([0-9a-fA-F]{64})$',
    ).firstMatch(digest.trim());
    return match?.group(1)?.toLowerCase();
  }

  static String? parseChecksumText(String text) {
    final match = RegExp(r'\b([0-9a-fA-F]{64})\b').firstMatch(text);
    return match?.group(1)?.toLowerCase();
  }

  /// Semver compare — '4.3.0' > '4.2.0'.
  static bool isNewer(String candidate, String current) {
    List<int> parts(String v) => v
        .split(RegExp(r'[-+]'))
        .first
        .split('.')
        .map((p) => int.tryParse(p) ?? 0)
        .toList();
    final a = parts(candidate);
    final b = parts(current);
    for (var i = 0; i < 3; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av > bv;
    }
    return false;
  }
}
