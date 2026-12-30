import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/repo_entities.dart';
import '../../core/providers/core_providers.dart';

part 'search_controller.g.dart';

/// 搜索参数（作为 family 参数，需实现 == / hashCode）。
class SearchQuery {
  const SearchQuery({
    this.query = '',
    this.language,
    this.minStars,
    this.pushedWithinDays,
    this.sort = 'best-match',
  });

  final String query;
  final String? language;
  final int? minStars;
  final int? pushedWithinDays;
  final String sort;

  bool get isEmpty => query.trim().isEmpty && language == null && minStars == null && pushedWithinDays == null;

  SearchQuery copyWith({
    String? query,
    String? language,
    bool clearLanguage = false,
    int? minStars,
    bool clearMinStars = false,
    int? pushedWithinDays,
    bool clearPushedWithinDays = false,
    String? sort,
  }) =>
      SearchQuery(
        query: query ?? this.query,
        language: clearLanguage ? null : (language ?? this.language),
        minStars: clearMinStars ? null : (minStars ?? this.minStars),
        pushedWithinDays: clearPushedWithinDays ? null : (pushedWithinDays ?? this.pushedWithinDays),
        sort: sort ?? this.sort,
      );

  @override
  bool operator ==(Object other) =>
      other is SearchQuery &&
      other.query == query &&
      other.language == language &&
      other.minStars == minStars &&
      other.pushedWithinDays == pushedWithinDays &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(query, language, minStars, pushedWithinDays, sort);
}

class SearchState {
  const SearchState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.error,
  });

  final List<RepoSummary> items;
  final bool hasMore;
  final bool loadingMore;
  final String? error;

  SearchState copyWith({
    List<RepoSummary>? items,
    bool? hasMore,
    bool? loadingMore,
    String? error,
  }) =>
      SearchState(
        items: items ?? this.items,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        error: error,
      );
}

@riverpod
class SearchController extends _$SearchController {
  static const int perPage = 20;

  late SearchQuery _query;
  int _page = 0;

  @override
  Future<SearchState> build(SearchQuery params) async {
    _query = params;
    if (params.isEmpty) {
      return const SearchState(items: [], hasMore: false);
    }
    _page = 1;
    final slice = await ref.watch(githubRepositoryProvider).searchRepos(
          query: params.query,
          page: 1,
          perPage: perPage,
          language: params.language,
          minStars: params.minStars,
          pushedWithinDays: params.pushedWithinDays,
          sort: params.sort,
        );
    return SearchState(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref.read(githubRepositoryProvider).searchRepos(
            query: _query.query,
            page: _page + 1,
            perPage: perPage,
            language: _query.language,
            minStars: _query.minStars,
            pushedWithinDays: _query.pushedWithinDays,
            sort: _query.sort,
          );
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
