import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/common_views.dart';
import '../../../shared/widgets/markdown_view.dart';
import '../readme_translation_controller.dart';
import '../repo_detail_controllers.dart';

/// README Tab：默认显示译文（覆盖原文），可切换原文。
class ReadmeTab extends ConsumerWidget {
  const ReadmeTab({
    super.key,
    required this.owner,
    required this.repo,
    required this.branch,
  });

  final String owner;
  final String repo;
  final String branch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readmeAsync = ref.watch(readmeContentProvider(owner, repo, branch));
    final translationAsync = ref.watch(readmeTranslationProvider(owner, repo, branch));
    final showOriginal = ref.watch(readmeShowOriginalProvider(owner, repo));
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return readmeAsync.when(
      loading: () => const LoadingView(message: '正在加载 README…'),
      error: (error, _) => ErrorView(
        message: error.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.invalidate(readmeContentProvider(owner, repo, branch)),
      ),
      data: (readme) {
        if (readme.trim().isEmpty) {
          return const EmptyView(message: '该仓库暂无 README', icon: Icons.description_outlined);
        }
        final translated = translationAsync.valueOrNull;
        final hasTranslation = translated != null && translated.trim().isNotEmpty;
        final showTranslation = hasTranslation && !showOriginal;

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              child: Row(
                children: [
                  Icon(Icons.menu_book_rounded, size: 16, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _statusText(
                        translationAsync.isLoading,
                        translationAsync.hasError,
                        hasTranslation,
                        showOriginal,
                      ),
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (translationAsync.hasError)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: '重试翻译',
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      onPressed: () => ref.invalidate(readmeTranslationProvider(owner, repo, branch)),
                    ),
                  if (hasTranslation)
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      segments: const [
                        ButtonSegment(value: false, label: Text('译文')),
                        ButtonSegment(value: true, label: Text('原文')),
                      ],
                      selected: {showOriginal},
                      onSelectionChanged: (selection) {
                        ref
                            .read(readmeShowOriginalProvider(owner, repo).notifier)
                            .setShowOriginal(selection.first);
                      },
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: MarkdownView(data: showTranslation ? translated : readme),
              ),
            ),
          ],
        );
      },
    );
  }

  String _statusText(bool loading, bool hasError, bool hasTranslation, bool showOriginal) {
    if (loading) return '正在翻译 README…（当前显示原文）';
    if (hasError) return '翻译失败，已显示原文';
    if (hasTranslation) return showOriginal ? '正在查看原文' : '正在查看译文（LLM 翻译）';
    return '未配置翻译供应商，显示原文';
  }
}
