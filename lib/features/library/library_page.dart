import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/entities/download_record.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_views.dart';
import '../downloads/download_actions.dart';
import '../downloads/install_helper.dart';
import 'library_controller.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(libraryControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(libraryControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(message: '读取已下载项目…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(libraryControllerProvider),
        ),
        data: (records) {
          if (records.isEmpty) {
            return const EmptyView(
              message: '还没有已下载的项目\n在项目详情页点击“下载最新 Release”',
              icon: Icons.inventory_2_outlined,
            );
          }
          final grouped = <String, List<DownloadRecord>>{};
          for (final record in records) {
            grouped.putIfAbsent(record.fullName, () => []).add(record);
          }
          final keys = grouped.keys.toList();
          return RefreshIndicator(
            onRefresh: () => ref.read(libraryControllerProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 120),
              itemCount: keys.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final key = keys[index];
                return _RepoGroupCard(repoKey: key, records: grouped[key]!);
              },
            ),
          );
        },
      ),
    );
  }
}

class _RepoGroupCard extends ConsumerWidget {
  const _RepoGroupCard({required this.repoKey, required this.records});

  final String repoKey;
  final List<DownloadRecord> records;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = records.reduce((a, b) => a.downloadedAt.isAfter(b.downloadedAt) ? a : b);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.folder_special_rounded, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    repoKey,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    latest.tag,
                    style: TextStyle(fontSize: 11, color: theme.colorScheme.onSecondaryContainer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final record in records) ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(record.assetName, style: const TextStyle(fontSize: 13)),
                        Text(
                          '${formatBytes(record.sizeBytes)} · ${formatDateTime(record.downloadedAt)}'
                          ' · SHA-256 ${record.sha256.isEmpty ? '未记录' : record.sha256.substring(0, 12)}…',
                          style: const TextStyle(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: record.assetName.toLowerCase().endsWith('.apk') ? '安装' : '打开',
                    icon: const Icon(Icons.open_in_new_rounded, size: 20),
                    onPressed: () => openDownloadedFile(context, record.filePath),
                  ),
                  IconButton(
                    tooltip: '删除',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () => _confirmDelete(context, ref, record),
                  ),
                ],
              ),
              if (record != records.last) const Divider(),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => checkAndPromptDownload(
                    context,
                    ref,
                    owner: latest.owner,
                    repo: latest.repo,
                    existing: latest,
                  ),
                  icon: const Icon(Icons.system_update_alt_rounded, size: 18),
                  label: const Text('检查更新'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => _confirmDeleteRepo(context, ref),
                  child: const Text('删除全部'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, DownloadRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除本地文件？'),
        content: Text('将删除 ${record.assetName} 及其 Library 记录。'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('删除')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(libraryControllerProvider.notifier).deleteRecord(record);
  }

  Future<void> _confirmDeleteRepo(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除该项目的全部本地文件？'),
        content: Text('将删除 $repoKey 的所有本地文件与记录。'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('删除')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(libraryControllerProvider.notifier).deleteRecordsOfRepo(records.first.owner, records.first.repo);
  }
}
