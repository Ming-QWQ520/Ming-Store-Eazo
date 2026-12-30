import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/translation_provider_config.dart';
import '../../core/providers/core_providers.dart';
import '../../core/providers/settings_controller.dart';

part 'description_translation.g.dart';

/// 判断一段文本是否值得翻译成中文（含拉丁字母且基本没有 CJK 字符）。
bool needsChineseTranslation(String text) {
  final trimmed = text.trim();
  if (trimmed.length < 6) return false;
  final hasLatin = RegExp(r'[A-Za-z]{3,}').hasMatch(trimmed);
  final hasCjk = RegExp(r'[\u4e00-\u9fff]').hasMatch(trimmed);
  return hasLatin && !hasCjk;
}

/// 项目描述的中文翻译（带缓存，由 TranslationService 负责去重）。
@riverpod
Future<String?> translatedDescription(Ref ref, String text) async {
  final settings = ref.watch(settingsControllerProvider);
  if (!settings.autoTranslate || !settings.hasUsableTranslationProvider) return null;
  if (!needsChineseTranslation(text)) return null;
  final TranslationProviderConfig? provider = settings.activeProvider;
  if (provider == null) return null;
  try {
    return await ref.read(translationServiceProvider).translateText(
          text: text,
          config: provider,
        );
  } on Object {
    return null;
  }
}
