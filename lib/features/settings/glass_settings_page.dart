import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/liquid_glass/liquid_glass_spec.dart';
import '../../core/liquid_glass/liquid_glass_pane.dart';
import '../../core/providers/settings_controller.dart';

/// 液态玻璃档位设置页（三档：关闭 / 标准 / 极致）。
class GlassSettingsPage extends ConsumerWidget {
  const GlassSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('液态玻璃')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Text(
            '液态玻璃效果对齐 FlClash：导航栏与卡片使用玻璃材质，档位切换后立即生效。',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (final mode in LiquidGlassMode.values) ...[
            _GlassOptionCard(
              mode: mode,
              selected: settings.liquidGlassMode == mode,
              onTap: () => controller.setLiquidGlassMode(mode),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _GlassOptionCard extends StatelessWidget {
  const _GlassOptionCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final LiquidGlassMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? scheme.primary : Colors.transparent,
          width: 1.6,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 预览：一块带渐变背景的玻璃面板
              Container(
                height: 76,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C8CFF), Color(0xFFB388FF), Color(0xFFFFB86C)],
                  ),
                ),
                alignment: Alignment.center,
                child: LiquidGlassPane(
                  mode: mode,
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.blur_on_rounded, size: 16),
                      const SizedBox(width: 6),
                      Text(mode.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      mode.label,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, color: scheme.primary, size: 20)
                  else
                    Icon(Icons.radio_button_unchecked_rounded, color: scheme.outline, size: 20),
                ],
              ),
              const SizedBox(height: 4),
              Text(mode.description, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
