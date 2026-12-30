import '../../utils/json_utils.dart';

class ReleaseAsset {
  const ReleaseAsset({
    required this.id,
    required this.name,
    required this.downloadUrl,
    required this.size,
    required this.contentType,
    required this.digest,
  });

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) => ReleaseAsset(
        id: asInt(json['id']),
        name: asString(json['name']),
        downloadUrl: asString(json['browser_download_url']),
        size: asInt(json['size']),
        contentType: asString(json['content_type']),
        digest: asStringOrNull(json['digest']),
      );

  final int id;
  final String name;
  final String downloadUrl;
  final int size;
  final String contentType;

  /// GitHub 现在直接在资产上给出 `sha256:<hex>` 形式的摘要。
  final String? digest;

  /// 解析出十六进制 SHA-256（没有则为 null）。
  String? get sha256 {
    final value = digest;
    if (value == null) return null;
    final lower = value.toLowerCase();
    if (lower.startsWith('sha256:')) {
      final hex = lower.substring('sha256:'.length);
      return RegExp(r'^[0-9a-f]{64}$').hasMatch(hex) ? hex : null;
    }
    return RegExp(r'^[0-9a-f]{64}$').hasMatch(lower) ? lower : null;
  }

  bool get isApk => name.toLowerCase().endsWith('.apk');

  bool get isChecksumFile {
    final lower = name.toLowerCase();
    return lower == 'checksums.txt' ||
        lower == 'checksums.sha256' ||
        lower == 'sha256sums.txt' ||
        lower.endsWith('.sha256') ||
        lower.endsWith('.sha256sum') ||
        lower.endsWith('.checksums');
  }
}

class ReleaseInfo {
  const ReleaseInfo({
    required this.id,
    required this.tagName,
    required this.name,
    required this.body,
    required this.publishedAt,
    required this.htmlUrl,
    required this.isPrerelease,
    required this.isDraft,
    required this.assets,
  });

  factory ReleaseInfo.fromJson(Map<String, dynamic> json) => ReleaseInfo(
        id: asInt(json['id']),
        tagName: asString(json['tag_name']),
        name: asString(json['name'], fallback: asString(json['tag_name'])),
        body: asString(json['body']),
        publishedAt: asDate(json['published_at']),
        htmlUrl: asString(json['html_url']),
        isPrerelease: asBool(json['prerelease']),
        isDraft: asBool(json['draft']),
        assets: asMapList(json['assets']).map(ReleaseAsset.fromJson).toList(growable: false),
      );

  final int id;
  final String tagName;
  final String name;
  final String body;
  final DateTime? publishedAt;
  final String htmlUrl;
  final bool isPrerelease;
  final bool isDraft;
  final List<ReleaseAsset> assets;

  /// 首选的安装包：优先 .apk，否则取体积最大的资产。
  ReleaseAsset? get primaryAsset {
    for (final asset in assets) {
      if (asset.isApk) return asset;
    }
    if (assets.isEmpty) return null;
    final sorted = [...assets]..sort((a, b) => b.size.compareTo(a.size));
    return sorted.first;
  }

  ReleaseAsset? get checksumAsset {
    for (final asset in assets) {
      if (asset.isChecksumFile) return asset;
    }
    return null;
  }
}
