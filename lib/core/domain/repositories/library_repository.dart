import '../entities/download_record.dart';

/// Library（已下载文件）持久化接口。
abstract class LibraryRepository {
  Future<List<DownloadRecord>> listRecords();

  /// 以 (owner, repo, assetName) 为唯一键保存记录，返回带上新 id 的记录。
  Future<DownloadRecord> saveRecord(DownloadRecord record);

  Future<void> deleteRecord(int id);

  Future<void> deleteRecordsOfRepo(String owner, String repo);
}

/// 翻译结果缓存接口。
abstract class TranslationCache {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> clear();
}

/// 本地内存实现（测试与降级用）。
class InMemoryLibraryRepository implements LibraryRepository {
  final List<DownloadRecord> _records = [];
  int _nextId = 1;

  @override
  Future<List<DownloadRecord>> listRecords() async => List.unmodifiable(_records);

  @override
  Future<DownloadRecord> saveRecord(DownloadRecord record) async {
    _records.removeWhere(
      (item) =>
          item.owner == record.owner &&
          item.repo == record.repo &&
          item.assetName == record.assetName,
    );
    final saved = record.copyWith(id: _nextId++);
    _records.add(saved);
    return saved;
  }

  @override
  Future<void> deleteRecord(int id) async {
    _records.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> deleteRecordsOfRepo(String owner, String repo) async {
    _records.removeWhere((item) => item.owner == owner && item.repo == repo);
  }
}

/// 内存翻译缓存（测试用）。
class InMemoryTranslationCache implements TranslationCache {
  final Map<String, String> _cache = {};

  @override
  Future<String?> read(String key) async => _cache[key];

  @override
  Future<void> write(String key, String value) async {
    _cache[key] = value;
  }

  @override
  Future<void> clear() async => _cache.clear();
}
