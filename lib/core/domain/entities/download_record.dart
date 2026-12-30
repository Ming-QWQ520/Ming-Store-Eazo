/// Library 中一条本地已下载记录。
class DownloadRecord {
  const DownloadRecord({
    required this.id,
    required this.owner,
    required this.repo,
    required this.tag,
    required this.assetName,
    required this.filePath,
    required this.sizeBytes,
    required this.sha256,
    required this.downloadedAt,
    required this.downloadUrl,
  });

  factory DownloadRecord.fromMap(Map<String, Object?> map) => DownloadRecord(
        id: (map['id'] as int?) ?? 0,
        owner: map['owner'] as String? ?? '',
        repo: map['repo'] as String? ?? '',
        tag: map['tag'] as String? ?? '',
        assetName: map['asset_name'] as String? ?? '',
        filePath: map['file_path'] as String? ?? '',
        sizeBytes: (map['size_bytes'] as int?) ?? 0,
        sha256: map['sha256'] as String? ?? '',
        downloadedAt: map['downloaded_at'] is int
            ? DateTime.fromMillisecondsSinceEpoch(map['downloaded_at'] as int, isUtc: true)
            : (map['downloaded_at'] is String
                ? (DateTime.tryParse(map['downloaded_at'] as String) ?? DateTime.now())
                : DateTime.now()),
        downloadUrl: map['download_url'] as String? ?? '',
      );

  final int id;
  final String owner;
  final String repo;
  final String tag;
  final String assetName;
  final String filePath;
  final int sizeBytes;
  final String sha256;
  final DateTime downloadedAt;
  final String downloadUrl;

  String get fullName => '$owner/$repo';

  Map<String, Object?> toMap() => {
        if (id != 0) 'id': id,
        'owner': owner,
        'repo': repo,
        'tag': tag,
        'asset_name': assetName,
        'file_path': filePath,
        'size_bytes': sizeBytes,
        'sha256': sha256,
        'downloaded_at': downloadedAt.millisecondsSinceEpoch,
        'download_url': downloadUrl,
      };

  DownloadRecord copyWith({
    int? id,
    String? owner,
    String? repo,
    String? tag,
    String? assetName,
    String? filePath,
    int? sizeBytes,
    String? sha256,
    DateTime? downloadedAt,
    String? downloadUrl,
  }) =>
      DownloadRecord(
        id: id ?? this.id,
        owner: owner ?? this.owner,
        repo: repo ?? this.repo,
        tag: tag ?? this.tag,
        assetName: assetName ?? this.assetName,
        filePath: filePath ?? this.filePath,
        sizeBytes: sizeBytes ?? this.sizeBytes,
        sha256: sha256 ?? this.sha256,
        downloadedAt: downloadedAt ?? this.downloadedAt,
        downloadUrl: downloadUrl ?? this.downloadUrl,
      );
}

/// 一条可下载的 Release 资产（下载任务的输入）。
class DownloadRequest {
  const DownloadRequest({
    required this.owner,
    required this.repo,
    required this.tag,
    required this.assetName,
    required this.downloadUrl,
    required this.sizeBytes,
    this.expectedSha256,
  });

  final String owner;
  final String repo;
  final String tag;
  final String assetName;
  final String downloadUrl;
  final int sizeBytes;
  final String? expectedSha256;

  String get repoKey => '$owner/$repo';

  /// 文件名规则：owner_repo_filename.ext
  String get localFileName {
    final safeOwner = owner.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final safeRepo = repo.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final safeAsset = assetName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return '${safeOwner}_${safeRepo}_$safeAsset';
  }
}
