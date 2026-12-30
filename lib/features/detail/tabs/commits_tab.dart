import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/providers/core_providers.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/common_views.dart';
import '../../../shared/widgets/gh_avatar.dart';
import '../paged_controllers.dart';

class CommitsTab extends ConsumerStatefulWidget {
  const CommitsTab({
    super.key,
    required this.owner,
    required this.repo,
    required this.branch,
  });

  final String owner;
  final String repo;
  final String branch;

  @override
  ConsumerState<CommitsTab> createState() => _CommitsTabState();
}

class _CommitsTabState extends ConsumerState<CommitsTab> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      ref.read(commitsControllerProvider(widget.owner, widget.repo, widget.branch).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(commitsControllerProvider(widget.owner, widget.repo, widget.branch));
    final proxy = ref.watch(ghProxyProvider);

    return async.when(
      loading: () => const LoadingView(message: '加载提交记录…'),
      error: (error, _) => ErrorView(
        message: error.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.invalidate(commitsControllerProvider(widget.owner, widget.repo, widget.branch)),
      ),
      data: (state) {
        if (state.items.isEmpty) {
          return const EmptyView(message: '没有提交记录');
        }
        return ListView.separated(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          itemCount: state.items.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index >= state.items.length) {
              return PagedFooter(loadingMore: state.loadingMore, hasMore: state.hasMore, error: state.error);
            }
            final commit = state.items[index];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: GhAvatar(
                  imageUrl: proxy.avatarUrl(commit.avatarUrl ?? ''),
                  fallbackText: commit.authorName,
                  size: 32,
                ),
                title: Text(commit.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Text(commit.authorName, style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          formatRelativeTime(commit.date),
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(commit.shortSha, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                    ],
                  ),
                ),
                onTap: () => context.push(Routes.repoCommit(widget.owner, widget.repo, commit.sha)),
              ),
            );
          },
        );
      },
    );
  }
}
