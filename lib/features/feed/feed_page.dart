import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../core/domain/entities/download_record.dart';
import '../../core/domain/entities/repo_entities.dart';
import '../../core/domain/repositories/github_repository.dart';
import '../../shared/widgets/common_views.dart';
import '../../shared/widgets/repo_card.dart';
import '../library/library_controller.dart';
import 'description_translation.dart';
import 'feed_controller.dart';

class FeedPage extends ConsumerStatefulWidget {
  const FeedPage({super.key});

  @override
  ConsumerState<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends ConsumerState<FeedPage> {
  FeedSort _sort = FeedSort.stars;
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
    if (position.pixels >= position.maxScrollExtent - 400) {
      ref.read(feedControllerProvider(_sort).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedAsync = ref.watch(feedControllerProvider(_sort));
    final library = ref.watch(libraryControllerProvider).valueOrNull ?? const <DownloadRecord>[];
    final downloadedRepos = library.map((record) => record.fullName).toSet();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ming-Store'),
        actions: [
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(feedControllerProvider(_sort).notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<FeedSort>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: FeedSort.stars, label: Text('近期热门'), icon: Icon(Icons.local_fire_department_rounded)),
                  ButtonSegment(value: FeedSort.updated, label: Text('最近更新'), icon: Icon(Icons.update_rounded)),
                  ButtonSegment(value: FeedSort.created, label: Text('最近创建'), icon: Icon(Icons.auto_awesome_rounded)),
                ],
                selected: {_sort},
                onSelectionChanged: (selection) {
                  setState(() => _sort = selection.first);
                },
              ),
            ),
          ),
          Expanded(
            child: feedAsync.when(
              loading: () => const LoadingView(message: '正在加载项目…'),
              error: (error, _) => ErrorView(
                message: _describe(error),
                onRetry: () => ref.invalidate(feedControllerProvider(_sort)),
              ),
              data: (state) {
                if (state.items.isEmpty) {
                  return const EmptyView(message: '暂时没有项目，下拉刷新试试');
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(feedControllerProvider(_sort).notifier).refresh(),
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
                    itemCount: state.items.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index >= state.items.length) {
                        return _FeedFooter(state: state);
                      }
                      final repo = state.items[index];
                      return _FeedCard(
                        repo: repo,
                        isDownloaded: downloadedRepos.contains(repo.fullName),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _describe(Object error) {
    final text = error.toString();
    return text.replaceFirst('Exception: ', '');
  }
}

class _FeedFooter extends StatelessWidget {
  const _FeedFooter({required this.state});

  final FeedState state;

  @override
  Widget build(BuildContext context) {
    if (state.loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    if (state.error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text('加载更多失败：${state.error}', style: Theme.of(context).textTheme.bodySmall),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          state.hasMore ? '继续滑动加载更多' : '已经到底了',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

class _FeedCard extends ConsumerWidget {
  const _FeedCard({required this.repo, required this.isDownloaded});

  final RepoSummary repo;
  final bool isDownloaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final description = repo.description;
    String? translated;
    if (description != null && description.trim().isNotEmpty) {
      translated = ref.watch(translatedDescriptionProvider(description)).valueOrNull;
    }
    return RepoCard(
      repo: repo,
      description: translated,
      isDownloaded: isDownloaded,
      onTap: () => context.push(Routes.repo(repo.owner, repo.name)),
    );
  }
}
