import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/configuration/app_config.dart';
import '../../shared/models/catalog_app.dart';
import '../errors/failure.dart';
import '../logging/app_logger.dart';

/// Catalog fetch + offline cache. Cache purana ho toh bhi asal data hi
/// dikhta hai, generatedAt ke saath — nakli listing kabhi nahi banti.
class CatalogApi {
  CatalogApi([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );

  final Dio _dio;

  Future<File> _cacheFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/catalog-cache.json');
  }

  Future<Catalog> fetchCatalog() async {
    try {
      final response = await _dio.get<String>(
        AppConfig.production.catalogUrl,
        options: Options(responseType: ResponseType.plain),
      );
      final body = response.data;
      if (body == null || body.isEmpty) throw const ServerFailure();
      final catalog = Catalog.fromJson(
        jsonDecode(body) as Map<String, dynamic>,
      );
      if (catalog.apps.isEmpty) throw const ParseFailure();
      try {
        await (await _cacheFile()).writeAsString(body);
      } catch (e) {
        AppLogger.error('Catalog cache save nahi hua', e);
      }
      return catalog;
    } on Failure {
      rethrow;
    } catch (e) {
      AppLogger.error('Catalog fetch fail, cache try kar rahe hain', e);
      try {
        final cache = await _cacheFile();
        if (await cache.exists()) {
          return Catalog.fromJson(
            jsonDecode(await cache.readAsString()) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        // Cache bhi nahi — neeche asal error jayega.
      }
      throw const NetworkFailure();
    }
  }
}
