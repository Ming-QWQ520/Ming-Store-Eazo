import 'dart:convert';

import '../domain/entities/actions_entities.dart';
import '../domain/entities/issue_entities.dart';
import '../domain/entities/release_entities.dart';
import '../domain/entities/repo_entities.dart';
import '../domain/repositories/github_repository.dart';
import '../network/gh_proxy.dart';
import '../network/github_client.dart';
import '../utils/json_utils.dart';

/// GitHubRepository 的 Data 层实现。
class GitHubRepositoryImpl implements GitHubRepository {
  GitHubRepositoryImpl({required GitHubClient client, required GhProxy proxy})
      : _client = client,
        _proxy = proxy;

  final GitHubClient _client;
  final GhProxy _proxy;

  static String _encodePath(String path) =>
      path.split('/').where((segment) => segment.isNotEmpty).map(Uri.encodeComponent).join('/');

  static String _dateOnly(DateTime date) {
    final utc = date.toUtc();
    final month = utc.month.toString().padLeft(2, '0');
    final day = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$month-$day';
  }

  List<Map<String, dynamic>> _list(dynamic data) => asMapList(data);

  @override
  Future<PageSlice<RepoSummary>> fetchFeed({
    int page = 1,
    int perPage = 15,
    FeedSort sort = FeedSort.stars,
    DateTime? now,
  }) async {
    final reference = (now ?? DateTime.now()).toUtc();
    late final String q;
    late final String sortParam;
    switch (sort) {
      case FeedSort.stars:
        q = 'stars:>100 pushed:>${_dateOnly(reference.subtract(const Duration(days: 30)))}';
        sortParam = 'stars';
      case FeedSort.updated:
        q = 'stars:>50 pushed:>${_dateOnly(reference.subtract(const Duration(days: 3)))}';
        sortParam = 'updated';
      case FeedSort.created:
        q = 'stars:>10 created:>${_dateOnly(reference.subtract(const Duration(days: 60)))}';
        sortParam = 'stars';
    }
    final data = await _client.getJson('/search/repositories', query: {
      'q': q,
      'sort': sortParam,
      'order': 'desc',
      'per_page': perPage,
      'page': page,
    });
    final items = _list(asMap(data)['items']).map(RepoSummary.fromJson).toList(growable: false);
    final total = asInt(asMap(data)['total_count']);
    return PageSlice(items: items, hasMore: items.isNotEmpty && page * perPage < total);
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
    final parts = <String>[];
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) parts.add(trimmed);
    if (language != null && language.trim().isNotEmpty) {
      parts.add('language:${language.trim()}');
    }
    if (minStars != null && minStars > 0) {
      parts.add('stars:>=$minStars');
    }
    if (pushedWithinDays != null && pushedWithinDays > 0) {
      final since = DateTime.now().toUtc().subtract(Duration(days: pushedWithinDays));
      parts.add('pushed:>${_dateOnly(since)}');
    }
    if (parts.isEmpty) parts.add('stars:>10');
    final data = await _client.getJson('/search/repositories', query: {
      'q': parts.join(' '),
      'sort': sort == 'best-match' ? null : sort,
      'order': 'desc',
      'per_page': perPage,
      'page': page,
    });
    final items = _list(asMap(data)['items']).map(RepoSummary.fromJson).toList(growable: false);
    final total = asInt(asMap(data)['total_count']);
    return PageSlice(items: items, hasMore: items.isNotEmpty && page * perPage < total);
  }

  @override
  Future<RepoDetail> fetchRepoDetail({required String owner, required String repo}) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo'));
    return RepoDetail.fromJson(data);
  }

  @override
  Future<List<String>> fetchTopics({required String owner, required String repo}) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo/topics'));
    return asStringList(data['names']);
  }

  @override
  Future<String> fetchReadme({
    required String owner,
    required String repo,
    String? ref,
  }) async {
    try {
      final data = asMap(await _client.getJson('/repos/$owner/$repo/readme', query: {
        if (ref != null && ref.isNotEmpty) 'ref': ref,
      }));
      final content = asString(data['content']);
      final encoding = asString(data['encoding'], fallback: 'base64');
      if (content.isEmpty) return '';
      if (encoding == 'base64') {
        return utf8.decode(base64Decode(content.replaceAll('\n', '')), allowMalformed: true);
      }
      return content;
    } on GitHubApiException catch (error) {
      if (error.statusCode == 404) return '';
      rethrow;
    }
  }

  @override
  Future<PageSlice<IssueSummary>> fetchIssues({
    required String owner,
    required String repo,
    String state = 'open',
    int page = 1,
    int perPage = 20,
  }) async {
    final data = await _client.getJson('/repos/$owner/$repo/issues', query: {
      'state': state,
      'per_page': perPage,
      'page': page,
      'sort': 'updated',
      'direction': 'desc',
    });
    final raw = _list(data);
    final items = raw
        .map(IssueSummary.fromJson)
        .where((issue) => !issue.isPullRequest)
        .toList(growable: false);
    return PageSlice(items: items, hasMore: raw.length >= perPage);
  }

  @override
  Future<IssueSummary> fetchIssue({
    required String owner,
    required String repo,
    required int number,
  }) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo/issues/$number'));
    return IssueSummary.fromJson(data);
  }

  @override
  Future<List<IssueComment>> fetchIssueComments({
    required String owner,
    required String repo,
    required int number,
    int page = 1,
    int perPage = 30,
  }) async {
    final data = await _client.getJson('/repos/$owner/$repo/issues/$number/comments', query: {
      'per_page': perPage,
      'page': page,
    });
    return _list(data).map(IssueComment.fromJson).toList(growable: false);
  }

  @override
  Future<PageSlice<PullSummary>> fetchPulls({
    required String owner,
    required String repo,
    String state = 'open',
    int page = 1,
    int perPage = 20,
  }) async {
    final data = await _client.getJson('/repos/$owner/$repo/pulls', query: {
      'state': state,
      'per_page': perPage,
      'page': page,
      'sort': 'updated',
      'direction': 'desc',
    });
    final items = _list(data).map(PullSummary.fromJson).toList(growable: false);
    return PageSlice(items: items, hasMore: items.length >= perPage);
  }

  @override
  Future<PullSummary> fetchPull({
    required String owner,
    required String repo,
    required int number,
  }) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo/pulls/$number'));
    return PullSummary.fromJson(data);
  }

  @override
  Future<List<PullFile>> fetchPullFiles({
    required String owner,
    required String repo,
    required int number,
  }) async {
    final data = await _client.getJson('/repos/$owner/$repo/pulls/$number/files', query: {
      'per_page': 100,
    });
    return _list(data).map(PullFile.fromJson).toList(growable: false);
  }

  @override
  Future<PageSlice<WorkflowRun>> fetchWorkflowRuns({
    required String owner,
    required String repo,
    int page = 1,
    int perPage = 10,
  }) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo/actions/runs', query: {
      'per_page': perPage,
      'page': page,
    }));
    final runs = _list(data['workflow_runs']).map(WorkflowRun.fromJson).toList(growable: false);
    final total = asInt(data['total_count']);
    return PageSlice(items: runs, hasMore: runs.isNotEmpty && page * perPage < total);
  }

  @override
  Future<List<WorkflowJob>> fetchWorkflowRunJobs({
    required String owner,
    required String repo,
    required int runId,
  }) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo/actions/runs/$runId/jobs', query: {
      'per_page': 30,
    }));
    return _list(data['jobs']).map(WorkflowJob.fromJson).toList(growable: false);
  }

  @override
  Future<PageSlice<Contributor>> fetchContributors({
    required String owner,
    required String repo,
    int page = 1,
    int perPage = 20,
  }) async {
    final data = await _client.getJson('/repos/$owner/$repo/contributors', query: {
      'per_page': perPage,
      'page': page,
    });
    final items = _list(data)
        .map(Contributor.fromJson)
        .where((contributor) => contributor.login.isNotEmpty)
        .toList(growable: false);
    return PageSlice(items: items, hasMore: items.length >= perPage);
  }

  @override
  Future<List<BranchInfo>> fetchBranches({required String owner, required String repo}) async {
    final data = await _client.getJson('/repos/$owner/$repo/branches', query: {'per_page': 100});
    return _list(data).map(BranchInfo.fromJson).toList(growable: false);
  }

  @override
  Future<List<RepoContentEntry>> fetchContents({
    required String owner,
    required String repo,
    String? path,
    required String ref,
  }) async {
    final normalized = (path ?? '').replaceAll(RegExp(r'^/+'), '');
    final endpoint = normalized.isEmpty
        ? '/repos/$owner/$repo/contents'
        : '/repos/$owner/$repo/contents/${_encodePath(normalized)}';
    final data = await _client.getJson(endpoint, query: {'ref': ref});
    if (data is List) {
      final entries = _list(data).map(RepoContentEntry.fromJson).toList();
      entries.sort((a, b) {
        if (a.isDirectory == b.isDirectory) return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return a.isDirectory ? -1 : 1;
      });
      return entries;
    }
    return [RepoContentEntry.fromJson(asMap(data))];
  }

  @override
  Future<FileContent> fetchFile({
    required String owner,
    required String repo,
    required String path,
    required String ref,
  }) async {
    final data = asMap(await _client.getJson(
      '/repos/$owner/$repo/contents/${_encodePath(path)}',
      query: {'ref': ref},
    ));
    final name = asString(data['name'], fallback: path.split('/').last);
    final size = asInt(data['size']);
    final downloadUrl = _proxy.accelerate(
      asString(data['download_url'], fallback: 'https://raw.githubusercontent.com/$owner/$repo/$ref/${_encodePath(path)}'),
    );
    final encoded = asString(data['content']).replaceAll('\n', '');
    if (encoded.isEmpty || size > 1024 * 1024) {
      return FileContent(
        path: path,
        name: name,
        size: size,
        content: '',
        isBinary: true,
        downloadUrl: downloadUrl,
      );
    }
    final bytes = base64Decode(encoded);
    if (bytes.contains(0)) {
      return FileContent(
        path: path,
        name: name,
        size: size,
        content: '',
        isBinary: true,
        downloadUrl: downloadUrl,
      );
    }
    try {
      final text = utf8.decode(bytes);
      return FileContent(
        path: path,
        name: name,
        size: size,
        content: text,
        isBinary: false,
        downloadUrl: downloadUrl,
      );
    } on FormatException {
      return FileContent(
        path: path,
        name: name,
        size: size,
        content: '',
        isBinary: true,
        downloadUrl: downloadUrl,
      );
    }
  }

  @override
  Future<PageSlice<CommitSummary>> fetchCommits({
    required String owner,
    required String repo,
    required String branch,
    int page = 1,
    int perPage = 20,
  }) async {
    final data = await _client.getJson('/repos/$owner/$repo/commits', query: {
      'sha': branch,
      'per_page': perPage,
      'page': page,
    });
    final items = _list(data).map(CommitSummary.fromJson).toList(growable: false);
    return PageSlice(items: items, hasMore: items.length >= perPage);
  }

  @override
  Future<CommitDetail> fetchCommit({
    required String owner,
    required String repo,
    required String sha,
  }) async {
    final data = asMap(await _client.getJson('/repos/$owner/$repo/commits/$sha'));
    return CommitDetail.fromJson(data);
  }

  @override
  Future<ReleaseInfo?> fetchLatestRelease({required String owner, required String repo}) async {
    try {
      final data = asMap(await _client.getJson('/repos/$owner/$repo/releases/latest'));
      if (data.isEmpty) return null;
      return ReleaseInfo.fromJson(data);
    } on GitHubApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<String?> fetchReleaseAssetText(String url) async {
    try {
      return await _client.getPlainText(_proxy.accelerate(url));
    } on GitHubApiException {
      return null;
    }
  }
}
