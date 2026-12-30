import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/routes.dart';
import '../../core/providers/settings_controller.dart';
import '../../shared/widgets/common_views.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final activeProvider = settings.activeProvider;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          SectionCard(
            title: '外观',
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('主题模式'),
                  subtitle: Text(_themeLabel(settings.themeMode)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickThemeMode(context, controller, settings.themeMode),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.blur_on_rounded),
                  title: const Text('液态玻璃'),
                  subtitle: Text('${settings.liquidGlassMode.label} · ${settings.liquidGlassMode.description}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.settingsGlass),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: '下载与加速',
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.bolt_rounded),
                  title: const Text('使用 gh-proxy 加速'),
                  subtitle: const Text('下载与图片资源统一走 https://gh-proxy.com/'),
                  value: settings.useGhProxy,
                  onChanged: controller.setUseGhProxy,
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.picture_in_picture_alt_rounded),
                  title: const Text('下载灵动岛'),
                  subtitle: const Text('下载时在 APP 顶部显示胶囊进度提示'),
                  value: settings.dynamicIslandEnabled,
                  onChanged: controller.setDynamicIslandEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: '翻译（LLM）',
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.translate_rounded),
                  title: const Text('自动翻译项目描述与 README'),
                  subtitle: Text(
                    settings.hasUsableTranslationProvider
                        ? '当前供应商：${activeProvider?.name} · ${activeProvider?.model}'
                        : '尚未配置可用的翻译供应商',
                  ),
                  value: settings.autoTranslate,
                  onChanged: controller.setAutoTranslate,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: const Text('翻译供应商'),
                  subtitle: Text('${settings.translationProviders.length} 个供应商，DeepSeek 为默认'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.settingsProviders),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'GitHub',
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: const Text('访问令牌'),
                  subtitle: Text(
                    settings.githubToken.isEmpty ? '未填写（匿名访问有速率限制）' : '已填写（已隐藏）',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.settingsToken),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: '关于',
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Ming-Store'),
                  subtitle: Text('面向中国大陆用户的 GitHub 项目浏览器 · 0.1.0'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('开源协议'),
                  subtitle: const Text('GPL-3.0'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse('https://www.gnu.org/licenses/gpl-3.0.txt'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.link_rounded),
                  title: const Text('项目仓库'),
                  subtitle: const Text('github.com/Ming-QWQ520/Ming-Store-Eazo'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse('https://github.com/Ming-QWQ520/Ming-Store-Eazo'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return '跟随系统';
      case ThemeMode.light:
        return '浅色';
      case ThemeMode.dark:
        return '深色';
    }
  }

  Future<void> _pickThemeMode(
    BuildContext context,
    SettingsController controller,
    ThemeMode current,
  ) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in ThemeMode.values)
              ListTile(
                title: Text(_themeLabel(mode)),
                trailing: mode == current ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.of(sheetContext).pop(mode),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      await controller.setThemeMode(selected);
    }
  }
}
