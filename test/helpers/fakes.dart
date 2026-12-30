import 'dart:async';

import 'package:ming_store/core/domain/entities/actions_entities.dart';
import 'package:ming_store/core/domain/entities/download_record.dart';
import 'package:ming_store/core/domain/entities/issue_entities.dart';
import 'package:ming_store/core/domain/entities/release_entities.dart';
import 'package:ming_store/core/domain/entities/repo_entities.dart';
import 'package:ming_store/core/domain/entities/translation_provider_config.dart';
import 'package:ming_store/core/domain/repositories/github_repository.dart';
import 'package:ming_store/core/download/download_backend.dart';
import 'package:ming_store/core/download/download_models.dart';
import 'package:ming_store/core/translation/chat_completion_client.dart';
import 'package:path/path.dart' as p;

/// 可编程的 GitHub 仓库假实现：只覆盖测试用到的部分，其余抛 UnimplementedError。
class FakeGitHubRepository implements GitHubRepository {
  FakeGitHubRepository({
    this.feed = const [],
    this.detail,
    this.topics = const [],
    this.branches = const [],
    this.readme = '',
    this.issues = const [],
    this.pulls = const [],
    this.runs = const [],
    this.contributors = const [],
    this.contents = const [],
    this.commits = const [],
    this.latestRelease,
    this.checksumText,
  });

  List<RepoSummary> feed;
  RepoDetail? detail;
  List<String> topics;
  List<BranchInfo> branches;
  String readme;
  ReleaseInfo? latestRelease;
  String? checksumText;
  List<IssueSummary> issues = const [];
  List<PullSummary> pulls = const [];
  List<WorkflowRun> runs = const [];
  List<Contributor> contributors = const [];
  List<RepoContentEntry> contents = const [];
  FileContent? file;
  List<CommitSummary> commits = const [];
  CommitDetail? commit;
  Object? error;

  @override
  Future<PageSlice<RepoSummary>> fetchFeed({
    int page = 1,
    int perPage = 15,
    FeedSort sort = FeedSort.stars,
    DateTime? now,
  }) async {
    if (error != null) throw error!;
    return PageSlice(items: feed, hasMore: false);
  }

  @override
  Future<PageSlice<RepoSummary>> searchRepos({
    required String query,
    int page = 1,
    int perPage = 20,
    String? language,
    int? minStars,
    int? pushedWithinDays,
    String sort = 'best-match',
  }) async {
    if (error != null) throw error!;
    return PageSlice(items: feed, hasMore: false);
  }

  @override
  Future<RepoDetail> fetchRepoDetail({required String owner, required String repo}) async {
    if (error != null) throw error!;
    return detail ?? sampleRepoDetail(owner: owner, repo: repo);
  }

  @override
  Future<List<String>> fetchTopics({required String owner, required String repo}) async => topics;

  @override
  Future<String> fetchReadme({required String owner, required String repo, String? ref}) async => readme;

  @override
  Future<PageSlice<IssueSummary>> fetchIssues({
    required String owner,
    required String repo,
    String state = 'open',
    int page = 1,
    int perPage = 20,
  }) async =>
      PageSlice(items: issues, hasMore: false);

  @override
  Future<PageSlice<PullSummary>> fetchPulls({
    required String owner,
    required String repo,
    String state = 'open',
    int page = 1,
    int perPage = 20,
  }) async =>
      PageSlice(items: pulls, hasMore: false);

  @override
  Future<PageSlice<WorkflowRun>> fetchWorkflowRuns({
    required String owner,
    required String repo,
    int page = 1,
    int perPage = 10,
  }) async =>
      PageSlice(items: runs, hasMore: false);

  @override
  Future<PageSlice<Contributor>> fetchContributors({
    required String owner,
    required String repo,
    int page = 1,
    int perPage = 20,
  }) async =>
      PageSlice(items: contributors, hasMore: false);

  @override
  Future<List<BranchInfo>> fetchBranches({required String owner, required String repo}) async =>
      branches.isEmpty ? [const BranchInfo(name: 'main', isProtected: false)] : branches;

  @override
  Future<List<RepoContentEntry>> fetchContents({
    required String owner,
    required String repo,
    String? path,
    required String ref,
  }) async =>
      contents;

  @override
  Future<FileContent> fetchFile({
    required String owner,
    required String repo,
    required String path,
    required String ref,
  }) async =>
      file ??
      FileContent(
        path: path,
        name: path.split('/').last,
        size: 0,
        content: '',
        isBinary: false,
        downloadUrl: 'https://github.com/$owner/$repo/raw/$ref/$path',
      );

  @override
  Future<PageSlice<CommitSummary>> fetchCommits({
    required String owner,
    required String repo,
    required String branch,
    int page = 1,
    int perPage = 20,
  }) async =>
      PageSlice(items: commits, hasMore: false);

  @override
  Future<CommitDetail> fetchCommit({
    required String owner,
    required String repo,
    required String sha,
  }) async =>
      commit ??
      CommitDetail(
        sha: sha,
        message: 'commit message',
        authorName: 'tester',
        avatarUrl: null,
        date: DateTime.utc(2026, 1, 1),
        additions: 1,
        deletions: 0,
        files: const [],
      );

  @override
  Future<ReleaseInfo?> fetchLatestRelease({required String owner, required String repo}) async =>
      latestRelease;

  @override
  Future<String?> fetchReleaseAssetText(String url) async => checksumText;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}

/// 可控的下载后端：测试里手动推送进度 / 状态事件。
class FakeDownloadBackend implements DownloadBackend {
  FakeDownloadBackend({this.tempDir = ''});

  final StreamController<DownloadBackendEvent> _controller =
      StreamController<DownloadBackendEvent>.broadcast();
  final List<DownloadJob> enqueued = [];
  final List<String> paused = [];
  final List<String> resumed = [];
  final List<String> canceled = [];
  final Map<String, String> localPaths = {};
  int pauseAllCount = 0;
  int resumeAllCount = 0;
  String tempDir;

  @override
  Stream<DownloadBackendEvent> get events => _controller.stream;

  @override
  Future<void> configure() async {}

  @override
  Future<void> enqueue(DownloadJob job) async {
    enqueued.add(job);
  }

  @override
  Future<void> pause(String taskId) async => paused.add(taskId);

  @override
  Future<void> resume(String taskId) async => resumed.add(taskId);

  @override
  Future<void> cancel(String taskId) async => canceled.add(taskId);

  @override
  Future<void> pauseAll() async => pauseAllCount++;

  @override
  Future<void> resumeAll() async => resumeAllCount++;

  @override
  Future<String> resolveLocalPath(DownloadJob job) async {
    return localPaths[job.taskId] ?? (tempDir.isEmpty ? job.localFileName : p.join(tempDir, job.localFileName));
  }

  void emitProgress(
    String taskId, {
    required double progress,
    int totalBytes = 1000,
    double speed = 100,
  }) {
    _controller.add(DownloadProgressEvent(
      taskId,
      progress: progress,
      bytesDownloaded: (progress * totalBytes).round(),
      totalBytes: totalBytes,
      speedBytesPerSecond: speed,
    ));
  }

  void emitStatus(String taskId, DownloadStatus status, {String? error}) {
    _controller.add(DownloadStatusEvent(taskId, status, error: error));
  }

  Future<void> dispose() => _controller.close();
}

/// 假翻译客户端：记录调用次数，可配置返回值或抛错。
class FakeChatCompletionClient implements ChatCompletionClient {
  FakeChatCompletionClient({this.responder});

  final String Function(String userContent)? responder;
  int calls = 0;
  final List<Map<String, String>> lastMessages = [];

  @override
  Future<String> complete({
    required TranslationProviderConfig config,
    required List<Map<String, String>> messages,
  }) async {
    calls++;
    lastMessages
      ..clear()
      ..addAll(messages);
    final userContent = messages.lastWhere((m) => m['role'] == 'user')['content'] ?? '';
    final handler = responder;
    if (handler != null) return handler(userContent);
    return '【译】$userContent';
  }
}

RepoSummary sampleRepoSummary({
  String owner = 'flutter',
  String name = 'flutter',
  String description = 'Flutter makes it easy to build beautiful apps.',
  int stars = 160000,
  String language = 'Dart',
}) {
  return RepoSummary(
    id: 1,
    name: name,
    fullName: '$owner/$name',
    owner: owner,
    ownerAvatarUrl: 'https://avatars.githubusercontent.com/u/1?v=4',
    description: description,
    stars: stars,
    forks: 27000,
    language: language,
    defaultBranch: 'master',
    htmlUrl: 'https://github.com/$owner/$name',
    topics: const ['flutter', 'dart'],
    updatedAt: DateTime.utc(2026, 12, 20),
    pushedAt: DateTime.utc(2026, 12, 28),
    isArchived: false,
  );
}

RepoDetail sampleRepoDetail({
  String owner = 'flutter',
  String repo = 'flutter',
  String description = 'Flutter makes it easy to build beautiful apps.',
}) {
  return RepoDetail(
    id: 1,
    name: repo,
    fullName: '$owner/$repo',
    owner: owner,
    ownerAvatarUrl: 'https://avatars.githubusercontent.com/u/1?v=4',
    ownerType: 'Organization',
    ownerHtmlUrl: 'https://github.com/$owner',
    description: description,
    topics: const ['flutter', 'dart'],
    stars: 160000,
    watchers: 160000,
    subscribers: 3500,
    forks: 27000,
    openIssuesCount: 1200,
    defaultBranch: 'master',
    language: 'Dart',
    licenseName: 'BSD-3-Clause',
    homepage: 'https://flutter.dev',
    htmlUrl: 'https://github.com/$owner/$repo',
    sizeKb: 250000,
    isPrivate: false,
    isArchived: false,
    isFork: false,
    createdAt: DateTime.utc(2014, 3, 6),
    updatedAt: DateTime.utc(2026, 12, 20),
    pushedAt: DateTime.utc(2026, 12, 28),
  );
}

DownloadRequest sampleRequest({String? expectedSha}) {
  return DownloadRequest(
    owner: 'Ming-QWQ520',
    repo: 'Ming-Store-Eazo',
    tag: 'v0.1.0',
    assetName: 'ming-store-release.apk',
    downloadUrl: 'https://github.com/Ming-QWQ520/Ming-Store-Eazo/releases/download/v0.1.0/ming-store-release.apk',
    sizeBytes: 1000,
    expectedSha256: expectedSha,
  );
}

DownloadRecord sampleRecord({
  int id = 1,
  String owner = 'flutter',
  String repo = 'flutter',
  String tag = 'v0.1.0',
  String assetName = 'app.apk',
  String filePath = '/tmp/ming_store_missing_file.apk',
  String sha256 = '',
}) {
  return DownloadRecord(
    id: id,
    owner: owner,
    repo: repo,
    tag: tag,
    assetName: assetName,
    filePath: filePath,
    sizeBytes: 1024,
    sha256: sha256,
    downloadedAt: DateTime.utc(2026, 12, 29),
    downloadUrl: 'https://github.com/$owner/$repo/releases/download/$tag/$assetName',
  );
}

ReleaseInfo sampleRelease({
  String tag = 'v0.2.0',
  String assetName = 'ming-store-release.apk',
  int size = 1000,
  String digest = '',
  bool withChecksum = false,
}) {
  return ReleaseInfo(
    id: 1,
    tagName: tag,
    name: 'Ming-Store $tag',
    body: 'release notes for $tag',
    publishedAt: DateTime.utc(2026, 12, 29),
    htmlUrl: 'https://github.com/Ming-QWQ520/Ming-Store-Eazo/releases/tag/$tag',
    isPrerelease: false,
    isDraft: false,
    assets: [
      ReleaseAsset(
        id: 2,
        name: assetName,
        downloadUrl:
            'https://github.com/Ming-QWQ520/Ming-Store-Eazo/releases/download/$tag/$assetName',
        size: size,
        contentType: 'application/vnd.android.package-archive',
        digest: digest,
      ),
      if (withChecksum)
        ReleaseAsset(
          id: 3,
          name: 'SHA256SUMS.txt',
          downloadUrl:
              'https://github.com/Ming-QWQ520/Ming-Store-Eazo/releases/download/$tag/SHA256SUMS.txt',
          size: 128,
          contentType: 'text/plain',
          digest: '',
        ),
    ],
  );
}
