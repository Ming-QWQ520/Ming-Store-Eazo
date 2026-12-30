import 'package:sqflite/sqflite.dart';

import '../database/local_database.dart';
import '../domain/entities/download_record.dart';
import '../domain/repositories/library_repository.dart';

/// sqflite 实现的 Library 仓库。
class SqliteLibraryRepository implements LibraryRepository {
  SqliteLibraryRepository(this._database);

  final LocalDatabase _database;

  @override
  Future<List<DownloadRecord>> listRecords() async {
    final db = await _database.database;
    final rows = await db.query(
      LocalDatabase.downloadTable,
      orderBy: 'downloaded_at DESC',
    );
    return rows.map(DownloadRecord.fromMap).toList(growable: false);
  }

  @override
  Future<DownloadRecord> saveRecord(DownloadRecord record) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      await txn.delete(
        LocalDatabase.downloadTable,
        where: 'owner = ? AND repo = ? AND asset_name = ?',
        whereArgs: [record.owner, record.repo, record.assetName],
      );
      final id = await txn.insert(LocalDatabase.downloadTable, record.toMap());
      return record.copyWith(id: id);
    });
  }

  @override
  Future<void> deleteRecord(int id) async {
    final db = await _database.database;
    await db.delete(LocalDatabase.downloadTable, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteRecordsOfRepo(String owner, String repo) async {
    final db = await _database.database;
    await db.delete(
      LocalDatabase.downloadTable,
      where: 'owner = ? AND repo = ?',
      whereArgs: [owner, repo],
    );
  }
}

/// sqflite 实现的翻译缓存。
class SqliteTranslationCache implements TranslationCache {
  SqliteTranslationCache(this._database);

  final LocalDatabase _database;

  @override
  Future<String?> read(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      LocalDatabase.translationTable,
      columns: ['translated_text'],
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['translated_text'] as String?;
  }

  @override
  Future<void> write(String key, String value) async {
    final db = await _database.database;
    await db.insert(
      LocalDatabase.translationTable,
      {
        'cache_key': key,
        'translated_text': value,
        'created_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> clear() async {
    final db = await _database.database;
    await db.delete(LocalDatabase.translationTable);
  }
}
