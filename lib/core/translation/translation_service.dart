import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../domain/entities/translation_provider_config.dart';
import '../domain/repositories/library_repository.dart';
import 'chat_completion_client.dart';
import 'markdown_protection.dart';

/// 统一的翻译服务：文本翻译、README（Markdown）翻译、结果缓存。
class TranslationService {
  TranslationService({
    required ChatCompletionClient client,
    required TranslationCache cache,
    MarkdownChunker chunker = const MarkdownChunker(),
  })  : _client = client,
        _cache = cache,
        _chunker = chunker;

  final ChatCompletionClient _client;
  final TranslationCache _cache;
  final MarkdownChunker _chunker;

  static const String defaultTargetLanguage = 'zh-CN';

  /// 缓存键： (原文 SHA-256, 目标语言, 供应商/模型)。
  static String cacheKey({
    required String text,
    required String targetLanguage,
    required TranslationProviderConfig config,
  }) {
    final normalized = text.trim().replaceAll(RegExp(r'\r\n?'), '\n');
    final digest = sha256.convert(utf8.encode(normalized)).toString();
    return '$digest|$targetLanguage|${config.cacheScope}';
  }

  Future<String> translateText({
    required String text,
    required TranslationProviderConfig config,
    String targetLanguage = defaultTargetLanguage,
    bool useCache = true,
  }) async {
    if (text.trim().isEmpty) return text;
    final key = cacheKey(text: text, targetLanguage: targetLanguage, config: config);
    if (useCache) {
      final cached = await _cache.read(key);
      if (cached != null) return cached;
    }
    final result = await _client.complete(
      config: config,
      messages: [
        {
          'role': 'system',
          'content': '你是专业的技术文档翻译器。把用户给出的内容翻译成简明准确的'
              '${_languageName(targetLanguage)}。只输出译文本身，不要解释，不要添加前后缀。'
              '若内容中出现 ⟦数字⟧ 形式的占位符，必须原样保留，不得翻译、改写或删除。',
        },
        {'role': 'user', 'content': text},
      ],
    );
    final translated = result.trim();
    if (useCache && translated.isNotEmpty) {
      await _cache.write(key, translated);
    }
    return translated;
  }

  /// 翻译 Markdown：保护结构 → 分块翻译 → 还原 → 校验。
  ///
  /// 校验不通过时抛出 [MarkdownTranslationException]，调用方回退显示原文。
  Future<String> translateMarkdown({
    required String markdown,
    required TranslationProviderConfig config,
    String targetLanguage = defaultTargetLanguage,
  }) async {
    if (markdown.trim().isEmpty) return markdown;

    final protection = MarkdownProtection.protect(markdown);
    final chunks = _chunker.split(protection.skeleton);
    final translatedChunks = <String>[];
    for (final chunk in chunks) {
      if (chunk.trim().isEmpty) {
        translatedChunks.add(chunk);
        continue;
      }
      final key = cacheKey(text: 'md:$chunk', targetLanguage: targetLanguage, config: config);
      final cached = await _cache.read(key);
      if (cached != null) {
        translatedChunks.add(cached);
        continue;
      }
      final translated = await _client.complete(
        config: config,
        messages: [
          {
            'role': 'system',
            'content': '你是专业的技术文档翻译器。把用户给出的 Markdown 片段翻译成'
                '${_languageName(targetLanguage)}。必须遵守：1) 保持 Markdown 语法与整体结构不变，'
                '不要新增或删除标题、列表、表格行；2) ⟦数字⟧ 形式的占位符代表链接、图片、代码或 HTML，'
                '必须原样保留且数量一致；3) 只输出译文，不要任何解释或代码块包裹。',
          },
          {'role': 'user', 'content': chunk},
        ],
      );
      final trimmed = translated.trim();
      if (trimmed.isNotEmpty) {
        await _cache.write(key, trimmed);
      }
      translatedChunks.add(trimmed);
    }

    final translatedSkeleton = _chunker.reassemble(translatedChunks);
    final errors = protection.validate(translatedSkeleton);
    if (errors.isNotEmpty) {
      throw MarkdownTranslationException(errors);
    }
    return protection.restore(translatedSkeleton);
  }

  static String _languageName(String code) {
    switch (code.toLowerCase()) {
      case 'zh':
      case 'zh-cn':
      case 'zh-hans':
        return '简体中文';
      case 'zh-tw':
      case 'zh-hant':
        return '繁体中文';
      case 'en':
        return '英文';
      case 'ja':
        return '日语';
      default:
        return code;
    }
  }
}
