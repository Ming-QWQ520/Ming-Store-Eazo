import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/core/download/download_models.dart';
import 'package:ming_store/core/download/download_controller.dart';
import 'package:ming_store/features/downloads/downloads_page.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  testWidgets('下载管理页展示任务进度、速度与状态，并可暂停', (tester) async {
    final backend = FakeDownloadBackend();
    final overrides = await buildOverrides(
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
      backend: backend,
    );

    await pumpWithScope(tester, const DownloadsPage(), overrides: overrides);
    expect(find.text('还没有下载任务'), findsOneWidget);

    // 通过 ProviderScope 内的容器把任务加入队列
    final element = tester.element(find.byType(DownloadsPage));
    final container = ProviderScope.containerOf(element);
    final job = await container.read(downloadControllerProvider.notifier).enqueue(sampleRequest());
    backend.emitProgress(job.taskId, progress: 0.5, totalBytes: 1000, speed: 2048);
    await tester.pumpAndSettle();

    expect(find.textContaining('ming-store-release.apk'), findsWidgets);
    expect(find.text('下载中'), findsOneWidget);
    expect(find.textContaining('50%'), findsOneWidget);
    expect(find.textContaining('2.00 KB/s'), findsOneWidget);

    await tester.tap(find.text('暂停'));
    await tester.pumpAndSettle();
    expect(backend.paused, [job.taskId]);
  });

  testWidgets('任务失败时展示错误信息与重新下载按钮', (tester) async {
    final backend = FakeDownloadBackend();
    final overrides = await buildOverrides(
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
      backend: backend,
    );

    await pumpWithScope(tester, const DownloadsPage(), overrides: overrides);
    final container = ProviderScope.containerOf(tester.element(find.byType(DownloadsPage)));
    final job = await container.read(downloadControllerProvider.notifier).enqueue(sampleRequest());
    backend.emitStatus(job.taskId, DownloadStatus.failed, error: '哈希校验失败');
    await tester.pumpAndSettle();

    expect(find.text('失败'), findsOneWidget);
    expect(find.textContaining('哈希校验失败'), findsOneWidget);
    expect(find.text('重新下载'), findsOneWidget);
  });
}
