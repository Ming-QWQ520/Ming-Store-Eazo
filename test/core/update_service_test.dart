import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/entities/release_entities.dart';
import 'package:ming_store/core/download/update_service.dart';

import '../helpers/fakes.dart';

ReleaseInfo buildRelease({
  String tag = 'v0.2.0',
  List<ReleaseAsset>? assets,
}) {
  return ReleaseInfo(
    id: 1,
    tagName: tag,
    name: tag,
    body: 'release notes',
    publishedAt: DateTime.utc(2026, 12, 29),
    htmlUrl: 'https://github.com/o/r/releases/tag/$tag',
    isPrerelease: false,
    isDraft: false,
    assets: assets ??
        [
          ReleaseAsset(
            id: 1,
            name: 'ming-store-release.apk',
            downloadUrl: 'https://github.com/o/r/releases/download/$tag/ming-store-release.apk',
            size: 1000,
            contentType: 'application/vnd.android.package-archive',
            digest: 'sha256:${'a' * 64}',
          ),
        ],
  );
}

void main() {
  group('UpdateService', () {
    test('本地 tag 与最新一致时 hasUpdate 为 false', () async {
      final repo = FakeGitHubRepository()..latestRelease = buildRelease();
      final service = UpdateService(repository: repo);
      final result = await service.checkUpdate(owner: 'o', repo: 'r', currentTag: 'v0.2.0');
      expect(result, isNotNull);
      expect(result!.hasUpdate, isFalse);
      expect(result.expectedSha256, 'a' * 64);
    });

    test('本地 tag 不一致时 hasUpdate 为 true，并带上资产与哈希', () async {
      final repo = FakeGitHubRepository()..latestRelease = buildRelease();
      final service = UpdateService(repository: repo);
      final result = await service.checkUpdate(owner: 'o', repo: 'r', currentTag: 'v0.1.0');
      expect(result!.hasUpdate, isTrue);
      expect(result.latestTag, 'v0.2.0');
      expect(result.asset.name, 'ming-store-release.apk');
      expect(result.toRequest(owner: 'o', repo: 'r').expectedSha256, 'a' * 64);
    });

    test('资产没有 digest 时从 checksums 文件解析哈希', () async {
      final release = buildRelease(assets: [
        ReleaseAsset(
          id: 1,
          name: 'ming-store-release.apk',
          downloadUrl: 'https://github.com/o/r/releases/download/v0.2.0/ming-store-release.apk',
          size: 1000,
          contentType: 'application/vnd.android.package-archive',
          digest: null,
        ),
        ReleaseAsset(
          id: 2,
          name: 'checksums.txt',
          downloadUrl: 'https://github.com/o/r/releases/download/v0.2.0/checksums.txt',
          size: 80,
          contentType: 'text/plain',
          digest: null,
        ),
      ]);
      final repo = FakeGitHubRepository()
        ..latestRelease = release
        ..checksumText = '${'b' * 64}  ming-store-release.apk\n';

      final service = UpdateService(repository: repo);
      final result = await service.checkUpdate(owner: 'o', repo: 'r');
      expect(result!.expectedSha256, 'b' * 64);
    });

    test('没有任何 Release 时返回 null', () async {
      final repo = FakeGitHubRepository()..latestRelease = null;
      final service = UpdateService(repository: repo);
      expect(await service.checkUpdate(owner: 'o', repo: 'r'), isNull);
    });

    test('Release 没有资产时返回 null', () async {
      final repo = FakeGitHubRepository()..latestRelease = buildRelease(assets: const []);
      final service = UpdateService(repository: repo);
      expect(await service.checkUpdate(owner: 'o', repo: 'r'), isNull);
    });
  });

  group('ReleaseAsset', () {
    test('sha256 仅接受 sha256:<hex> 或裸 64 位十六进制', () {
      final valid = ReleaseAsset(
        id: 1,
        name: 'a.apk',
        downloadUrl: 'u',
        size: 1,
        contentType: 'x',
        digest: 'SHA256:${'A' * 64}',
      );
      expect(valid.sha256, 'a' * 64);

      const bare = ReleaseAsset(id: 2, name: 'a.apk', downloadUrl: 'u', size: 1, contentType: 'x', digest: 'abc');
      expect(bare.sha256, isNull);
    });

    test('primaryAsset 优先选择 apk', () {
      final release = buildRelease(assets: [
        const ReleaseAsset(id: 1, name: 'notes.txt', downloadUrl: 'u1', size: 9999, contentType: 'text/plain', digest: null),
        const ReleaseAsset(id: 2, name: 'app.apk', downloadUrl: 'u2', size: 10, contentType: 'apk', digest: null),
      ]);
      expect(release.primaryAsset?.name, 'app.apk');
    });
  });
}
