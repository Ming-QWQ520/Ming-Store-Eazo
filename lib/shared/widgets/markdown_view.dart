import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/core_providers.dart';
import 'gh_avatar.dart';

/// Markdown 渲染：图片统一走 gh-proxy，链接点击交给外部浏览器（或回调）。
class MarkdownView extends ConsumerWidget {
  const MarkdownView({
    super.key,
    required this.data,
    this.onTapLink,
    this.padding = const EdgeInsets.all(16),
  });

  final String data;

  /// 自定义链接处理；默认用系统浏览器打开。
  final void Function(String text, String? href, String title)? onTapLink;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final proxy = ref.watch(ghProxyProvider);
    final imagesEnabled = ref.watch(networkImagesEnabledProvider);
    final styleSheet = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      ),
      blockquoteDecoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3)),
      ),
      codeblockDecoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.8)),
      ),
    );

    return Padding(
      padding: padding,
      child: MarkdownBody(
        data: data,
        selectable: true,
        styleSheet: styleSheet,
      onTapLink: (text, href, title) {
        final handler = onTapLink;
        if (handler != null) {
          handler(text, href, title);
          return;
        }
        if (href != null) {
          launchUrl(Uri.parse(href), mode: LaunchMode.externalApplication);
        }
      },
      imageBuilder: (uri, title, alt) {
        final url = uri.toString();
        final resolved = url.startsWith('http') ? proxy.accelerate(url) : url;
        if (!imagesEnabled || !resolved.startsWith('http')) {
          return _ImageFallback(label: alt ?? title ?? '图片');
        }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                resolved,
                errorBuilder: (_, _, _) => _ImageFallback(label: alt ?? title ?? '图片'),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const SizedBox(
                    height: 120,
                    child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, size: 16, color: scheme.outline),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label.isEmpty ? '图片' : label,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
