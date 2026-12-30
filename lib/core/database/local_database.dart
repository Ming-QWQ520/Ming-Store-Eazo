import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// 本地 SQLite：下载记录（Library）与翻译缓存。
class LocalDatabase {
  LocalDatabase({String? databasePath}) : _customPath = databasePath;

  static const String _fileName = 'ming_store.db';
  static const int _version = 1;

  static const String downloadTable = 'download_records';
  static const String translationTable = 'translation_cache';

  final String? _customPath;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final path = _customPath ?? p.join(await getDatabasesPath(), _fileName);
    final db = await openDatabase(
      path,
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $downloadTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner TEXT NOT NULL,
            repo TEXT NOT NULL,
            tag TEXT NOT NULL,
            asset_name TEXT NOT NULL,
            file_path TEXT NOT NULL,
            size_bytes INTEGER NOT NULL,
            sha256 TEXT NOT NULL,
            downloaded_at INTEGER NOT NULL,
            download_url TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE UNIQUE INDEX idx_download_unique
          ON $downloadTable (owner, repo, asset_name)
        ''');
        await db.execute('''
          CREATE TABLE $translationTable (
            cache_key TEXT PRIMARY KEY,
            translated_text TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
      },
    );
    _database = db;
    return db;
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null) await db.close();
  }
}
