import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/common_views.dart';
import '../../../shared/widgets/gh_avatar.dart';
import '../../../core/providers/core_providers.dart';
import '../paged_controllers.dart';

class IssuesTab extends ConsumerStatefulWidget {
  const IssuesTab({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  ConsumerState<IssuesTab> createState() => _IssuesTabState();
}

class _IssuesTabState extends ConsumerState<IssuesTab> {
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
      ref.read(issuesControllerProvider(widget.owner, widget.repo, _state).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(issuesControllerProvider(widget.owner, widget.repo, _state));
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
            loading: () => const LoadingView(message: '加载议题中…'),
            error: (error, _) => ErrorView(
              message: error.toString().replaceFirst('Exception: ', ''),
              onRetry: () => ref.invalidate(issuesControllerProvider(widget.owner, widget.repo, _state)),
            ),
            data: (state) {
              if (state.items.isEmpty) {
                return EmptyView(message: '没有 ${_state == 'open' ? 'Open' : 'Closed'} 状态的议题');
              }
              return ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                itemCount: state.items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index >= state.items.length) {
                    return PagedFooter(loadingMore: state.loadingMore, hasMore: state.hasMore, error: state.error);
                  }
                  final issue = state.items[index];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      leading: GhAvatar(
                        imageUrl: proxy.avatarUrl(issue.avatarUrl),
                        fallbackText: issue.author,
                        size: 32,
                      ),
                      title: Text('#${issue.number} ${issue.title}', maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(issue.author, style: const TextStyle(fontSize: 12)),
                            Text(formatRelativeTime(issue.createdAt), style: const TextStyle(fontSize: 12)),
                            if (issue.comments > 0)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.mode_comment_outlined, size: 13),
                                  const SizedBox(width: 2),
                                  Text('${issue.comments}', style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            for (final label in issue.labels.take(3))
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Color(int.tryParse('FF${label.color}', radix: 16) ?? 0xFF888888)
                                      .withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(label.name, style: const TextStyle(fontSize: 10)),
                              ),
                          ],
                        ),
                      ),
                      onTap: () => context.push(Routes.repoIssue(widget.owner, widget.repo, issue.number)),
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
