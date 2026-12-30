import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 在 main() 中通过 `ProviderScope(overrides: [...])` 注入已加载的实例。
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('sharedPreferencesProvider 必须在 ProviderScope 中被覆盖');
});
