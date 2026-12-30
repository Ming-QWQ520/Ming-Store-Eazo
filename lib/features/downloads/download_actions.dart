import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../core/domain/entities/download_record.dart';
import '../../core/download/download_controller.dart';
import '../../core/download/update_service.dart';
import '../../core/providers/core_providers.dart';
import '../../shared/utils/formatters.dart';
import '../library/library_controller.dart';

/// 检查更新 → 用户确认 → 加入下载队列 的完整交互入口。
Future<void> checkAndPromptDownload(
  BuildContext context,
  WidgetRef ref, {
  required String owner,
  required String repo,
  DownloadRecord? existing,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final service = UpdateService(repository: ref.read(githubRepositoryProvider));

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _CheckingDialog(),
  );

  UpdateCheckResult? result;
  Object? failure;
  try {
    result = await service.checkUpdate(owner: owner, repo: repo, currentTag: existing?.tag);
  } on Object catch (error) {
    failure = error;
  }
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();

  if (failure != null) {
    messenger.showSnackBar(
      SnackBar(content: Text('检查更新失败：${failure.toString().replaceFirst('Exception: ', '')}')),
    );
    return;
  }
  if (result == null) {
    messenger.showSnackBar(const SnackBar(content: Text('该仓库没有可下载的 Release')));
    return;
  }

  final UpdateCheckResult resolved = result;

  if (!resolved.hasUpdate && existing != null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('已是最新版本（${resolved.latestTag}）'),
        action: SnackBarAction(
          label: '重新下载',
          onPressed: () => _enqueue(ref, resolved, owner: owner, repo: repo),
        ),
      ),
    );
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(existing == null ? '下载项目释放包' : '发现新版本 ${resolved.latestTag}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('版本：${resolved.latestTag}'),
          if (existing != null) Text('当前本地版本：${existing.tag}'),
          const SizedBox(height: 8),
          Text('文件：${resolved.asset.name}'),
          Text('大小：${formatBytes(resolved.asset.size)}'),
          const SizedBox(height: 8),
          Text(
            resolved.expectedSha256 == null
                ? '该 Release 未提供 SHA-256 校验值，下载完成后将只记录文件哈希。'
                : '下载完成后会校验 SHA-256，校验不通过不会安装。',
            style: Theme.of(dialogContext).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(existing == null ? '下载' : '更新'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;
  _enqueue(ref, resolved, owner: owner, repo: repo);
  messenger.showSnackBar(
    SnackBar(
      content: const Text('已加入下载队列'),
      action: SnackBarAction(label: '查看', onPressed: () => router.go(Routes.downloads)),
    ),
  );
}

void _enqueue(WidgetRef ref, UpdateCheckResult result, {required String owner, required String repo}) {
  ref.read(downloadControllerProvider.notifier).enqueue(
        result.toRequest(owner: owner, repo: repo),
      );
}

class _CheckingDialog extends StatelessWidget {
  const _CheckingDialog();

  @override
  Widget build(BuildContext context) {
    return const AlertDialog(
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 16),
          Text('正在检查最新 Release…'),
        ],
      ),
    );
  }
}

/// 详情页 / Library 的底部下载操作条。
class RepoDownloadBar extends ConsumerWidget {
  const RepoDownloadBar({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoKey = '$owner/$repo';
    final records = ref.watch(libraryControllerProvider).value ?? const <DownloadRecord>[];
    DownloadRecord? existing;
    for (final record in records) {
      if (record.fullName == repoKey) existing = record;
    }
    final job = ref.watch(downloadControllerProvider).jobOfRepo(repoKey);
    final scheme = Theme.of(context).colorScheme;

    if (job != null && job.status.isActive) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: InkWell(
            onTap: () => context.go(Routes.downloads),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${job.status.label} · ${(job.progress * 100).toStringAsFixed(0)}%',
                          style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        formatSpeed(job.speedBytesPerSecond),
                        style: TextStyle(color: scheme.onPrimaryContainer, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: job.progress.clamp(0.0, 1.0)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final hasRecord = existing != null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => checkAndPromptDownload(
              context,
              ref,
              owner: owner,
              repo: repo,
              existing: existing,
            ),
            icon: Icon(hasRecord ? Icons.system_update_alt_rounded : Icons.download_rounded),
            label: Text(
              hasRecord ? '检查更新（已下载 ${existing.tag}）' : '下载最新 Release',
            ),
          ),
        ),
      ),
    );
  }
}
