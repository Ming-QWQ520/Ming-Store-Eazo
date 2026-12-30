import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/core_providers.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/code_highlight.dart';
import '../../shared/widgets/common_views.dart';
import '../../shared/widgets/gh_avatar.dart';
import '../../shared/widgets/markdown_view.dart';
import 'repo_detail_controllers.dart';

class PullDetailPage extends ConsumerWidget {
  const PullDetailPage({
    super.key,
    required this.owner,
    required this.repo,
    required this.number,
  });

  final String owner;
  final String repo;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pullDetailProvider(owner, repo, number));
    final proxy = ref.watch(ghProxyProvider);

    return Scaffold(
      appBar: AppBar(title: Text('$owner/$repo PR #$number')),
      body: async.when(
        loading: () => const LoadingView(message: '加载 PR 详情…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(pullDetailProvider(owner, repo, number)),
        ),
        data: (bundle) {
          final pull = bundle.pull;
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(pull.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${pull.headBranch} → ${pull.baseBranch}', style: const TextStyle(fontSize: 12)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GhAvatar(imageUrl: proxy.avatarUrl(pull.avatarUrl), fallbackText: pull.author, size: 18),
                        const SizedBox(width: 4),
                        Text(pull.author, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    Text(formatDateTime(pull.createdAt), style: const TextStyle(fontSize: 12)),
                    Text(pull.isOpen ? 'Open' : 'Closed', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    if (pull.isDraft) const Text('草稿', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const Divider(),
              if ((pull.body ?? '').trim().isEmpty)
                const Padding(padding: EdgeInsets.all(16), child: Text('（PR 没有描述）'))
              else
                MarkdownView(data: pull.body!),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text('变更文件（${bundle.files.length}）', style: theme.textTheme.titleSmall),
              ),
              for (final file in bundle.files)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Card(
                    child: ExpansionTile(
                      shape: const Border(),
                      title: Text(file.filename, style: const TextStyle(fontSize: 13)),
                      subtitle: Text(
                        '${file.status} · +${file.additions} -${file.deletions}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      children: [
                        if (file.patch == null || file.patch!.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('没有 diff（可能是二进制文件或改动过大）'),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: CodeBlockView(
                              code: file.patch!,
                              language: CodeLanguage.plain,
                              maxHeight: 320,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text('评论（${bundle.comments.length}）', style: theme.textTheme.titleSmall),
              ),
              for (final comment in bundle.comments) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      GhAvatar(imageUrl: proxy.avatarUrl(comment.avatarUrl), fallbackText: comment.author, size: 24),
                      const SizedBox(width: 8),
                      Text(comment.author, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(width: 8),
                      Text(formatRelativeTime(comment.createdAt), style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                MarkdownView(data: comment.body, padding: const EdgeInsets.fromLTRB(16, 4, 16, 8)),
              ],
            ],
          );
        },
      ),
    );
  }
}
