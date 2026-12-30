/// LLM 翻译供应商配置（OpenAI-compatible /chat/completions 端点）。
class TranslationProviderConfig {
  const TranslationProviderConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    this.enabled = true,
    this.extraHeaders = const {},
    this.responsePath = defaultResponsePath,
    this.builtIn = false,
  });

  static const String defaultResponsePath = 'choices.0.message.content';

  /// 内置的 DeepSeek 供应商（API Key 由用户自行填写，代码中不硬编码任何密钥）。
  static const TranslationProviderConfig deepSeek = TranslationProviderConfig(
    id: deepSeekId,
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com/chat/completions',
    apiKey: '',
    model: 'deepseek-chat',
    builtIn: true,
  );

  static const String deepSeekId = 'deepseek';

  final String id;
  final String name;
  final String baseUrl;
  final String apiKey;
  final String model;
  final bool enabled;
  final Map<String, String> extraHeaders;
  final String responsePath;
  final bool builtIn;

  bool get isConfigured => apiKey.trim().isNotEmpty && baseUrl.trim().isNotEmpty && model.trim().isNotEmpty;

  /// 缓存键里区分供应商与模型的标识。
  String get cacheScope => '$id|${model.trim()}|${baseUrl.trim()}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'baseUrl': baseUrl,
        'apiKey': apiKey,
        'model': model,
        'enabled': enabled,
        'extraHeaders': extraHeaders,
        'responsePath': responsePath,
        'builtIn': builtIn,
      };

  factory TranslationProviderConfig.fromJson(Map<String, dynamic> json) {
    final headers = <String, String>{};
    final rawHeaders = json['extraHeaders'];
    if (rawHeaders is Map) {
      rawHeaders.forEach((key, value) => headers['$key'] = '$value');
    }
    return TranslationProviderConfig(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      baseUrl: (json['baseUrl'] as String?) ?? '',
      apiKey: (json['apiKey'] as String?) ?? '',
      model: (json['model'] as String?) ?? '',
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      extraHeaders: headers,
      responsePath: (json['responsePath'] as String?)?.trim().isNotEmpty == true
          ? (json['responsePath'] as String)
          : defaultResponsePath,
      builtIn: json['builtIn'] is bool ? json['builtIn'] as bool : false,
    );
  }

  TranslationProviderConfig copyWith({
    String? name,
    String? baseUrl,
    String? apiKey,
    String? model,
    bool? enabled,
    Map<String, String>? extraHeaders,
    String? responsePath,
    bool? builtIn,
  }) =>
      TranslationProviderConfig(
        id: id,
        name: name ?? this.name,
        baseUrl: baseUrl ?? this.baseUrl,
        apiKey: apiKey ?? this.apiKey,
        model: model ?? this.model,
        enabled: enabled ?? this.enabled,
        extraHeaders: extraHeaders ?? this.extraHeaders,
        responsePath: responsePath ?? this.responsePath,
        builtIn: builtIn ?? this.builtIn,
      );
}
