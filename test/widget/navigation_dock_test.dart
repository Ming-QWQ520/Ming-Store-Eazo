import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/shared/widgets/navigation_dock.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

Future<void> _pumpDock(
  WidgetTester tester,
  List<Override> overrides, {
  ValueChanged<int>? onSelected,
  int index = 0,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        home: Scaffold(
          bottomNavigationBar: NavigationDock(
            currentIndex: index,
            onSelected: onSelected ?? (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('导航栏包含五个 Tab 并响应点击', (tester) async {
    final overrides = await buildOverrides(
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
    );
    var selected = -1;
    await _pumpDock(tester, overrides, onSelected: (index) => selected = index);

    expect(find.text('首页'), findsOneWidget);
    expect(find.text('搜索'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(selected, 4);
  });

  testWidgets('液态玻璃三档决定导航栏是否使用 BackdropFilter 玻璃材质', (tester) async {
    for (final entry in {
      'none': 0,
      'standard': 1,
      'ultra': 1,
    }.entries) {
      final overrides = await buildOverrides(
        prefsValues: {'ming_store.liquid_glass_mode': entry.key},
        github: FakeGitHubRepository(),
        library: InMemoryLibraryRepository(),
      );
      await _pumpDock(tester, overrides);
      expect(
        find.byType(BackdropFilter),
        findsNWidgets(entry.value),
        reason: '档位 ${entry.key} 的 BackdropFilter 数量不符',
      );
    }
  });

  testWidgets('极致档会绘制色散描边（CustomPaint）', (tester) async {
    final overrides = await buildOverrides(
      prefsValues: {'ming_store.liquid_glass_mode': 'ultra'},
      github: FakeGitHubRepository(),
      library: InMemoryLibraryRepository(),
    );
    await _pumpDock(tester, overrides);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
