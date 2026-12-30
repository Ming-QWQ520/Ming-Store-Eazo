import '../domain/entities/download_record.dart';
import '../domain/entities/release_entities.dart';
import '../domain/repositories/github_repository.dart';
import 'hash_verifier.dart';

/// 更新检测结果。
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.release,
    required this.asset,
    required this.currentTag,
    required this.hasUpdate,
    this.expectedSha256,
  });

  final ReleaseInfo release;
  final ReleaseAsset asset;

  /// 本地已有版本（尚未下载过则为空字符串）。
  final String currentTag;
  final bool hasUpdate;

  /// GitHub 提供的校验值（资产 digest 或 checksums 文件解析结果）。
  final String? expectedSha256;

  String get latestTag => release.tagName;

  String? get releasedAt => release.publishedAt?.toIso8601String();

  DownloadRequest toRequest({required String owner, required String repo}) => DownloadRequest(
        owner: owner,
        repo: repo,
        tag: release.tagName,
        assetName: asset.name,
        downloadUrl: asset.downloadUrl,
        sizeBytes: asset.size,
        expectedSha256: expectedSha256,
      );
}

/// 更新检测：查询最新 Release、挑出安装包、解析校验值。
class UpdateService {
  const UpdateService({required GitHubRepository repository}) : _repository = repository;

  final GitHubRepository _repository;

  /// 返回 null 表示仓库没有任何 Release。
  Future<UpdateCheckResult?> checkUpdate({
    required String owner,
    required String repo,
    String? currentTag,
  }) async {
    final release = await _repository.fetchLatestRelease(owner: owner, repo: repo);
    if (release == null) return null;
    final asset = release.primaryAsset;
    if (asset == null) return null;
    final expected = await resolveExpectedSha256(release, asset);
    final localTag = currentTag ?? '';
    return UpdateCheckResult(
      release: release,
      asset: asset,
      currentTag: localTag,
      hasUpdate: localTag.isEmpty || localTag != release.tagName,
      expectedSha256: expected,
    );
  }

  /// 校验值优先取资产自带的 `digest`，其次取 Release 中的 checksums 文件。
  Future<String?> resolveExpectedSha256(ReleaseInfo release, ReleaseAsset asset) async {
    final digest = asset.sha256;
    if (digest != null) return digest;
    final checksumAsset = release.checksumAsset;
    if (checksumAsset == null) return null;
    final text = await _repository.fetchReleaseAssetText(checksumAsset.downloadUrl);
    if (text == null || text.trim().isEmpty) return null;
    final parsed = HashVerifier.parseChecksumText(text, asset.name);
    if (parsed != null) return parsed;
    // 只有单个条目且没有写文件名时，退化为取第一条哈希
    for (final line in text.split('\n')) {
      final line_ = line.trim();
      if (line_.isEmpty) continue;
      final candidate = HashVerifier.normalize(line_.split(RegExp(r'\s+')).first);
      if (RegExp(r'^[0-9a-f]{64}$').hasMatch(candidate)) return candidate;
    }
    return null;
  }
}
