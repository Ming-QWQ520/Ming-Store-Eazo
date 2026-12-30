import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/providers/core_providers.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/common_views.dart';
import '../../../shared/widgets/gh_avatar.dart';
import '../paged_controllers.dart';

class PullsTab extends ConsumerStatefulWidget {
  const PullsTab({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  ConsumerState<PullsTab> createState() => _PullsTabState();
}

class _PullsTabState extends ConsumerState<PullsTab> {
  String _state = 'open';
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
      ref.read(pullsControllerProvider(widget.owner, widget.repo, _state).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(pullsControllerProvider(widget.owner, widget.repo, _state));
    final proxy = ref.watch(ghProxyProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'open', label: Text('Open')),
              ButtonSegment(value: 'closed', label: Text('Closed')),
            ],
            selected: {_state},
            onSelectionChanged: (selection) => setState(() => _state = selection.first),
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const LoadingView(message: '加载 PR 中…'),
            error: (error, _) => ErrorView(
              message: error.toString().replaceFirst('Exception: ', ''),
              onRetry: () => ref.invalidate(pullsControllerProvider(widget.owner, widget.repo, _state)),
            ),
            data: (state) {
              if (state.items.isEmpty) {
                return const EmptyView(message: '没有拉取请求');
              }
              return ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                itemCount: state.items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index >= state.items.length) {
                    return PagedFooter(
                      loadingMore: state.loadingMore,
                      hasMore: state.hasMore,
                      error: state.error,
                    );
                  }
                  final pull = state.items[index];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      leading: GhAvatar(
                        imageUrl: proxy.avatarUrl(pull.avatarUrl),
                        fallbackText: pull.author,
                        size: 32,
                      ),
                      title: Text(
                        '#${pull.number} ${pull.title}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(pull.author, style: const TextStyle(fontSize: 12)),
                            Text(
                              '${pull.headBranch} → ${pull.baseBranch}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            Text(formatRelativeTime(pull.createdAt), style: const TextStyle(fontSize: 12)),
                            if (pull.isDraft)
                              const Text('草稿', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      onTap: () => context.push(Routes.repoPull(widget.owner, widget.repo, pull.number)),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
