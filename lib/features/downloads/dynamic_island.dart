import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../core/download/download_controller.dart';
import '../../core/download/download_models.dart';
import '../../core/liquid_glass/liquid_glass_pane.dart';
import '../../core/providers/settings_controller.dart';
import '../../shared/utils/formatters.dart';

/// APP 内顶部的灵动岛样式下载进度（仅前台可见，可在设置中关闭）。
class DynamicIsland extends ConsumerWidget {
  const DynamicIsland({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(settingsControllerProvider.select((settings) => settings.dynamicIslandEnabled));
    final tasks = ref.watch(downloadControllerProvider);
    final aggregate = tasks.aggregate;

    if (!enabled || !aggregate.hasActive) {
      return const SizedBox.shrink();
    }

    final running = tasks.list.where((job) => job.status == DownloadStatus.running).toList();
    final current = running.isNotEmpty ? running.first : tasks.activeJobs.first;
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        child: GestureDetector(
          onTap: () => context.go(Routes.downloads),
          child: LiquidGlassPane(
            borderRadius: BorderRadius.circular(26),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.downloading_rounded, size: 16, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        current.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(current.progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: aggregate.overallFraction,
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '已完成 ${aggregate.completed} / 总计 ${aggregate.total}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    const Spacer(),
                    Text(
                      formatSpeed(aggregate.speedBytesPerSecond),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
