import 'package:dio/dio.dart';

/// GitHub API 调用异常。
class GitHubApiException implements Exception {
  GitHubApiException({
    required this.message,
    this.statusCode,
    this.rateLimitReset,
    this.isRateLimited = false,
    this.isUnauthorized = false,
  });

  final String message;
  final int? statusCode;
  final DateTime? rateLimitReset;
  final bool isRateLimited;
  final bool isUnauthorized;

  String get userMessage {
    if (isRateLimited) {
      final reset = rateLimitReset;
      final hint = reset == null ? '' : '（重置时间 ${_formatReset(reset)}）';
      return 'GitHub API 速率限制已达上限，请稍后再试或填写访问令牌$hint';
    }
    if (isUnauthorized) {
      return '访问令牌无效或权限不足，请在设置中检查 GitHub 令牌';
    }
    if (statusCode == 404) {
      return '未找到该仓库或资源（404）';
    }
    return message;
  }

  static String _formatReset(DateTime reset) {
    final local = reset.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  String toString() => 'GitHubApiException($statusCode): $message';
}

/// 极简 GitHub REST 客户端：统一注入令牌、User-Agent 与错误映射。
class GitHubClient {
  GitHubClient({
    required Dio dio,
    required String? Function() tokenProvider,
  })  : _dio = dio,
        _tokenProvider = tokenProvider;

  final Dio _dio;
  final String? Function() _tokenProvider;

  static const String baseUrl = 'https://api.github.com';
  static const String apiVersion = '2022-11-28';

  Map<String, String> buildHeaders({String accept = 'application/vnd.github+json'}) {
    final token = _tokenProvider()?.trim() ?? '';
    return {
      'Accept': accept,
      'X-GitHub-Api-Version': apiVersion,
      'User-Agent': 'Ming-Store',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '$baseUrl$path',
        queryParameters: query,
        options: Options(headers: buildHeaders(), responseType: ResponseType.json),
      );
      return response.data;
    } on DioException catch (error) {
      throw mapError(error);
    }
  }

  Future<String> getRawText(String url, {Map<String, String>? query}) async {
    try {
      final response = await _dio.get<String>(
        url,
        queryParameters: query,
        options: Options(
          headers: buildHeaders(accept: 'application/vnd.github.raw+json'),
          responseType: ResponseType.plain,
        ),
      );
      return response.data ?? '';
    } on DioException catch (error) {
      throw mapError(error);
    }
  }

  /// 下载纯文本资源（校验文件等），可走代理地址。
  Future<String> getPlainText(String url) async {
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      return response.data ?? '';
    } on DioException catch (error) {
      throw mapError(error);
    }
  }

  GitHubApiException mapError(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    if (response == null) {
      return GitHubApiException(message: '网络请求失败：${error.message ?? '未知错误'}');
    }
    final data = response.data;
    final bodyMessage = data is Map ? '${data['message'] ?? ''}' : '';
    final remaining = response.headers.value('x-ratelimit-remaining');
    final resetSeconds = int.tryParse(response.headers.value('x-ratelimit-reset') ?? '');
    final reset = resetSeconds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(resetSeconds * 1000, isUtc: true);
    final rateLimited = status == 429 ||
        (status == 403 && (remaining == '0' || bodyMessage.toLowerCase().contains('rate limit')));
    final unauthorized = status == 401 || (status == 403 && bodyMessage.toLowerCase().contains('bad credentials'));
    return GitHubApiException(
      message: bodyMessage.isEmpty ? 'GitHub 请求失败（${status ?? '未知'}）' : bodyMessage,
      statusCode: status,
      rateLimitReset: reset,
      isRateLimited: rateLimited,
      isUnauthorized: unauthorized,
    );
  }
}
