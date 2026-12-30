import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/liquid_glass/liquid_glass_spec.dart';
import '../providers/core_providers.dart';

/// 液态玻璃容器（对齐 FlClash 的三档液态玻璃）。
///
/// - none：普通实色悬浮栏；
/// - standard：整层雾面玻璃，blur ≈ 15.6dp，无色散；
/// - ultra：72% 雾面 + 28% 清晰底图混合，边缘带色散与更强高光。
class LiquidGlassPane extends ConsumerWidget {
  const LiquidGlassPane({
    super.key,
    required this.child,
    this.mode,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.blurSigmaOverride,
    this.padding,
  });

  final Widget child;

  /// 不传则跟随设置里的液态玻璃档位。
  final LiquidGlassMode? mode;
  final BorderRadius borderRadius;
  final double? blurSigmaOverride;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LiquidGlassMode effectiveMode = mode ?? ref.watch(liquidGlassModeProvider);
    final spec = LiquidGlassSpec.of(effectiveMode);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF14161B) : const Color(0xFFF6F7FB);
    final content = padding == null ? child : Padding(padding: padding!, child: child);

    if (!spec.hasBlur) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: 0.98),
          borderRadius: borderRadius,
          border: Border.all(
            color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: content,
      );
    }

    final sigma = blurSigmaOverride ?? spec.blurSigma;
    final saturationFilter = ColorFilter.matrix(_saturationMatrix(spec.saturation));
    final filter = ui.ImageFilter.compose(
      outer: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      inner: saturationFilter,
    );

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: filter,
        child: Stack(
          children: [
            // 雾面层
            Positioned.fill(
              child: ColoredBox(
                color: baseColor.withValues(alpha: spec.frostOpacity),
              ),
            ),
            if (spec.clarityMix > 0)
              // 清晰底图混合层（极致档）：低透明度高光渐变，保留底部通透感
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.10 + spec.clarityMix * 0.25),
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.06 + spec.clarityMix * 0.2),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
              ),
            // 顶部高光
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: spec.highlightOpacity * 0.6),
                      Colors.white.withValues(alpha: 0.02),
                    ],
                  ),
                ),
              ),
            ),
            // 描边 + 色散
            Positioned.fill(
              child: CustomPaint(
                painter: _GlassBorderPainter(
                  borderRadius: borderRadius,
                  isDark: isDark,
                  highlightOpacity: spec.highlightOpacity,
                  dispersion: spec.dispersion,
                ),
              ),
            ),
            content,
          ],
        ),
      ),
    );
  }

  static List<double> _saturationMatrix(double saturation) {
    const lumaR = 0.2126;
    const lumaG = 0.7152;
    const lumaB = 0.0722;
    final s = saturation;
    final inv = 1 - s;
    return [
      inv * lumaR + s, inv * lumaG, inv * lumaB, 0, 0,
      inv * lumaR, inv * lumaG + s, inv * lumaB, 0, 0,
      inv * lumaR, inv * lumaG, inv * lumaB + s, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }
}

class _GlassBorderPainter extends CustomPainter {
  const _GlassBorderPainter({
    required this.borderRadius,
    required this.isDark,
    required this.highlightOpacity,
    required this.dispersion,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final double highlightOpacity;
  final double dispersion;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.5);

    if (dispersion > 0) {
      final fringe = 1.4 * dispersion;
      final colors = [
        const Color(0xFF00E5FF).withValues(alpha: 0.22 * dispersion),
        const Color(0xFFFF00A8).withValues(alpha: 0.20 * dispersion),
        const Color(0xFFFFE566).withValues(alpha: 0.18 * dispersion),
      ];
      for (var i = 0; i < colors.length; i++) {
        final offset = Offset(fringe * (i - 1), fringe * (i - 1) * 0.4);
        final stroke = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = colors[i]
          ..blendMode = BlendMode.plus;
        canvas.drawRRect(rrect.shift(offset), stroke);
      }
    }

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: (isDark ? 0.35 : 0.75) * highlightOpacity),
          (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
          Colors.white.withValues(alpha: (isDark ? 0.2 : 0.5) * highlightOpacity),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(_GlassBorderPainter oldDelegate) =>
      oldDelegate.dispersion != dispersion ||
      oldDelegate.highlightOpacity != highlightOpacity ||
      oldDelegate.isDark != isDark ||
      oldDelegate.borderRadius != borderRadius;
}
