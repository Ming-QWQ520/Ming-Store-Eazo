import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/common_views.dart';
import '../repo_detail_controllers.dart';

class CodeTab extends ConsumerStatefulWidget {
  const CodeTab({
    super.key,
    required this.owner,
    required this.repo,
    required this.branch,
  });

  final String owner;
  final String repo;
  final String branch;

  @override
  ConsumerState<CodeTab> createState() => _CodeTabState();
}

class _CodeTabState extends ConsumerState<CodeTab> {
  String _path = '';

  @override
  void didUpdateWidget(CodeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.branch != widget.branch) {
      _path = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(directoryContentsProvider(widget.owner, widget.repo, widget.branch, _path));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Icon(Icons.account_tree_rounded, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(() => _path = ''),
                        child: const Text('/'),
                      ),
                      for (final segment in _segments())
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => setState(() => _path = segment.$1),
                          child: Text(segment.$2),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const LoadingView(message: '加载目录…'),
            error: (error, _) => ErrorView(
              message: error.toString().replaceFirst('Exception: ', ''),
              onRetry: () => ref.invalidate(
                directoryContentsProvider(widget.owner, widget.repo, widget.branch, _path),
              ),
            ),
            data: (entries) {
              if (entries.isEmpty) {
                return const EmptyView(message: '空目录');
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                      leading: Icon(
                        entry.isDirectory ? Icons.folder_rounded : Icons.description_outlined,
                        color: entry.isDirectory ? const Color(0xFFE3A008) : null,
                      ),
                      title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: entry.isDirectory ? null : Text(formatBytes(entry.size)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        if (entry.isDirectory) {
                          setState(() => _path = entry.path);
                        } else {
                          context.push(
                            Routes.repoBlob(widget.owner, widget.repo, widget.branch, entry.path),
                          );
                        }
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  List<(String, String)> _segments() {
    final parts = _path.split('/').where((segment) => segment.isNotEmpty).toList();
    final result = <(String, String)>[];
    var accumulated = '';
    for (final part in parts) {
      accumulated = accumulated.isEmpty ? part : '$accumulated/$part';
      result.add((accumulated, part));
    }
    return result;
  }
}
