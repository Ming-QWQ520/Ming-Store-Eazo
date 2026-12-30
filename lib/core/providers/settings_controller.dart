import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/liquid_glass/liquid_glass_spec.dart';
import '../domain/entities/translation_provider_config.dart';
import 'shared_preferences_provider.dart';

part 'settings_controller.g.dart';

/// 应用设置（同步状态，持久化在 SharedPreferences 中）。
class AppSettings {
  const AppSettings({
    this.liquidGlassMode = LiquidGlassMode.standard,
    this.dynamicIslandEnabled = true,
    this.useGhProxy = true,
    this.autoTranslate = true,
    this.themeMode = ThemeMode.system,
    this.githubToken = '',
    this.translationProviders = const [TranslationProviderConfig.deepSeek],
    this.activeProviderId = TranslationProviderConfig.deepSeekId,
  });

  final LiquidGlassMode liquidGlassMode;
  final bool dynamicIslandEnabled;
  final bool useGhProxy;
  final bool autoTranslate;
  final ThemeMode themeMode;
  final String githubToken;
  final List<TranslationProviderConfig> translationProviders;
  final String activeProviderId;

  TranslationProviderConfig? get activeProvider {
    for (final provider in translationProviders) {
      if (provider.id == activeProviderId) return provider;
    }
    return translationProviders.isEmpty ? null : translationProviders.first;
  }

  bool get hasUsableTranslationProvider {
    final provider = activeProvider;
    return provider != null && provider.enabled && provider.isConfigured;
  }

  AppSettings copyWith({
    LiquidGlassMode? liquidGlassMode,
    bool? dynamicIslandEnabled,
    bool? useGhProxy,
    bool? autoTranslate,
    ThemeMode? themeMode,
    String? githubToken,
    List<TranslationProviderConfig>? translationProviders,
    String? activeProviderId,
  }) =>
      AppSettings(
        liquidGlassMode: liquidGlassMode ?? this.liquidGlassMode,
        dynamicIslandEnabled: dynamicIslandEnabled ?? this.dynamicIslandEnabled,
        useGhProxy: useGhProxy ?? this.useGhProxy,
        autoTranslate: autoTranslate ?? this.autoTranslate,
        themeMode: themeMode ?? this.themeMode,
        githubToken: githubToken ?? this.githubToken,
        translationProviders: translationProviders ?? this.translationProviders,
        activeProviderId: activeProviderId ?? this.activeProviderId,
      );
}

@Riverpod(keepAlive: true)
class SettingsController extends _$SettingsController {
  static const String _kLiquidGlass = 'ming_store.liquid_glass_mode';
  static const String _kDynamicIsland = 'ming_store.dynamic_island';
  static const String _kUseGhProxy = 'ming_store.use_gh_proxy';
  static const String _kAutoTranslate = 'ming_store.auto_translate';
  static const String _kThemeMode = 'ming_store.theme_mode';
  static const String _kGithubToken = 'ming_store.github_token';
  static const String _kProviders = 'ming_store.translation_providers';
  static const String _kActiveProvider = 'ming_store.active_provider';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return _read(prefs);
  }

  AppSettings _read(SharedPreferences prefs) {
    final providersRaw = prefs.getString(_kProviders);
    var providers = const [TranslationProviderConfig.deepSeek];
    if (providersRaw != null && providersRaw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(providersRaw);
        if (decoded is List) {
          final parsed = decoded
              .whereType<Map>()
              .map((item) => TranslationProviderConfig.fromJson(item.cast<String, dynamic>()))
              .toList();
          if (parsed.isNotEmpty) providers = parsed;
        }
      } on FormatException {
        providers = const [TranslationProviderConfig.deepSeek];
      }
    }
    if (!providers.any((item) => item.id == TranslationProviderConfig.deepSeekId)) {
      providers = [TranslationProviderConfig.deepSeek, ...providers];
    }
    final themeName = prefs.getString(_kThemeMode);
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(
      liquidGlassMode: LiquidGlassMode.fromName(prefs.getString(_kLiquidGlass)),
      dynamicIslandEnabled: prefs.getBool(_kDynamicIsland) ?? true,
      useGhProxy: prefs.getBool(_kUseGhProxy) ?? true,
      autoTranslate: prefs.getBool(_kAutoTranslate) ?? true,
      themeMode: themeMode,
      githubToken: prefs.getString(_kGithubToken) ?? '',
      translationProviders: providers,
      activeProviderId: prefs.getString(_kActiveProvider) ?? TranslationProviderConfig.deepSeekId,
    );
  }

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  Future<void> setLiquidGlassMode(LiquidGlassMode mode) async {
    state = state.copyWith(liquidGlassMode: mode);
    await _prefs.setString(_kLiquidGlass, mode.name);
  }

  Future<void> setDynamicIslandEnabled(bool enabled) async {
    state = state.copyWith(dynamicIslandEnabled: enabled);
    await _prefs.setBool(_kDynamicIsland, enabled);
  }

  Future<void> setUseGhProxy(bool enabled) async {
    state = state.copyWith(useGhProxy: enabled);
    await _prefs.setBool(_kUseGhProxy, enabled);
  }

  Future<void> setAutoTranslate(bool enabled) async {
    state = state.copyWith(autoTranslate: enabled);
    await _prefs.setBool(_kAutoTranslate, enabled);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_kThemeMode, mode.name);
  }

  Future<void> setGithubToken(String token) async {
    state = state.copyWith(githubToken: token.trim());
    await _prefs.setString(_kGithubToken, token.trim());
  }

  Future<void> setActiveProvider(String id) async {
    state = state.copyWith(activeProviderId: id);
    await _prefs.setString(_kActiveProvider, id);
  }

  Future<void> upsertProvider(TranslationProviderConfig config) async {
    final providers = [...state.translationProviders];
    final index = providers.indexWhere((item) => item.id == config.id);
    if (index >= 0) {
      providers[index] = config;
    } else {
      providers.add(config);
    }
    state = state.copyWith(translationProviders: providers);
    await _prefs.setString(
      _kProviders,
      jsonEncode(providers.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> removeProvider(String id) async {
    if (id == TranslationProviderConfig.deepSeekId) return;
    final providers =
        state.translationProviders.where((item) => item.id != id).toList(growable: false);
    final activeId = state.activeProviderId == id ? TranslationProviderConfig.deepSeekId : state.activeProviderId;
    state = state.copyWith(translationProviders: providers, activeProviderId: activeId);
    await _prefs.setString(
      _kProviders,
      jsonEncode(providers.map((item) => item.toJson()).toList()),
    );
    await _prefs.setString(_kActiveProvider, activeId);
  }
}
