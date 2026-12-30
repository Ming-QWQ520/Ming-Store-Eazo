import 'dart:convert';

import 'package:dio/dio.dart';

import '../domain/entities/translation_provider_config.dart';
import '../utils/json_utils.dart';

/// 翻译请求失败（网络 / 鉴权 / 返回格式）。
class TranslationException implements Exception {
  TranslationException(this.message);

  final String message;

  @override
  String toString() => 'TranslationException: $message';
}

/// 翻译结果破坏 Markdown 结构时的异常，调用方应回退显示原文。
class MarkdownTranslationException extends TranslationException {
  MarkdownTranslationException(this.errors) : super('翻译结果破坏了 Markdown 结构：${errors.join('；')}');

  final List<String> errors;
}

/// 抽象的 Chat Completion 客户端，方便测试时替换。
abstract class ChatCompletionClient {
  Future<String> complete({
    required TranslationProviderConfig config,
    required List<Map<String, String>> messages,
  });
}

/// OpenAI-compatible `/chat/completions` 实现。
class OpenAiCompatibleClient implements ChatCompletionClient {
  OpenAiCompatibleClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<String> complete({
    required TranslationProviderConfig config,
    required List<Map<String, String>> messages,
  }) async {
    if (config.apiKey.trim().isEmpty) {
      throw TranslationException('尚未填写 ${config.name} 的 API Key');
    }
    try {
      final response = await _dio.post<dynamic>(
        config.baseUrl,
        data: {
          'model': config.model,
          'messages': messages,
          'temperature': 0,
          'stream': false,
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${config.apiKey.trim()}',
            ...config.extraHeaders,
          },
        ),
      );
      final body = response.data is String
          ? asMap(jsonDecode(response.data as String))
          : asMap(response.data);
      final content = readJsonPath(body, config.responsePath);
      if (content is String && content.trim().isNotEmpty) return content;
      throw TranslationException('翻译服务返回了无法解析的内容');
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      throw TranslationException(
        status == null ? '翻译请求失败：${error.message ?? '网络错误'}' : '翻译请求失败（HTTP $status）',
      );
    } on FormatException {
      throw TranslationException('翻译服务返回的不是合法 JSON');
    }
  }
}
