import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/domain/entities/download_record.dart';
import '../core/download/download_controller.dart';
import '../core/download/download_models.dart';
import '../core/providers/core_providers.dart';
import '../features/downloads/dynamic_island.dart';
import '../features/downloads/install_helper.dart';
import '../shared/widgets/navigation_dock.dart';

/// 全局 SnackBar 入口（用于下载完成 / 哈希校验失败等提示）。
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// 底部悬浮导航栏 + 灵动岛 的 Shell。
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  Widget build(BuildContext context) {
    ref.listen<DownloadTasksState>(downloadControllerProvider, _onTasksChanged);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          widget.navigationShell,
          const Positioned(left: 0, right: 0, top: 0, child: DynamicIsland()),
        ],
      ),
      bottomNavigationBar: NavigationDock(
        currentIndex: widget.navigationShell.currentIndex,
        onSelected: _onDestinationSelected,
      ),
    );
  }

  void _onDestinationSelected(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _onTasksChanged(DownloadTasksState? previous, DownloadTasksState next) {
    if (previous == null) return;
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    for (final job in next.jobs.values) {
      final old = previous.jobs[job.taskId];
      if (old == null || old.status == job.status) continue;

      if (job.status == DownloadStatus.completed) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('${job.assetName} 下载完成并通过校验'),
            action: SnackBarAction(
              label: job.assetName.toLowerCase().endsWith('.apk') ? '安装' : '打开',
              onPressed: () => _openRecord(job),
            ),
          ),
        );
      } else if (job.status == DownloadStatus.failed && job.error != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('${job.assetName}：${job.error}'),
            duration: const Duration(seconds: 6),
          ),
        );
      }
    }
  }

  Future<void> _openRecord(DownloadJob job) async {
    final records = await ref.read(libraryRepositoryProvider).listRecords();
    DownloadRecord? match;
    for (final record in records) {
      if (record.owner == job.owner && record.repo == job.repo && record.assetName == job.assetName) {
        match = record;
      }
    }
    if (match == null) return;
    final context = navigatorKey.currentContext;
    if (context == null) return;
    await openDownloadedFile(context, match.filePath);
  }
}

/// 供 Shell 之外的跳转/提示使用。
final navigatorKey = GlobalKey<NavigatorState>();

/// 首页路径常量（避免循环依赖路由文件）。
const String feedRoute = '/feed';

/// 从任意位置回到首页。
void goFeed(BuildContext context) {
  context.go(feedRoute);
}
