import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/settings_controller.dart';

/// GitHub 访问令牌设置页（可选，用于提高 API 速率限制）。
class TokenPage extends ConsumerStatefulWidget {
  const TokenPage({super.key});

  @override
  ConsumerState<TokenPage> createState() => _TokenPageState();
}

class _TokenPageState extends ConsumerState<TokenPage> {
  late final TextEditingController _controller;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final token = ref.read(settingsControllerProvider).githubToken;
    _controller = TextEditingController(text: token);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(settingsControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('GitHub 访问令牌')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          TextField(
            controller: _controller,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Personal Access Token（可选）',
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '匿名访问 GitHub API 每小时只有 60 次请求，填写令牌后提高到每小时 5000 次。'
            '令牌只保存在本机 SharedPreferences，不会上传到任何服务器。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () async {
              await controller.setGithubToken(_controller.text);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已保存访问令牌')));
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              _controller.clear();
              await controller.setGithubToken('');
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已清除访问令牌')));
            },
            child: const Text('清除令牌'),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => launchUrl(
              Uri.parse('https://github.com/settings/tokens'),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('前往 GitHub 创建令牌'),
          ),
        ],
      ),
    );
  }
}
