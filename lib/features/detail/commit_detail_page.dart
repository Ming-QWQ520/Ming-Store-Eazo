import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/core_providers.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/code_highlight.dart';
import '../../shared/widgets/common_views.dart';
import '../../shared/widgets/gh_avatar.dart';
import 'repo_detail_controllers.dart';

class CommitDetailPage extends ConsumerWidget {
  const CommitDetailPage({
    super.key,
    required this.owner,
    required this.repo,
    required this.sha,
  });

  final String owner;
  final String repo;
  final String sha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(commitDetailProvider(owner, repo, sha));
    final proxy = ref.watch(ghProxyProvider);

    return Scaffold(
      appBar: AppBar(title: Text(sha.length > 7 ? sha.substring(0, 7) : sha)),
      body: async.when(
        loading: () => const LoadingView(message: '加载提交详情…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(commitDetailProvider(owner, repo, sha)),
        ),
        data: (commit) {
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GhAvatar(imageUrl: proxy.avatarUrl(commit.avatarUrl ?? ''), fallbackText: commit.authorName, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(commit.message.split('\n').first, style: theme.textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            '${commit.authorName} · ${formatDateTime(commit.date)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 12,
                  children: [
                    Text('+${commit.additions}', style: const TextStyle(color: Color(0xFF2E9E5B), fontSize: 12)),
                    Text('-${commit.deletions}', style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                    Text('${commit.files.length} 个文件', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const Divider(),
              for (final file in commit.files)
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
                          const Padding(padding: EdgeInsets.all(12), child: Text('没有 diff 概要'))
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
            ],
          );
        },
      ),
    );
  }
}
