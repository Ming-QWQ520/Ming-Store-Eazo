import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/core_providers.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_views.dart';
import '../../shared/widgets/gh_avatar.dart';
import '../../shared/widgets/markdown_view.dart';
import 'repo_detail_controllers.dart';

class IssueDetailPage extends ConsumerWidget {
  const IssueDetailPage({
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
    final async = ref.watch(issueDetailProvider(owner, repo, number));
    final proxy = ref.watch(ghProxyProvider);

    return Scaffold(
      appBar: AppBar(title: Text('$owner/$repo #$number')),
      body: async.when(
        loading: () => const LoadingView(message: '加载议题详情…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(issueDetailProvider(owner, repo, number)),
        ),
        data: (bundle) {
          final issue = bundle.issue;
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(issue.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: issue.isOpen
                            ? const Color(0xFF2E9E5B).withValues(alpha: 0.16)
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(issue.isOpen ? 'Open' : 'Closed', style: const TextStyle(fontSize: 11)),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GhAvatar(imageUrl: proxy.avatarUrl(issue.avatarUrl), fallbackText: issue.author, size: 18),
                        const SizedBox(width: 4),
                        Text(issue.author, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    Text(formatDateTime(issue.createdAt), style: const TextStyle(fontSize: 12)),
                    for (final label in issue.labels)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Color(int.tryParse('FF${label.color}', radix: 16) ?? 0xFF888888).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(label.name, style: const TextStyle(fontSize: 10)),
                      ),
                  ],
                ),
              ),
              const Divider(),
              if ((issue.body ?? '').trim().isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('（没有正文）'),
                )
              else
                MarkdownView(data: issue.body!),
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
                const Divider(),
              ],
            ],
          );
        },
      ),
    );
  }
}
