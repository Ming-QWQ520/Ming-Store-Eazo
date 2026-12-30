import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/liquid_glass/liquid_glass_spec.dart';
import '../data/github_repository_impl.dart';
import '../data/library_repository_impl.dart';
import '../database/local_database.dart';
import '../domain/repositories/github_repository.dart';
import '../domain/repositories/library_repository.dart';
import '../download/background_download_backend.dart';
import '../download/download_backend.dart';
import '../download/hash_verifier.dart';
import '../network/gh_proxy.dart';
import '../network/github_client.dart';
import '../translation/chat_completion_client.dart';
import '../translation/translation_service.dart';
import 'settings_controller.dart';

/// 全局 Dio 实例。
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'User-Agent': 'Ming-Store'},
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// gh-proxy 加速开关与 URL 构造器（跟随设置变化）。
final ghProxyProvider = Provider<GhProxy>((ref) {
  final enabled = ref.watch(settingsControllerProvider.select((settings) => settings.useGhProxy));
  return GhProxy(enabled: enabled);
});

final githubClientProvider = Provider<GitHubClient>((ref) {
  return GitHubClient(
    dio: ref.watch(dioProvider),
    tokenProvider: () => ref.read(settingsControllerProvider).githubToken,
  );
});

final githubRepositoryProvider = Provider<GitHubRepository>((ref) {
  return GitHubRepositoryImpl(
    client: ref.watch(githubClientProvider),
    proxy: ref.watch(ghProxyProvider),
  );
});

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  final database = LocalDatabase();
  ref.onDispose(database.close);
  return database;
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return SqliteLibraryRepository(ref.watch(localDatabaseProvider));
});

final translationCacheProvider = Provider<TranslationCache>((ref) {
  return SqliteTranslationCache(ref.watch(localDatabaseProvider));
});

final chatCompletionClientProvider = Provider<ChatCompletionClient>((ref) {
  return OpenAiCompatibleClient(dio: ref.watch(dioProvider));
});

final translationServiceProvider = Provider<TranslationService>((ref) {
  return TranslationService(
    client: ref.watch(chatCompletionClientProvider),
    cache: ref.watch(translationCacheProvider),
  );
});

final hashVerifierProvider = Provider<HashVerifier>((ref) => const HashVerifier());

final downloadBackendProvider = Provider<DownloadBackend>((ref) {
  final backend = BackgroundDownloadBackend();
  ref.onDispose(backend.dispose);
  return backend;
});

/// 当前液态玻璃档位（从设置派生）。
final liquidGlassModeProvider = Provider<LiquidGlassMode>((ref) {
  return ref.watch(settingsControllerProvider.select((settings) => settings.liquidGlassMode));
});
