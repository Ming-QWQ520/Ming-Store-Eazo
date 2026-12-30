import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../shared/widgets/common_views.dart';
import '../../shared/widgets/repo_card.dart';
import 'search_controller.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  SearchQuery _query = const SearchQuery();
  String? _language;
  int? _minStars;
  int? _pushedWithinDays;
  String _sort = 'best-match';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent - 400) {
        ref.read(searchControllerProvider(_query).notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() {
        _query = _query.copyWith(
          query: value,
          language: _language,
          minStars: _minStars,
          pushedWithinDays: _pushedWithinDays,
          sort: _sort,
        );
      });
    });
  }

  void _updateFilters({
    String? language,
    bool clearLanguage = false,
    int? minStars,
    bool clearMinStars = false,
    int? pushedWithinDays,
    bool clearPushedWithinDays = false,
    String? sort,
  }) {
    setState(() {
      if (clearLanguage) _language = null;
      if (language != null) _language = language;
      if (clearMinStars) _minStars = null;
      if (minStars != null) _minStars = minStars;
      if (clearPushedWithinDays) _pushedWithinDays = null;
      if (pushedWithinDays != null) _pushedWithinDays = pushedWithinDays;
      if (sort != null) _sort = sort;
      _query = SearchQuery(
        query: _textController.text,
        language: _language,
        minStars: _minStars,
        pushedWithinDays: _pushedWithinDays,
        sort: _sort,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchControllerProvider(_query));

    return Scaffold(
      appBar: AppBar(title: const Text('搜索项目')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _textController,
              onChanged: _onQueryChanged,
              onSubmitted: (value) => _onQueryChanged(value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '搜索 GitHub 项目，例如 flutter / tray icon',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _textController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _textController.clear();
                          _onQueryChanged('');
                        },
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _FilterChipMenu<String>(
                  icon: Icons.code_rounded,
                  label: _language == null ? '语言' : _language!,
                  options: const {
                    'Kotlin': 'Kotlin',
                    'Dart': 'Dart',
                    'Java': 'Java',
                    'Python': 'Python',
                    'JavaScript': 'JavaScript',
                    'TypeScript': 'TypeScript',
                    'Go': 'Go',
                    'Rust': 'Rust',
                    'C++': 'C++',
                  },
                  selected: _language,
                  onSelected: (value) => value == null
                      ? _updateFilters(clearLanguage: true)
                      : _updateFilters(language: value),
                ),
                const SizedBox(width: 8),
                _FilterChipMenu<int>(
                  icon: Icons.star_rounded,
                  label: _minStars == null ? 'Star' : '≥ ${_minStars!} star',
                  options: const {50: '≥ 50', 100: '≥ 100', 500: '≥ 500', 1000: '≥ 1000'},
                  selected: _minStars,
                  onSelected: (value) =>
                      value == null ? _updateFilters(clearMinStars: true) : _updateFilters(minStars: value),
                ),
                const SizedBox(width: 8),
                _FilterChipMenu<int>(
                  icon: Icons.update_rounded,
                  label: _pushedWithinDays == null ? '更新时间' : '${_pushedWithinDays!} 天内更新',
                  options: const {7: '7 天内', 30: '30 天内', 180: '半年内', 365: '一年内'},
                  selected: _pushedWithinDays,
                  onSelected: (value) => value == null
                      ? _updateFilters(clearPushedWithinDays: true)
                      : _updateFilters(pushedWithinDays: value),
                ),
                const SizedBox(width: 8),
                _FilterChipMenu<String>(
                  icon: Icons.sort_rounded,
                  label: switch (_sort) {
                    'stars' => '最多 Star',
                    'updated' => '最近更新',
                    _ => '最佳匹配',
                  },
                  options: const {'best-match': '最佳匹配', 'stars': '最多 Star', 'updated': '最近更新'},
                  selected: _sort,
                  onSelected: (value) => _updateFilters(sort: value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _query.isEmpty
                ? const EmptyView(message: '输入关键词或选择筛选条件开始搜索', icon: Icons.search_rounded)
                : results.when(
                    loading: () => const LoadingView(message: '搜索中…'),
                    error: (error, _) => ErrorView(
                      message: error.toString().replaceFirst('Exception: ', ''),
                      onRetry: () => ref.invalidate(searchControllerProvider(_query)),
                    ),
                    data: (state) {
                      if (state.items.isEmpty) {
                        return const EmptyView(message: '没有匹配的项目');
                      }
                      return ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
                        itemCount: state.items.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (index >= state.items.length) {
                            if (state.loadingMore) {
                              return const Padding(
                                padding: EdgeInsets.all(18),
                                child: Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.all(18),
                              child: Center(
                                child: Text(
                                  state.hasMore ? '继续滑动加载更多' : '已经到底了',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            );
                          }
                          final repo = state.items[index];
                          return RepoCard(
                            repo: repo,
                            onTap: () => context.push(Routes.repo(repo.owner, repo.name)),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipMenu<T> extends StatelessWidget {
  const _FilterChipMenu({
    required this.icon,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final Map<T, String> options;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = selected != null;
    return PopupMenuButton<Object?>(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (value) => onSelected(value is T ? value : null),
      itemBuilder: (context) => [
        for (final entry in options.entries)
          PopupMenuItem<Object?>(
            value: entry.key,
            child: Row(
              children: [
                if (entry.key == selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: scheme.primary),
                  const SizedBox(width: 6),
                ],
                Text(entry.value),
              ],
            ),
          ),
        if (active) ...[
          const PopupMenuDivider(),
          PopupMenuItem<Object?>(
            value: null,
            child: Row(
              children: [
                Icon(Icons.clear_rounded, size: 16, color: scheme.outline),
                const SizedBox(width: 6),
                const Text('清除'),
              ],
            ),
          ),
        ],
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down_rounded, size: 16, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
