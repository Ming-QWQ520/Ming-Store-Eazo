import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_store/core/domain/repositories/github_repository.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/core/download/download_backend.dart';
import 'package:ming_store/core/providers/core_providers.dart';
import 'package:ming_store/core/providers/shared_preferences_provider.dart';
import 'package:ming_store/core/translation/chat_completion_client.dart';
import 'package:ming_store/shared/widgets/gh_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';


/// 构建测试用的 SharedPreferences（带 mock 初始值）。
Future<SharedPreferences> mockPrefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// 组装测试用的 ProviderScope override 列表。
Future<List<Override>> buildOverrides({
  Map<String, Object> prefsValues = const {},
  GitHubRepository? github,
  LibraryRepository? library,
  DownloadBackend? backend,
  TranslationCache? cache,
  ChatCompletionClient? chatClient,
}) async {
  final prefs = await mockPrefs(prefsValues);
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    networkImagesEnabledProvider.overrideWithValue(false),
    if (github != null) githubRepositoryProvider.overrideWithValue(github),
    if (library != null) libraryRepositoryProvider.overrideWithValue(library),
    downloadBackendProvider.overrideWithValue(backend ?? FakeDownloadBackend()),
    if (cache != null) translationCacheProvider.overrideWithValue(cache),
    if (chatClient != null) chatCompletionClientProvider.overrideWithValue(chatClient),
  ];
}

/// 把 widget 包进 ProviderScope + MaterialApp。
Future<void> pumpWithScope(
  WidgetTester tester,
  Widget child, {
  required List<Override> overrides,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: child),
    ),
  );
  await tester.pumpAndSettle();
}

/// 把 widget 包进 ProviderScope + MaterialApp.router（需要 GoRouter 上下文的页面用）。
Future<void> pumpWithRouter(
  WidgetTester tester,
  Widget child, {
  required List<Override> overrides,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => child),
      GoRoute(path: '/downloads', builder: (_, _) => const SizedBox.shrink()),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}
