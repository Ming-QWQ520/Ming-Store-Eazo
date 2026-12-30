import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../app/router/routes.dart';
import '../../core/providers/settings_controller.dart';
import '../detail/blob_page.dart';
import '../detail/commit_detail_page.dart';
import '../detail/issue_detail_page.dart';
import '../detail/pull_detail_page.dart';
import '../detail/repo_detail_page.dart';
import '../detail/repo_sub_list_pages.dart';
import '../detail/run_detail_page.dart';
import '../downloads/downloads_page.dart';
import '../feed/feed_page.dart';
import '../library/library_page.dart';
import '../search/search_page.dart';
import '../settings/glass_settings_page.dart';
import '../settings/providers_page.dart';
import '../settings/settings_page.dart';
import '../settings/token_page.dart';

/// 路由守卫：拦截空参数与非法 owner/repo，保证深链安全。
String? guardLocation({
  required String location,
  required Map<String, String> pathParameters,
  required Map<String, String> queryParameters,
}) {
  if (location.isEmpty || location == '/') return Routes.feed;
  if (location == '/repo' || location.startsWith('/repo/')) {
    final owner = pathParameters['owner'] ?? '';
    final repo = pathParameters['repo'] ?? '';
    final validSegment = RegExp(r'^[A-Za-z0-9._-]+$');
    if (owner.isEmpty || repo.isEmpty) return Routes.feed;
    if (owner == '.' || owner == '..' || repo == '.' || repo == '..') return Routes.feed;
    if (!validSegment.hasMatch(owner) || !validSegment.hasMatch(repo)) return Routes.feed;
    if (location.endsWith('/blob') && (queryParameters['path'] ?? '').trim().isEmpty) {
      return Routes.repo(owner, repo);
    }
  }
  return null;
}

String? appRedirect(BuildContext context, GoRouterState state) {
  return guardLocation(
    location: state.matchedLocation,
    pathParameters: state.pathParameters,
    queryParameters: state.uri.queryParameters,
  );
}

class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key, this.error});

  final Exception? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('页面出错了')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 44),
              const SizedBox(height: 12),
              const Text('没有找到这个页面，或者链接参数不正确'),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text('$error', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go(Routes.feed),
                child: const Text('返回首页'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 创建全局 GoRouter：StatefulShellRoute 承载底部悬浮导航栏。
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  final subscription = ref.listen<AppSettings>(settingsControllerProvider, (_, _) {
    refresh.value++;
  });

  final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: Routes.feed,
    refreshListenable: refresh,
    redirect: appRedirect,
    errorBuilder: (context, state) => RouteErrorPage(error: state.error),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.feed, builder: (context, state) => const FeedPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.search, builder: (context, state) => const SearchPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.downloads, builder: (context, state) => const DownloadsPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.library, builder: (context, state) => const LibraryPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'glass',
                    builder: (context, state) => const GlassSettingsPage(),
                  ),
                  GoRoute(
                    path: 'token',
                    builder: (context, state) => const TokenPage(),
                  ),
                  GoRoute(
                    path: 'providers',
                    builder: (context, state) => const ProvidersPage(),
                    routes: [
                      GoRoute(
                        path: ':providerId',
                        builder: (context, state) => ProviderEditPage(
                          providerId: state.pathParameters['providerId'] ?? 'new',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/repo/:owner/:repo',
        builder: (context, state) => RepoDetailPage(
          owner: state.pathParameters['owner']!,
          repo: state.pathParameters['repo']!,
        ),
        routes: [
          GoRoute(
            path: 'issues',
            builder: (context, state) => IssuesListPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
            ),
          ),
          GoRoute(
            path: 'issues/:number',
            builder: (context, state) => IssueDetailPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
              number: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: 'pulls',
            builder: (context, state) => PullsListPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
            ),
          ),
          GoRoute(
            path: 'pulls/:number',
            builder: (context, state) => PullDetailPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
              number: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: 'actions',
            builder: (context, state) => ActionsListPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
            ),
          ),
          GoRoute(
            path: 'actions/:runId',
            builder: (context, state) => RunDetailPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
              runId: int.tryParse(state.pathParameters['runId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: 'commits/:sha',
            builder: (context, state) => CommitDetailPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
              sha: state.pathParameters['sha'] ?? '',
            ),
          ),
          GoRoute(
            path: 'blob',
            builder: (context, state) => BlobPage(
              owner: state.pathParameters['owner']!,
              repo: state.pathParameters['repo']!,
              branch: state.uri.queryParameters['branch'] ?? 'main',
              path: state.uri.queryParameters['path'] ?? '',
            ),
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    subscription.close();
    router.dispose();
    refresh.dispose();
  });
  return router;
});
