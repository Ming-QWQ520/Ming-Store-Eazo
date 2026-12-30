import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/entities/download_record.dart';
import '../../core/download/download_controller.dart';
import '../../core/download/download_models.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_views.dart';
import '../library/library_controller.dart';
import 'install_helper.dart';

class DownloadsPage extends ConsumerWidget {
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(downloadControllerProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    final records = ref.watch(libraryControllerProvider).valueOrNull ?? const <DownloadRecord>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('下载管理'),
        actions: [
          IconButton(
            tooltip: '全部暂停',
            icon: const Icon(Icons.pause_circle_outline_rounded),
            onPressed: tasks.hasActive ? controller.pauseAll : null,
          ),
          IconButton(
            tooltip: '全部继续',
            icon: const Icon(Icons.play_circle_outline_rounded),
            onPressed: tasks.list.any((job) => job.status == DownloadStatus.paused)
                ? controller.resumeAll
                : null,
          ),
          IconButton(
            tooltip: '清除已完成',
            icon: const Icon(Icons.cleaning_services_rounded),
            onPressed: tasks.finishedJobs.isEmpty ? null : controller.clearFinished,
          ),
        ],
      ),
      body: tasks.list.isEmpty
          ? const EmptyView(message: '还没有下载任务', icon: Icons.download_outlined)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 120),
              itemCount: tasks.list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final job = tasks.list[index];
                DownloadRecord? record;
                for (final item in records) {
                  if (item.owner == job.owner && item.repo == job.repo && item.assetName == job.assetName) {
                    record = item;
                    break;
                  }
                }
                return _JobCard(job: job, record: record);
              },
            ),
    );
  }
}

class _JobCard extends ConsumerWidget {
  const _JobCard({required this.job, required this.record});

  final DownloadJob job;
  final DownloadRecord? record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(downloadControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final progress = job.progress.clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_statusIcon, size: 18, color: _statusColor(scheme)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    job.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(job.status.label, style: TextStyle(fontSize: 12, color: _statusColor(scheme))),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: progress, minHeight: 6),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${(progress * 100).toStringAsFixed(0)}% · ${formatBytes(job.bytesDownloaded)}'
                  ' / ${formatBytes(job.totalBytes)}',
                  style: const TextStyle(fontSize: 12),
                ),
                const Spacer(),
                if (job.status == DownloadStatus.running)
                  Text(formatSpeed(job.speedBytesPerSecond), style: const TextStyle(fontSize: 12)),
              ],
            ),
            if (job.error != null) ...[
              const SizedBox(height: 8),
              Text(
                job.error!,
                style: TextStyle(fontSize: 12, color: scheme.error),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                if (job.status == DownloadStatus.running || job.status == DownloadStatus.queued)
                  TextButton.icon(
                    onPressed: () => controller.pause(job.taskId),
                    icon: const Icon(Icons.pause_rounded, size: 18),
                    label: const Text('暂停'),
                  ),
                if (job.status == DownloadStatus.paused)
                  TextButton.icon(
                    onPressed: () => controller.resume(job.taskId),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('继续'),
                  ),
                if (job.status.isActive || job.status == DownloadStatus.paused)
                  TextButton.icon(
                    onPressed: () => controller.cancel(job.taskId),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('取消'),
                  ),
                if (job.status == DownloadStatus.completed && record != null)
                  FilledButton.tonalIcon(
                    onPressed: () => openDownloadedFile(context, record!.filePath),
                    icon: Icon(job.assetName.toLowerCase().endsWith('.apk')
                        ? Icons.install_mobile_rounded
                        : Icons.folder_open_rounded),
                    label: Text(job.assetName.toLowerCase().endsWith('.apk') ? '安装' : '打开'),
                  ),
                if (job.status == DownloadStatus.failed)
                  TextButton.icon(
                    onPressed: () {
                      controller.cancel(job.taskId);
                      controller.enqueue(
                        DownloadRequest(
                          owner: job.owner,
                          repo: job.repo,
                          tag: job.tag,
                          assetName: job.assetName,
                          downloadUrl: job.url,
                          sizeBytes: job.totalBytes,
                          expectedSha256: job.expectedSha256,
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('重新下载'),
                  ),
                const Spacer(),
                if (job.status.isFinal)
                  TextButton(
                    onPressed: controller.clearFinished,
                    child: const Text('移除'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData get _statusIcon {
    switch (job.status) {
      case DownloadStatus.completed:
        return Icons.check_circle_rounded;
      case DownloadStatus.failed:
        return Icons.error_rounded;
      case DownloadStatus.paused:
        return Icons.pause_circle_rounded;
      case DownloadStatus.canceled:
        return Icons.cancel_rounded;
      case DownloadStatus.running:
        return Icons.downloading_rounded;
      case DownloadStatus.queued:
        return Icons.schedule_rounded;
    }
  }

  Color _statusColor(ColorScheme scheme) {
    switch (job.status) {
      case DownloadStatus.completed:
        return const Color(0xFF2E9E5B);
      case DownloadStatus.failed:
        return scheme.error;
      default:
        return scheme.primary;
    }
  }
}
