import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/common_views.dart';
import '../paged_controllers.dart';

class ActionsTab extends ConsumerStatefulWidget {
  const ActionsTab({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  ConsumerState<ActionsTab> createState() => _ActionsTabState();
}

class _ActionsTabState extends ConsumerState<ActionsTab> {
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
      ref.read(actionsControllerProvider(widget.owner, widget.repo).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(actionsControllerProvider(widget.owner, widget.repo));

    return async.when(
      loading: () => const LoadingView(message: '加载 Actions 运行记录…'),
      error: (error, _) => ErrorView(
        message: error.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.invalidate(actionsControllerProvider(widget.owner, widget.repo)),
      ),
      data: (state) {
        if (state.items.isEmpty) {
          return const EmptyView(message: '该仓库还没有 workflow 运行记录');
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
            final run = state.items[index];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: Icon(_icon(run.conclusion, run.isRunning), color: _color(context, run.conclusion, run.isRunning)),
                title: Text(run.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      if (run.displayTitle.isNotEmpty)
                        Text(
                          run.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      Text(run.branch, style: const TextStyle(fontSize: 12)),
                      Text(run.event, style: const TextStyle(fontSize: 12)),
                      Text(formatRelativeTime(run.createdAt), style: const TextStyle(fontSize: 12)),
                      Text(formatDuration(run.duration), style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                onTap: () => context.push(Routes.repoActionRun(widget.owner, widget.repo, run.id)),
              ),
            );
          },
        );
      },
    );
  }

  static IconData _icon(String? conclusion, bool running) {
    if (running) return Icons.sync_rounded;
    switch (conclusion) {
      case 'success':
        return Icons.check_circle_rounded;
      case 'failure':
      case 'timed_out':
        return Icons.cancel_rounded;
      case 'cancelled':
      case 'skipped':
        return Icons.remove_circle_outline_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  static Color _color(BuildContext context, String? conclusion, bool running) {
    final scheme = Theme.of(context).colorScheme;
    if (running) return scheme.primary;
    switch (conclusion) {
      case 'success':
        return const Color(0xFF2E9E5B);
      case 'failure':
      case 'timed_out':
        return scheme.error;
      default:
        return scheme.outline;
    }
  }
}
