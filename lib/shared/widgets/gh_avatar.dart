import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 是否允许加载网络图片（Widget 测试里可关闭，避免真实网络请求）。
final networkImagesEnabledProvider = Provider<bool>((ref) => true);

/// 圆形头像：走 gh-proxy（如开启），失败时退化为首字母。
class GhAvatar extends ConsumerWidget {
  const GhAvatar({
    super.key,
    required this.imageUrl,
    required this.fallbackText,
    this.size = 40,
  });

  final String imageUrl;
  final String fallbackText;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.primaryContainer,
      ),
      child: Text(
        fallbackText.isEmpty ? '?' : fallbackText.substring(0, 1).toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );

    final enabled = ref.watch(networkImagesEnabledProvider);
    if (!enabled || imageUrl.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        imageUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
      ),
    );
  }
}
