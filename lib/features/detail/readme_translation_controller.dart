import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/translation_provider_config.dart';
import '../../core/providers/core_providers.dart';
import '../../core/providers/settings_controller.dart';
import '../../core/translation/translation_service.dart';
import 'repo_detail_controllers.dart';

part 'readme_translation_controller.g.dart';

/// README 译文（默认覆盖原文显示，可切换到原文）。
///
/// 返回 null 表示没有可用的翻译供应商或关闭了自动翻译。
@riverpod
Future<String?> readmeTranslation(Ref ref, String owner, String repo, String branch) async {
  final settings = ref.watch(settingsControllerProvider);
  if (!settings.autoTranslate || !settings.hasUsableTranslationProvider) return null;
  final TranslationProviderConfig? provider = settings.activeProvider;
  if (provider == null) return null;

  final readme = await ref.watch(readmeContentProvider(owner, repo, branch).future);
  if (readme.trim().isEmpty) return null;

  final TranslationService service = ref.watch(translationServiceProvider);
  return service.translateMarkdown(markdown: readme, config: provider);
}

/// README 是否显示原文（false = 显示译文，译文不可用时自动显示原文）。
@riverpod
class ReadmeShowOriginal extends _$ReadmeShowOriginal {
  @override
  bool build(String owner, String repo) => false;

  void setShowOriginal(bool value) {
    state = value;
  }

  void toggle() {
    state = !state;
  }
}
