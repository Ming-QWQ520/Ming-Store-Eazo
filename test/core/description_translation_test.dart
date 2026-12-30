import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/entities/translation_provider_config.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/features/feed/description_translation.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  group('needsChineseTranslation', () {
    test('英文描述需要翻译', () {
      expect(needsChineseTranslation('A beautiful Flutter UI toolkit'), isTrue);
    });

    test('已是中文的描述不翻译', () {
      expect(needsChineseTranslation('一个漂亮的 Flutter UI 工具包'), isFalse);
    });

    test('过短或纯符号文本不翻译', () {
      expect(needsChineseTranslation('ok'), isFalse);
      expect(needsChineseTranslation('123456'), isFalse);
      expect(needsChineseTranslation('   '), isFalse);
    });
  });

  group('translatedDescription', () {
    Future<TranslationProviderConfig> _provider() async =>
        TranslationProviderConfig.deepSeek.copyWith(apiKey: 'sk-test');

    test('未开启自动翻译时返回 null', () async {
      final provider = await _provider();
      final overrides = await buildOverrides(
        prefsValues: {
          'ming_store.auto_translate': false,
          'ming_store.translation_providers': jsonEncode([provider.toJson()]),
          'ming_store.active_provider': provider.id,
        },
        cache: InMemoryTranslationCache(),
        chatClient: FakeChatCompletionClient(responder: (_) => '中文译文'),
      );
      final container = ProviderContainer(overrides: overrides);
      addTearDown(container.dispose);

      final result = await container.read(
        translatedDescriptionProvider('A beautiful Flutter UI toolkit').future,
      );
      expect(result, isNull);
    });

    test('开启自动翻译且配置供应商时返回译文', () async {
      final provider = await _provider();
      final overrides = await buildOverrides(
        prefsValues: {
          'ming_store.auto_translate': true,
          'ming_store.translation_providers': jsonEncode([provider.toJson()]),
          'ming_store.active_provider': provider.id,
        },
        cache: InMemoryTranslationCache(),
        chatClient: FakeChatCompletionClient(responder: (content) => '译文：$content'),
      );
      final container = ProviderContainer(overrides: overrides);
      addTearDown(container.dispose);

      final result = await container.read(
        translatedDescriptionProvider('A beautiful Flutter UI toolkit').future,
      );
      expect(result, contains('译文：'));
    });

    test('没有可用供应商时返回 null', () async {
      final overrides = await buildOverrides(
        prefsValues: {'ming_store.auto_translate': true},
        cache: InMemoryTranslationCache(),
        chatClient: FakeChatCompletionClient(responder: (_) => 'x'),
      );
      final container = ProviderContainer(overrides: overrides);
      addTearDown(container.dispose);

      final result = await container.read(
        translatedDescriptionProvider('A beautiful Flutter UI toolkit').future,
      );
      expect(result, isNull);
    });
  });
}
