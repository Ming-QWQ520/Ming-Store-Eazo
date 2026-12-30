/// gh-proxy 加速 URL 构造。
///
/// 规则见 https://gh-proxy.com/docs/github-accelerator ：把原始 GitHub URL 直接拼在
/// 代理前缀之后，例如：
///   https://gh-proxy.com/https://github.com/owner/repo/releases/download/v1.0.0/app.apk
class GhProxy {
  const GhProxy({this.enabled = true});

  static const String host = 'https://gh-proxy.com/';
  static const String hostWithoutSlash = 'https://gh-proxy.com';

  /// 只有 GitHub 域名下的资源才走加速，其它地址原样返回。
  static const List<String> acceleratedHosts = [
    'github.com',
    'raw.githubusercontent.com',
    'objects.githubusercontent.com',
    'codeload.github.com',
    'release-assets.githubusercontent.com',
    'api.github.com',
    'gist.github.com',
    'gist.githubusercontent.com',
  ];

  final bool enabled;

  GhProxy copyWith({bool? enabled}) => GhProxy(enabled: enabled ?? this.enabled);

  /// 把任意 GitHub 资源 URL 转成加速 URL；非 GitHub URL 或开关关闭时原样返回。
  String accelerate(String url) {
    final trimmed = url.trim();
    if (!enabled || trimmed.isEmpty) return trimmed;
    if (trimmed.startsWith(host)) return trimmed;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      return trimmed;
    }
    if (!acceleratedHosts.contains(uri.host.toLowerCase())) return trimmed;
    return '$host$trimmed';
  }

  String? accelerateNullable(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    return accelerate(trimmed);
  }

  /// 仓库文件原始内容地址。
  String rawFileUrl({
    required String owner,
    required String repo,
    required String branch,
    required String path,
  }) {
    final encodedPath = path.split('/').map(Uri.encodeComponent).join('/');
    return accelerate(
      'https://raw.githubusercontent.com/$owner/$repo/${Uri.encodeComponent(branch)}/$encodedPath',
    );
  }

  /// Release 资产下载地址。
  String releaseAssetUrl(String browserDownloadUrl) => accelerate(browserDownloadUrl);

  /// 头像等 GitHub 资源地址（avatars.githubusercontent.com 不在加速域名内，直接返回）。
  String avatarUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    return accelerate(url);
  }
}
