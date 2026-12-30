import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/actions_entities.dart';
import '../../core/domain/entities/issue_entities.dart';
import '../../core/domain/entities/repo_entities.dart';
import '../../core/providers/core_providers.dart';

part 'paged_controllers.g.dart';

/// 通用的分页列表状态。
class PagedState<T> {
  const PagedState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.error,
  });

  final List<T> items;
  final bool hasMore;
  final bool loadingMore;
  final String? error;

  PagedState<T> copyWith({
    List<T>? items,
    bool? hasMore,
    bool? loadingMore,
    String? error,
  }) =>
      PagedState<T>(
        items: items ?? this.items,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        error: error,
      );
}

@riverpod
class IssuesController extends _$IssuesController {
  static const int perPage = 20;

  late String _owner;
  late String _repo;
  late String _state;
  int _page = 0;

  @override
  Future<PagedState<IssueSummary>> build(String owner, String repo, String issueState) async {
    _owner = owner;
    _repo = repo;
    _state = issueState;
    _page = 1;
    final slice = await ref.watch(githubRepositoryProvider).fetchIssues(
          owner: owner,
          repo: repo,
          state: issueState,
          page: 1,
          perPage: perPage,
        );
    return PagedState<IssueSummary>(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref.read(githubRepositoryProvider).fetchIssues(
            owner: _owner,
            repo: _repo,
            state: _state,
            page: _page + 1,
            perPage: perPage,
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

@riverpod
class PullsController extends _$PullsController {
  static const int perPage = 20;

  late String _owner;
  late String _repo;
  late String _state;
  int _page = 0;

  @override
  Future<PagedState<PullSummary>> build(String owner, String repo, String pullState) async {
    _owner = owner;
    _repo = repo;
    _state = pullState;
    _page = 1;
    final slice = await ref.watch(githubRepositoryProvider).fetchPulls(
          owner: owner,
          repo: repo,
          state: pullState,
          page: 1,
          perPage: perPage,
        );
    return PagedState<PullSummary>(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref.read(githubRepositoryProvider).fetchPulls(
            owner: _owner,
            repo: _repo,
            state: _state,
            page: _page + 1,
            perPage: perPage,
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

@riverpod
class ActionsController extends _$ActionsController {
  static const int perPage = 10;

  late String _owner;
  late String _repo;
  int _page = 0;

  @override
  Future<PagedState<WorkflowRun>> build(String owner, String repo) async {
    _owner = owner;
    _repo = repo;
    _page = 1;
    final slice = await ref.watch(githubRepositoryProvider).fetchWorkflowRuns(
          owner: owner,
          repo: repo,
          page: 1,
          perPage: perPage,
        );
    return PagedState<WorkflowRun>(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref.read(githubRepositoryProvider).fetchWorkflowRuns(
            owner: _owner,
            repo: _repo,
            page: _page + 1,
            perPage: perPage,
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

@riverpod
class ContributorsController extends _$ContributorsController {
  static const int perPage = 20;

  late String _owner;
  late String _repo;
  int _page = 0;

  @override
  Future<PagedState<Contributor>> build(String owner, String repo) async {
    _owner = owner;
    _repo = repo;
    _page = 1;
    final slice = await ref.watch(githubRepositoryProvider).fetchContributors(
          owner: owner,
          repo: repo,
          page: 1,
          perPage: perPage,
        );
    return PagedState<Contributor>(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref.read(githubRepositoryProvider).fetchContributors(
            owner: _owner,
            repo: _repo,
            page: _page + 1,
            perPage: perPage,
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

@riverpod
class CommitsController extends _$CommitsController {
  static const int perPage = 20;

  late String _owner;
  late String _repo;
  late String _branch;
  int _page = 0;

  @override
  Future<PagedState<CommitSummary>> build(String owner, String repo, String branch) async {
    _owner = owner;
    _repo = repo;
    _branch = branch;
    _page = 1;
    final slice = await ref.watch(githubRepositoryProvider).fetchCommits(
          owner: owner,
          repo: repo,
          branch: branch,
          page: 1,
          perPage: perPage,
        );
    return PagedState<CommitSummary>(items: slice.items, hasMore: slice.hasMore);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final slice = await ref.read(githubRepositoryProvider).fetchCommits(
            owner: _owner,
            repo: _repo,
            branch: _branch,
            page: _page + 1,
            perPage: perPage,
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
