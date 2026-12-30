import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/core/download/download_controller.dart';
import 'package:ming_store/features/downloads/dynamic_island.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

Future<void> _pumpIsland(WidgetTester tester, List<Override> overrides) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: const MaterialApp(
        home: Scaffold(body: Stack(children: [DynamicIsland()])),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('没有下载任务时不显示灵动岛', (tester) async {
    final overrides = await buildOverrides(
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
    );
    await _pumpIsland(tester, overrides);

    expect(find.textContaining('已完成'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('下载进行中显示灵动岛进度、总数与速度', (tester) async {
    final backend = FakeDownloadBackend();
    final overrides = await buildOverrides(
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
      backend: backend,
    );
    await _pumpIsland(tester, overrides);

    final container = ProviderScope.containerOf(tester.element(find.byType(DynamicIsland)));
    final job = await container.read(downloadControllerProvider.notifier).enqueue(sampleRequest());
    backend.emitProgress(job.taskId, progress: 0.25, totalBytes: 1000, speed: 1024);
    await tester.pumpAndSettle();

    expect(find.textContaining('已完成 0 / 总计 1'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('1.00 KB/s'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('设置中关闭灵动岛后不再显示', (tester) async {
    final backend = FakeDownloadBackend();
    final overrides = await buildOverrides(
      prefsValues: {'ming_store.dynamic_island': false},
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
      backend: backend,
    );
    await _pumpIsland(tester, overrides);

    final container = ProviderScope.containerOf(tester.element(find.byType(DynamicIsland)));
    final job = await container.read(downloadControllerProvider.notifier).enqueue(sampleRequest());
    backend.emitProgress(job.taskId, progress: 0.5);
    await tester.pumpAndSettle();

    expect(find.textContaining('已完成'), findsNothing);
  });
}
