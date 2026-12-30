import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../core/domain/entities/translation_provider_config.dart';
import '../../core/providers/settings_controller.dart';

class ProvidersPage extends ConsumerWidget {
  const ProvidersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('翻译供应商')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.settingsProviderEdit('new')),
        icon: const Icon(Icons.add_rounded),
        label: const Text('添加供应商'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Text(
            'DeepSeek 为内置默认供应商，需要填写 API Key 才能使用；也可以添加任意 OpenAI-compatible '
            '/chat/completions 端点。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final provider in settings.translationProviders) ...[
            Card(
              child: ListTile(
                title: Row(
                  children: [
                    Flexible(child: Text(provider.name, overflow: TextOverflow.ellipsis)),
                    if (provider.id == settings.activeProviderId) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('使用中', style: TextStyle(fontSize: 10)),
                      ),
                    ],
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(provider.model.isEmpty ? '未设置模型' : provider.model),
                    Text(
                      provider.isConfigured ? provider.baseUrl : '未配置 API Key',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: '设为当前供应商',
                  icon: Icon(
                    provider.id == settings.activeProviderId
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                  ),
                  onPressed: () => controller.setActiveProvider(provider.id),
                ),
                onTap: () => context.push(Routes.settingsProviderEdit(provider.id)),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// 供应商编辑页（新增或修改）。
class ProviderEditPage extends ConsumerStatefulWidget {
  const ProviderEditPage({super.key, required this.providerId});

  /// 'new' 表示新增。
  final String providerId;

  @override
  ConsumerState<ProviderEditPage> createState() => _ProviderEditPageState();
}

class _ProviderEditPageState extends ConsumerState<ProviderEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _baseUrlController;
  late final TextEditingController _apiKeyController;
  late final TextEditingController _modelController;
  late final TextEditingController _responsePathController;
  bool _initialized = false;
  bool _builtIn = false;

  bool get _isNew => widget.providerId == 'new';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _baseUrlController = TextEditingController(text: 'https://api.deepseek.com/chat/completions');
    _apiKeyController = TextEditingController();
    _modelController = TextEditingController(text: 'deepseek-chat');
    _responsePathController = TextEditingController(text: TranslationProviderConfig.defaultResponsePath);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _modelController.dispose();
    _responsePathController.dispose();
    super.dispose();
  }

  void _loadExisting(List<TranslationProviderConfig> providers) {
    if (_initialized) return;
    _initialized = true;
    if (_isNew) return;
    for (final provider in providers) {
      if (provider.id != widget.providerId) continue;
      _nameController.text = provider.name;
      _baseUrlController.text = provider.baseUrl;
      _apiKeyController.text = provider.apiKey;
      _modelController.text = provider.model;
      _responsePathController.text = provider.responsePath;
      _builtIn = provider.builtIn;
      break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    _loadExisting(settings.translationProviders);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? '添加供应商' : '编辑供应商'),
        actions: [
          if (!_isNew && !_builtIn)
            IconButton(
              tooltip: '删除',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                await controller.removeProvider(widget.providerId);
                if (context.mounted) context.pop();
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: '供应商名称'),
              validator: (value) => (value ?? '').trim().isEmpty ? '请填写名称' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Base URL（OpenAI-compatible /chat/completions）',
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return '请填写 Base URL';
                if (!text.startsWith('http')) return 'Base URL 需要以 http(s) 开头';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _apiKeyController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'API Key'),
              validator: (value) => (value ?? '').trim().isEmpty ? '请填写 API Key' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _modelController,
              decoration: const InputDecoration(labelText: '模型名称'),
              validator: (value) => (value ?? '').trim().isEmpty ? '请填写模型名称' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _responsePathController,
              decoration: const InputDecoration(
                labelText: '响应字段路径（可选）',
                helperText: '默认 choices.0.message.content',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final id = _isNew
                    ? 'custom_${DateTime.now().millisecondsSinceEpoch}'
                    : widget.providerId;
                final config = TranslationProviderConfig(
                  id: id,
                  name: _nameController.text.trim(),
                  baseUrl: _baseUrlController.text.trim(),
                  apiKey: _apiKeyController.text.trim(),
                  model: _modelController.text.trim(),
                  responsePath: _responsePathController.text.trim().isEmpty
                      ? TranslationProviderConfig.defaultResponsePath
                      : _responsePathController.text.trim(),
                  builtIn: _builtIn,
                );
                await controller.upsertProvider(config);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已保存供应商配置')),
                );
                context.pop();
              },
              child: const Text('保存'),
            ),
            const SizedBox(height: 12),
            Text(
              'API Key 仅保存在本机，不会写入仓库或上传到其它地方。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
