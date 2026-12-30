import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/features/library/library_page.dart';
import 'package:ming_store/shared/utils/formatters.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  testWidgets('Library 展示已下载项目分组、版本与大小', (tester) async {
    final library = InMemoryLibraryRepository();
    final record = await library.saveRecord(sampleRecord());
    final overrides = await buildOverrides(github: FakeGitHubRepository(), library: library);

    await pumpWithRouter(tester, const LibraryPage(), overrides: overrides);

    expect(find.text('flutter/flutter'), findsOneWidget);
    expect(find.text('v0.1.0'), findsOneWidget);
    expect(find.textContaining('app.apk'), findsOneWidget);
    expect(find.textContaining(formatBytes(record.sizeBytes)), findsOneWidget);
    expect(find.text('检查更新'), findsOneWidget);
  });

  testWidgets('没有下载记录时显示空状态', (tester) async {
    final overrides = await buildOverrides(
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
    );
    await pumpWithRouter(tester, const LibraryPage(), overrides: overrides);
    expect(find.textContaining('还没有已下载的项目'), findsOneWidget);
  });

  testWidgets('点击检查更新且仓库没有 Release 时给出提示', (tester) async {
    final library = InMemoryLibraryRepository();
    await library.saveRecord(sampleRecord());
    final github = FakeGitHubRepository()..latestRelease = null;
    final overrides = await buildOverrides(github: github, library: library);

    await pumpWithRouter(tester, const LibraryPage(), overrides: overrides);
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();

    expect(find.text('该仓库没有可下载的 Release'), findsOneWidget);
  });

  testWidgets('存在新版本时弹出更新确认对话框', (tester) async {
    final library = InMemoryLibraryRepository();
    await library.saveRecord(sampleRecord(tag: 'v0.1.0'));
    final github = FakeGitHubRepository()
      ..latestRelease = sampleRelease(tag: 'v0.2.0');
    final overrides = await buildOverrides(github: github, library: library);

    await pumpWithRouter(tester, const LibraryPage(), overrides: overrides);
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();

    expect(find.textContaining('发现新版本 v0.2.0'), findsOneWidget);
    expect(find.textContaining('当前本地版本：v0.1.0'), findsOneWidget);
    expect(find.text('更新'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
  });
}
