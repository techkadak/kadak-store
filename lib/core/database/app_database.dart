import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local database schema (Phase 1 foundation).
/// Migration support ke saath — schema badle toh user data nahi udta.
class AppDatabase {
  AppDatabase._(this._db);
  final Database _db;
  Database get db => _db;

  static const schemaVersion = 1;

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'kadak_store.db'),
      version: schemaVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE downloads(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            slug TEXT NOT NULL,
            name TEXT NOT NULL,
            version TEXT,
            url TEXT NOT NULL,
            file_path TEXT,
            total_bytes INTEGER,
            downloaded_bytes INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'queued',
            created_at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE notifications(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            slug TEXT,
            is_read INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE collections(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            created_at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE collection_apps(
            collection_id INTEGER NOT NULL,
            slug TEXT NOT NULL,
            PRIMARY KEY(collection_id, slug)
          )''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Aage ke schema changes yahan step-by-step migration se aayenge.
      },
    );
    return AppDatabase._(db);
  }
}
