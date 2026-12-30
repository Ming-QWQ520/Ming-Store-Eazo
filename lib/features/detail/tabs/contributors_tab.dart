import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/widgets/common_views.dart';
import '../../../shared/widgets/gh_avatar.dart';
import '../paged_controllers.dart';

class ContributorsTab extends ConsumerStatefulWidget {
  const ContributorsTab({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  ConsumerState<ContributorsTab> createState() => _ContributorsTabState();
}

class _ContributorsTabState extends ConsumerState<ContributorsTab> {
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
      ref.read(contributorsControllerProvider(widget.owner, widget.repo).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(contributorsControllerProvider(widget.owner, widget.repo));
    final proxy = ref.watch(ghProxyProvider);

    return async.when(
      loading: () => const LoadingView(message: '加载贡献者…'),
      error: (error, _) => ErrorView(
        message: error.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.invalidate(contributorsControllerProvider(widget.owner, widget.repo)),
      ),
      data: (state) {
        if (state.items.isEmpty) {
          return const EmptyView(message: '没有贡献者数据');
        }
        return ListView.separated(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          itemCount: state.items.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            if (index >= state.items.length) {
              return PagedFooter(loadingMore: state.loadingMore, hasMore: state.hasMore, error: state.error);
            }
            final contributor = state.items[index];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                leading: GhAvatar(
                  imageUrl: proxy.avatarUrl(contributor.avatarUrl),
                  fallbackText: contributor.login,
                  size: 36,
                ),
                title: Text(contributor.login),
                subtitle: Text('贡献 ${contributor.contributions} 次'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => launchUrl(
                  Uri.parse(contributor.htmlUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
