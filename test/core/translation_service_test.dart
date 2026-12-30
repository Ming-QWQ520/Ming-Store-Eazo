import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/entities/translation_provider_config.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/core/translation/chat_completion_client.dart';
import 'package:ming_store/core/translation/markdown_protection.dart';
import 'package:ming_store/core/translation/translation_service.dart';

import '../helpers/fakes.dart';

void main() {
  const config = TranslationProviderConfig(
    id: 'deepseek',
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com/chat/completions',
    apiKey: 'sk-test',
    model: 'deepseek-chat',
  );

  group('TranslationService.cacheKey', () {
    test('相同输入得到相同键，目标语言或模型不同则键不同', () {
      final key1 = TranslationService.cacheKey(text: 'Hello', targetLanguage: 'zh-CN', config: config);
      final key2 = TranslationService.cacheKey(text: 'Hello ', targetLanguage: 'zh-CN', config: config);
      final key3 = TranslationService.cacheKey(text: 'Hello', targetLanguage: 'en', config: config);
      final key4 = TranslationService.cacheKey(
        text: 'Hello',
        targetLanguage: 'zh-CN',
        config: config.copyWith(model: 'deepseek-reasoner'),
      );
      expect(key1, key2);
      expect(key1, isNot(key3));
      expect(key1, isNot(key4));
      expect(key1.split('|').length, 3);
      expect(key1.split('|').first.length, 64);
    });
  });

  group('TranslationService.translateText', () {
    test('首次请求调用客户端，第二次命中缓存', () async {
      final client = FakeChatCompletionClient();
      final cache = InMemoryTranslationCache();
      final service = TranslationService(client: client, cache: cache);

      final first = await service.translateText(text: 'Hello world', config: config);
      final second = await service.translateText(text: 'Hello world', config: config);

      expect(first, '【译】Hello world');
      expect(second, first);
      expect(client.calls, 1);
    });

    test('空白文本直接返回不请求', () async {
      final client = FakeChatCompletionClient();
      final service = TranslationService(client: client, cache: InMemoryTranslationCache());
      expect(await service.translateText(text: '   ', config: config), '   ');
      expect(client.calls, 0);
    });
  });

  group('TranslationService.translateMarkdown', () {
    test('翻译后超链接、图片、代码块保持原样', () async {
      const markdown = '''
# Title

See [the docs](https://example.com/docs) and ![logo](https://example.com/logo.png).

```dart
final a = 1;
```
''';
      final client = FakeChatCompletionClient(
        responder: (content) => content.replaceAll('Title', '标题').replaceAll('See', '见').replaceAll('and', '以及'),
      );
      final service = TranslationService(client: client, cache: InMemoryTranslationCache());
      final translated = await service.translateMarkdown(markdown: markdown, config: config);

      expect(translated, contains('# 标题'));
      expect(translated, contains('[the docs](https://example.com/docs)'));
      expect(translated, contains('![logo](https://example.com/logo.png)'));
      expect(translated, contains('final a = 1;'));
      expect(translated, contains('```dart'));
    });

    test('占位符被模型吞掉时抛出 MarkdownTranslationException', () async {
      final client = FakeChatCompletionClient(
        responder: (content) => content.replaceAll(RegExp(r'⟦\d+⟧'), ''),
      );
      final service = TranslationService(client: client, cache: InMemoryTranslationCache());
      await expectLater(
        service.translateMarkdown(
          markdown: 'See [docs](https://example.com/docs).',
          config: config,
        ),
        throwsA(isA<MarkdownTranslationException>()),
      );
    });

    test('长 README 分块翻译并缓存每块结果', () async {
      final long = List.generate(80, (i) => 'Paragraph $i with some english text.').join('\n\n');
      final client = FakeChatCompletionClient();
      final cache = InMemoryTranslationCache();
      final service = TranslationService(
        client: client,
        cache: cache,
        chunker: const MarkdownChunker(maxChars: 200),
      );

      final translated = await service.translateMarkdown(markdown: long, config: config);
      final callsAfterFirst = client.calls;
      expect(callsAfterFirst, greaterThan(1));
      expect(translated, contains('【译】'));

      final second = await service.translateMarkdown(markdown: long, config: config);
      expect(client.calls, callsAfterFirst, reason: '第二次应完全命中缓存');
      expect(second, translated);
    });
  });
}
