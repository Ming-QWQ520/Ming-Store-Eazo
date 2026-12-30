import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/liquid_glass/liquid_glass_spec.dart';
import '../../core/liquid_glass/liquid_glass_pane.dart';
import '../../core/providers/core_providers.dart';

class DockItem {
  const DockItem({required this.icon, required this.selectedIcon, required this.label});

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// FlClash 风格的悬浮液态玻璃底部导航栏（floating dock）。
class NavigationDock extends ConsumerWidget {
  const NavigationDock({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  static const List<DockItem> items = [
    DockItem(icon: Icons.explore_outlined, selectedIcon: Icons.explore, label: '首页'),
    DockItem(icon: Icons.search_outlined, selectedIcon: Icons.search, label: '搜索'),
    DockItem(icon: Icons.download_outlined, selectedIcon: Icons.download, label: '下载'),
    DockItem(icon: Icons.inventory_2_outlined, selectedIcon: Icons.inventory_2, label: 'Library'),
    DockItem(icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: '设置'),
  ];

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(liquidGlassModeProvider);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: LiquidGlassPane(
          mode: mode,
          borderRadius: BorderRadius.circular(32),
          child: SizedBox(
            height: 64,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                final lensWidth = itemWidth - 20;
                return Stack(
                  children: [
                    // 选中态「镜片」：三档玻璃共用，none 档退化为实色
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      left: itemWidth * currentIndex + 10,
                      top: 8,
                      width: lensWidth,
                      height: 48,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: mode == LiquidGlassMode.none
                              ? scheme.primary.withValues(alpha: 0.14)
                              : scheme.primary.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.28),
                            width: 0.8,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var index = 0; index < items.length; index++)
                          Expanded(
                            child: _DockButton(
                              item: items[index],
                              selected: index == currentIndex,
                              onTap: () => onSelected(index),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({required this.item, required this.selected, required this.onTap});

  final DockItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? item.selectedIcon : item.icon, size: 22, color: color),
          const SizedBox(height: 2),
          Text(
            item.label,
            style: TextStyle(fontSize: 10, color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
          ),
        ],
      ),
    );
  }
}
