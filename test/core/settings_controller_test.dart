import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/app/liquid_glass/liquid_glass_spec.dart';
import 'package:ming_store/core/domain/entities/translation_provider_config.dart';
import 'package:ming_store/core/providers/settings_controller.dart';
import 'package:ming_store/core/providers/shared_preferences_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  Future<ProviderContainer> buildContainer() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('默认设置：标准液态玻璃、开启 gh-proxy、开启灵动岛、DeepSeek 为默认供应商', () async {
    final container = await buildContainer();
    final settings = container.read(settingsControllerProvider);
    expect(settings.liquidGlassMode, LiquidGlassMode.standard);
    expect(settings.useGhProxy, isTrue);
    expect(settings.dynamicIslandEnabled, isTrue);
    expect(settings.autoTranslate, isTrue);
    expect(settings.activeProviderId, TranslationProviderConfig.deepSeekId);
    expect(settings.hasUsableTranslationProvider, isFalse);
  });

  test('切换液态玻璃档位会写入 SharedPreferences 并更新状态', () async {
    final container = await buildContainer();
    await container.read(settingsControllerProvider.notifier).setLiquidGlassMode(LiquidGlassMode.ultra);
    expect(container.read(settingsControllerProvider).liquidGlassMode, LiquidGlassMode.ultra);
    expect(prefs.getString('ming_store.liquid_glass_mode'), 'ultra');
  });

  test('gh-proxy / 灵动岛 / 自动翻译开关可持久化', () async {
    final container = await buildContainer();
    final controller = container.read(settingsControllerProvider.notifier);
    await controller.setUseGhProxy(false);
    await controller.setDynamicIslandEnabled(false);
    await controller.setAutoTranslate(false);
    await controller.setThemeMode(ThemeMode.dark);

    expect(container.read(settingsControllerProvider).useGhProxy, isFalse);
    expect(container.read(settingsControllerProvider).dynamicIslandEnabled, isFalse);
    expect(container.read(settingsControllerProvider).autoTranslate, isFalse);
    expect(container.read(settingsControllerProvider).themeMode, ThemeMode.dark);
    expect(prefs.getBool('ming_store.use_gh_proxy'), isFalse);
    expect(prefs.getString('ming_store.theme_mode'), 'dark');
  });

  test('供应商配置可新增、切换、删除（内置 DeepSeek 不可删除）', () async {
    final container = await buildContainer();
    final controller = container.read(settingsControllerProvider.notifier);

    const custom = TranslationProviderConfig(
      id: 'custom_1',
      name: '我的网关',
      baseUrl: 'https://llm.example.com/v1/chat/completions',
      apiKey: 'sk-demo',
      model: 'gpt-4o-mini',
    );
    await controller.upsertProvider(custom);
    await controller.setActiveProvider('custom_1');

    final settings = container.read(settingsControllerProvider);
    expect(settings.translationProviders.length, 2);
    expect(settings.activeProvider?.id, 'custom_1');
    expect(settings.hasUsableTranslationProvider, isTrue);

    await controller.removeProvider(TranslationProviderConfig.deepSeekId);
    expect(container.read(settingsControllerProvider).translationProviders.length, 2);

    await controller.removeProvider('custom_1');
    final after = container.read(settingsControllerProvider);
    expect(after.translationProviders.length, 1);
    expect(after.activeProviderId, TranslationProviderConfig.deepSeekId);
  });

  test('DeepSeek 的 API Key 可以从设置写入并触发可用状态', () async {
    final container = await buildContainer();
    final controller = container.read(settingsControllerProvider.notifier);
    final deepSeek = container.read(settingsControllerProvider).translationProviders.first;
    await controller.upsertProvider(deepSeek.copyWith(apiKey: 'sk-default'));
    final settings = container.read(settingsControllerProvider);
    expect(settings.hasUsableTranslationProvider, isTrue);
    expect(settings.activeProvider?.baseUrl, 'https://api.deepseek.com/chat/completions');
  });
}
