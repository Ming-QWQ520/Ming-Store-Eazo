import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/features/feed/feed_page.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  testWidgets('首页信息流渲染项目卡片（星标、语言、更新时间）', (tester) async {
    final github = FakeGitHubRepository(feed: [sampleRepoSummary()]);
    final overrides = await buildOverrides(
      github: github,
      library: InMemoryLibraryRepository(),
    );

    await pumpWithScope(tester, const FeedPage(), overrides: overrides);

    expect(find.text('Ming-Store'), findsOneWidget);
    expect(find.text('flutter/flutter'), findsOneWidget);
    expect(find.text('160k'), findsOneWidget);
    expect(find.text('Dart'), findsOneWidget);
    expect(find.text('近期热门'), findsOneWidget);
  });

  testWidgets('已下载的项目显示“已下载”标记', (tester) async {
    final github = FakeGitHubRepository(feed: [sampleRepoSummary()]);
    final library = InMemoryLibraryRepository();
    await library.saveRecord(sampleRecord());

    final overrides = await buildOverrides(github: github, library: library);
    await pumpWithScope(tester, const FeedPage(), overrides: overrides);

    expect(find.text('已下载'), findsOneWidget);
  });

  testWidgets('接口失败时显示错误占位与重试按钮', (tester) async {
    final github = FakeGitHubRepository()..error = Exception('rate limited');
    final overrides = await buildOverrides(
      github: github,
      library: InMemoryLibraryRepository(),
    );

    await pumpWithScope(tester, const FeedPage(), overrides: overrides);

    expect(find.text('重试'), findsOneWidget);
    expect(find.textContaining('rate limited'), findsOneWidget);
  });
}
