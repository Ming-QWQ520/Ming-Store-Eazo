import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/repo_entities.dart';
import '../../core/domain/repositories/github_repository.dart';
import '../../core/providers/core_providers.dart';

part 'feed_controller.g.dart';

class FeedState {
  const FeedState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.error,
  });

  final List<RepoSummary> items;
  final bool hasMore;
  final bool loadingMore;
  final String? error;

  FeedState copyWith({
    List<RepoSummary>? items,
    bool? hasMore,
    bool? loadingMore,
    String? error,
  }) =>
      FeedState(
        items: items ?? this.items,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        error: error,
      );
}

/// 首页信息流：无限滚动，每次加载 15 个项目。
@riverpod
class FeedController extends _$FeedController {
  static const int perPage = 15;

  late FeedSort _sort;
  int _page = 0;

  @override
  Future<FeedState> build(FeedSort sort) async {
    _sort = sort;
    _page = 1;
    final slice = await ref
        .watch(githubRepositoryProvider)
        .fetchFeed(page: 1, perPage: perPage, sort: sort);
    return FeedState(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref
          .read(githubRepositoryProvider)
          .fetchFeed(page: _page + 1, perPage: perPage, sort: _sort);
      _page += 1;
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...slice.items],
          hasMore: slice.hasMore,
          loadingMore: false,
        ),
      );
    } on Object catch (error) {
      state = AsyncData(current.copyWith(loadingMore: false, error: '$error'));
    }
  }
}
