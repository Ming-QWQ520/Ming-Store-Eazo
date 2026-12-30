import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/entities/issue_entities.dart';
import 'package:ming_store/core/domain/entities/translation_provider_config.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/features/detail/repo_detail_page.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  testWidgets('详情页展示仓库主、仓库名、简介、标签与统计信息', (tester) async {
    final github = FakeGitHubRepository(
      detail: sampleRepoDetail(),
      topics: const ['flutter', 'dart'],
      readme: '# Flutter\n\nFlutter 是一个 UI 工具包。',
      issues: [
        IssueSummary(
          number: 12,
          title: '一个示例议题',
          state: 'open',
          isPullRequest: false,
          author: 'alice',
          avatarUrl: '',
          createdAt: DateTime.utc(2026, 12, 1),
          updatedAt: DateTime.utc(2026, 12, 2),
          comments: 1,
          labels: const [IssueLabel(name: 'bug', color: 'ff0000')],
          htmlUrl: 'https://github.com/flutter/flutter/issues/12',
          body: '问题描述',
        ),
      ],
    );
    final overrides = await buildOverrides(
      github: github,
      library: InMemoryLibraryRepository(),
      cache: InMemoryTranslationCache(),
    );

    await pumpWithScope(
      tester,
      const RepoDetailPage(owner: 'flutter', repo: 'flutter'),
      overrides: overrides,
    );

    expect(find.text('flutter'), findsWidgets);
    expect(find.text('flutter/flutter'), findsWidgets);
    expect(find.textContaining('160k Star'), findsOneWidget);
    expect(find.textContaining('关注者'), findsOneWidget);
    expect(find.text('dart'), findsWidgets);
    expect(find.text('README'), findsOneWidget);
    expect(find.text('议题'), findsOneWidget);
    expect(find.text('PR'), findsOneWidget);
    expect(find.text('Actions'), findsOneWidget);
    expect(find.text('贡献者'), findsOneWidget);
    expect(find.text('代码'), findsOneWidget);
    expect(find.text('提交'), findsOneWidget);
    expect(find.textContaining('下载最新 Release'), findsOneWidget);
  });

  testWidgets('切换到议题 Tab 显示议题列表', (tester) async {
    final github = FakeGitHubRepository(
      detail: sampleRepoDetail(),
      topics: const [],
      readme: '# Flutter',
      issues: [
        IssueSummary(
          number: 12,
          title: '一个示例议题',
          state: 'open',
          isPullRequest: false,
          author: 'alice',
          avatarUrl: '',
          createdAt: DateTime.utc(2026, 12, 1),
          updatedAt: DateTime.utc(2026, 12, 2),
          comments: 1,
          labels: const [],
          htmlUrl: '',
          body: '',
        ),
      ],
    );
    final overrides = await buildOverrides(
      github: github,
      library: InMemoryLibraryRepository(),
      cache: InMemoryTranslationCache(),
    );

    await pumpWithScope(
      tester,
      const RepoDetailPage(owner: 'flutter', repo: 'flutter'),
      overrides: overrides,
    );

    await tester.tap(find.text('议题'));
    await tester.pumpAndSettle();

    expect(find.textContaining('一个示例议题'), findsOneWidget);
  });

  testWidgets('README 默认显示译文，可切换到原文', (tester) async {
    final provider = TranslationProviderConfig.deepSeek.copyWith(apiKey: 'sk-test');
    final github = FakeGitHubRepository(
      detail: sampleRepoDetail(),
      topics: const [],
      readme: '# Title\n\nBody text in english.',
    );
    final overrides = await buildOverrides(
      prefsValues: {
        'ming_store.auto_translate': true,
        'ming_store.translation_providers': jsonEncode([provider.toJson()]),
        'ming_store.active_provider': provider.id,
      },
      github: github,
      library: InMemoryLibraryRepository(),
      cache: InMemoryTranslationCache(),
      chatClient: FakeChatCompletionClient(
        responder: (content) => content.replaceAll('Title', '标题').replaceAll('Body text in english.', '英文正文'),
      ),
    );

    await pumpWithScope(
      tester,
      const RepoDetailPage(owner: 'flutter', repo: 'flutter'),
      overrides: overrides,
    );
    await tester.pumpAndSettle();

    expect(find.text('正在查看译文（LLM 翻译）'), findsOneWidget);
    expect(find.text('译文'), findsOneWidget);
    expect(find.text('原文'), findsOneWidget);

    await tester.tap(find.text('原文'));
    await tester.pumpAndSettle();

    expect(find.text('正在查看原文'), findsOneWidget);
  });

  testWidgets('未配置翻译供应商时 README 显示原文并给出提示', (tester) async {
    final github = FakeGitHubRepository(
      detail: sampleRepoDetail(),
      topics: const [],
      readme: '# Title\n\nBody',
    );
    final overrides = await buildOverrides(
      github: github,
      library: InMemoryLibraryRepository(),
      cache: InMemoryTranslationCache(),
    );

    await pumpWithScope(
      tester,
      const RepoDetailPage(owner: 'flutter', repo: 'flutter'),
      overrides: overrides,
    );

    expect(find.text('未配置翻译供应商，显示原文'), findsOneWidget);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
  });
}
