import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/data/github_repository_impl.dart';
import 'package:ming_store/core/network/gh_proxy.dart';
import 'package:ming_store/core/network/github_client.dart';

/// 用假的 Dio adapter 直接喂 JSON，验证解析与错误映射。
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object body, {int status = 200, Map<String, List<String>> headers = const {}}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
      ...headers,
    },
  );
}

void main() {
  late FakeAdapter adapter;
  late GitHubRepositoryImpl repository;

  GitHubRepositoryImpl buildRepository(ResponseBody Function(RequestOptions) handler, {String? token}) {
    adapter = FakeAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.github.com'))
      ..httpClientAdapter = adapter;
    final client = GitHubClient(dio: dio, tokenProvider: () => token);
    return GitHubRepositoryImpl(client: client, proxy: const GhProxy());
  }

  group('GitHubRepositoryImpl 解析', () {
    test('fetchFeed 解析 items 与分页', () async {
      repository = buildRepository((options) => jsonResponse({
            'total_count': 100,
            'items': [
              {
                'id': 1,
                'name': 'flutter',
                'full_name': 'flutter/flutter',
                'owner': {'login': 'flutter', 'avatar_url': 'https://avatars.githubusercontent.com/u/1'},
                'description': 'Beautiful apps',
                'stargazers_count': 160000,
                'forks_count': 27000,
                'language': 'Dart',
                'default_branch': 'master',
                'html_url': 'https://github.com/flutter/flutter',
                'topics': ['flutter'],
                'updated_at': '2026-12-20T00:00:00Z',
                'pushed_at': '2026-12-28T00:00:00Z',
              }
            ],
          }));

      final slice = await repository.fetchFeed(page: 1, perPage: 15);
      expect(slice.items.single.fullName, 'flutter/flutter');
      expect(slice.items.single.stars, 160000);
      expect(slice.hasMore, isTrue);
      expect(adapter.requests.single.queryParameters['sort'], 'stars');
      expect(adapter.requests.single.uri.path, '/search/repositories');
    });

    test('fetchRepoDetail 解析 owner/watchers/subscribers/topics/license', () async {
      repository = buildRepository((options) => jsonResponse({
            'id': 7,
            'name': 'r',
            'full_name': 'o/r',
            'owner': {
              'login': 'o',
              'avatar_url': 'https://avatars.githubusercontent.com/u/1',
              'type': 'Organization',
              'html_url': 'https://github.com/o',
            },
            'description': 'desc',
            'topics': ['a', 'b'],
            'stargazers_count': 10,
            'watchers_count': 10,
            'subscribers_count': 3,
            'forks_count': 2,
            'open_issues_count': 4,
            'default_branch': 'main',
            'language': 'Kotlin',
            'license': {'spdx_id': 'MIT'},
            'homepage': 'https://example.com',
            'html_url': 'https://github.com/o/r',
            'size': 100,
            'private': false,
            'archived': false,
            'fork': false,
            'created_at': '2024-01-01T00:00:00Z',
            'updated_at': '2026-01-01T00:00:00Z',
            'pushed_at': '2026-01-02T00:00:00Z',
          }));

      final detail = await repository.fetchRepoDetail(owner: 'o', repo: 'r');
      expect(detail.ownerType, 'Organization');
      expect(detail.subscribers, 3);
      expect(detail.watchers, 10);
      expect(detail.licenseName, 'MIT');
      expect(detail.topics, ['a', 'b']);
      expect(detail.defaultBranch, 'main');
    });

    test('fetchIssues 过滤掉 pull_request 条目', () async {
      repository = buildRepository((options) => jsonResponse([
            {
              'number': 1,
              'title': 'an issue',
              'state': 'open',
              'user': {'login': 'u', 'avatar_url': ''},
              'comments': 2,
              'labels': [{'name': 'bug', 'color': 'ff0000'}],
              'created_at': '2026-01-01T00:00:00Z',
              'html_url': 'https://github.com/o/r/issues/1',
            },
            {
              'number': 2,
              'title': 'a pull request',
              'state': 'open',
              'pull_request': {'url': 'https://api.github.com/x'},
              'user': {'login': 'u'},
              'html_url': 'https://github.com/o/r/pull/2',
            }
          ]));

      final slice = await repository.fetchIssues(owner: 'o', repo: 'r');
      expect(slice.items.length, 1);
      expect(slice.items.single.number, 1);
      expect(slice.items.single.labels.single.name, 'bug');
      expect(slice.hasMore, isFalse);
    });

    test('fetchTopics 读取 names', () async {
      repository = buildRepository((options) => jsonResponse({'names': ['flutter', 'dart']}));
      expect(await repository.fetchTopics(owner: 'o', repo: 'r'), ['flutter', 'dart']);
    });

    test('fetchContents 目录排在文件前面', () async {
      repository = buildRepository((options) => jsonResponse([
            {'name': 'b.dart', 'path': 'b.dart', 'type': 'file', 'size': 10},
            {'name': 'lib', 'path': 'lib', 'type': 'dir', 'size': 0},
            {'name': 'a.md', 'path': 'a.md', 'type': 'file', 'size': 5},
          ]));

      final entries = await repository.fetchContents(owner: 'o', repo: 'r', ref: 'main');
      expect(entries.first.name, 'lib');
      expect(entries[1].name, 'a.md');
    });

    test('fetchFile 解码 base64 文本；二进制内容标记 isBinary', () async {
      repository = buildRepository((options) {
        if (options.path.contains('bin')) {
          return jsonResponse({
            'name': 'app.apk',
            'size': 4,
            'content': base64Encode([0, 1, 2, 3]),
            'download_url': 'https://raw.githubusercontent.com/o/r/main/app.apk',
          });
        }
        return jsonResponse({
          'name': 'main.dart',
          'size': 12,
          'content': base64Encode(utf8.encode('void main() {}')),
          'download_url': 'https://raw.githubusercontent.com/o/r/main/main.dart',
        });
      });

      final textFile = await repository.fetchFile(owner: 'o', repo: 'r', path: 'main.dart', ref: 'main');
      expect(textFile.isBinary, isFalse);
      expect(textFile.content, 'void main() {}');
      expect(textFile.downloadUrl, startsWith('https://gh-proxy.com/'));

      final binary = await repository.fetchFile(owner: 'o', repo: 'r', path: 'bin/app.apk', ref: 'main');
      expect(binary.isBinary, isTrue);
    });

    test('fetchCommit 解析 stats 与 files', () async {
      repository = buildRepository((options) => jsonResponse({
            'sha': 'abcdef1234567890',
            'commit': {
              'message': 'feat: add something\n\nbody',
              'author': {'name': 'Ming', 'date': '2026-12-01T00:00:00Z'},
            },
            'author': {'login': 'Ming-QWQ520', 'avatar_url': 'https://avatars.githubusercontent.com/u/1'},
            'stats': {'additions': 10, 'deletions': 2, 'total': 12},
            'files': [
              {
                'filename': 'lib/main.dart',
                'status': 'modified',
                'additions': 10,
                'deletions': 2,
                'patch': '@@ -1 +1 @@',
              }
            ],
          }));

      final commit = await repository.fetchCommit(owner: 'o', repo: 'r', sha: 'abcdef1');
      expect(commit.additions, 10);
      expect(commit.deletions, 2);
      expect(commit.files.single.filename, 'lib/main.dart');
      expect(commit.shortSha, 'abcdef1');
    });

    test('fetchWorkflowRuns 使用 total_count 判断 hasMore', () async {
      repository = buildRepository((options) => jsonResponse({
            'total_count': 25,
            'workflow_runs': [
              {
                'id': 99,
                'name': 'CI',
                'display_title': 'fix: bug',
                'status': 'completed',
                'conclusion': 'success',
                'head_branch': 'main',
                'event': 'push',
                'run_number': 12,
                'created_at': '2026-12-01T00:00:00Z',
                'updated_at': '2026-12-01T00:01:00Z',
                'html_url': 'https://github.com/o/r/actions/runs/99',
              }
            ],
          }));

      final slice = await repository.fetchWorkflowRuns(owner: 'o', repo: 'r', page: 1, perPage: 10);
      expect(slice.items.single.name, 'CI');
      expect(slice.items.single.duration, const Duration(minutes: 1));
      expect(slice.hasMore, isTrue);
    });

    test('fetchLatestRelease 在没有 Release 时返回 null', () async {
      repository = buildRepository((options) => jsonResponse({'message': 'Not Found'}, status: 404));
      expect(await repository.fetchLatestRelease(owner: 'o', repo: 'r'), isNull);
    });

    test('fetchLatestRelease 解析资产与 digest', () async {
      repository = buildRepository((options) => jsonResponse({
            'id': 1,
            'tag_name': 'v0.1.0',
            'name': 'v0.1.0',
            'body': 'notes',
            'published_at': '2026-12-01T00:00:00Z',
            'html_url': 'https://github.com/o/r/releases/tag/v0.1.0',
            'prerelease': false,
            'draft': false,
            'assets': [
              {
                'id': 5,
                'name': 'app.apk',
                'browser_download_url': 'https://github.com/o/r/releases/download/v0.1.0/app.apk',
                'size': 1000,
                'content_type': 'application/vnd.android.package-archive',
                'digest': 'sha256:${'a' * 64}',
              }
            ],
          }));

      final release = await repository.fetchLatestRelease(owner: 'o', repo: 'r');
      expect(release, isNotNull);
      expect(release!.tagName, 'v0.1.0');
      expect(release.primaryAsset?.name, 'app.apk');
      expect(release.primaryAsset?.sha256, 'a' * 64);
    });
  });

  group('GitHubClient 错误映射', () {
    test('403 且速率限制剩余为 0 时给出限流提示与重置时间', () async {
      repository = buildRepository(
        (options) => jsonResponse(
          {'message': 'API rate limit exceeded'},
          status: 403,
          headers: {
            'x-ratelimit-remaining': ['0'],
            'x-ratelimit-reset': ['1767225600'],
          },
        ),
      );

      await expectLater(
        repository.fetchRepoDetail(owner: 'o', repo: 'r'),
        throwsA(
          isA<GitHubApiException>()
              .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
              .having((e) => e.rateLimitReset, 'rateLimitReset', isNotNull)
              .having((e) => e.userMessage, 'userMessage', contains('速率限制')),
        ),
      );
    });

    test('401 映射为令牌无效', () async {
      repository = buildRepository(
        (options) => jsonResponse({'message': 'Bad credentials'}, status: 401),
      );
      await expectLater(
        repository.fetchRepoDetail(owner: 'o', repo: 'r'),
        throwsA(isA<GitHubApiException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
      );
    });

    test('带令牌时请求头包含 Authorization', () async {
      repository = buildRepository((options) => jsonResponse({'names': []}), token: 'ghp_demo');
      await repository.fetchTopics(owner: 'o', repo: 'r');
      expect(adapter.requests.single.headers['Authorization'], 'Bearer ghp_demo');
    });
  });
}
