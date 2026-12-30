import 'package:flutter/material.dart';

/// 液态玻璃三档模式（对齐 FlClash 的 LiquidGlassMode）。
enum LiquidGlassMode {
  none('关闭', '关闭玻璃效果，导航栏退化为普通实色悬浮栏'),
  standard('标准', '整层雾面玻璃，blur ≈ 15.6dp，无色散'),
  ultra('极致', '72% 雾面 + 28% 清晰底图混合，边缘色散与折射增强');

  const LiquidGlassMode(this.label, this.description);

  final String label;
  final String description;

  static LiquidGlassMode fromName(String? name) {
    for (final mode in LiquidGlassMode.values) {
      if (mode.name == name) return mode;
    }
    return LiquidGlassMode.standard;
  }

  /// 是否启用玻璃（standard / ultra 为开启）。
  bool get isGlassEnabled => this != LiquidGlassMode.none;
}

/// 每档玻璃的视觉参数。
class LiquidGlassSpec {
  const LiquidGlassSpec({
    required this.blurSigma,
    required this.frostOpacity,
    required this.clarityMix,
    required this.saturation,
    required this.dispersion,
    required this.highlightOpacity,
    required this.tint,
  });

  /// 雾面模糊半径（dp）。
  final double blurSigma;

  /// 雾面层不透明度。
  final double frostOpacity;

  /// 清晰底图混合比例（极致档 0.28）。
  final double clarityMix;

  /// 饱和度增强系数。
  final double saturation;

  /// 边缘色散强度（0 表示无色散）。
  final double dispersion;

  /// 高光描边不透明度。
  final double highlightOpacity;

  /// 玻璃染色（浅色 / 深色主题各一份由 widget 处理，这里给基础色）。
  final Color tint;

  bool get hasBlur => blurSigma > 0;

  bool get hasDispersion => dispersion > 0;

  static LiquidGlassSpec of(LiquidGlassMode mode) {
    switch (mode) {
      case LiquidGlassMode.none:
        return const LiquidGlassSpec(
          blurSigma: 0,
          frostOpacity: 1,
          clarityMix: 0,
          saturation: 1,
          dispersion: 0,
          highlightOpacity: 0,
          tint: Color(0xFFF2F2F5),
        );
      case LiquidGlassMode.standard:
        return const LiquidGlassSpec(
          blurSigma: 15.6,
          frostOpacity: 0.72,
          clarityMix: 0,
          saturation: 1.2,
          dispersion: 0,
          highlightOpacity: 0.35,
          tint: Color(0x33FFFFFF),
        );
      case LiquidGlassMode.ultra:
        return const LiquidGlassSpec(
          blurSigma: 24,
          frostOpacity: 0.72,
          clarityMix: 0.28,
          saturation: 1.35,
          dispersion: 1,
          highlightOpacity: 0.55,
          tint: Color(0x40FFFFFF),
        );
    }
  }
}
