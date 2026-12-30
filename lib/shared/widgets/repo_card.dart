import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/entities/repo_entities.dart';
import '../../core/providers/core_providers.dart';
import '../utils/formatters.dart';
import 'gh_avatar.dart';

/// 信息流 / 搜索结果的项目卡片。
class RepoCard extends ConsumerWidget {
  const RepoCard({
    super.key,
    required this.repo,
    this.description,
    this.onTap,
    this.isDownloaded = false,
    this.hasUpdate = false,
  });

  final RepoSummary repo;

  /// 已翻译的中文描述（无则用原始 description）。
  final String? description;
  final VoidCallback? onTap;
  final bool isDownloaded;
  final bool hasUpdate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final proxy = ref.watch(ghProxyProvider);
    final avatarUrl = proxy.avatarUrl(repo.ownerAvatarUrl);
    final desc = (description ?? repo.description ?? '').trim();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GhAvatar(imageUrl: avatarUrl, fallbackText: repo.owner, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            repo.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (hasUpdate)
                          _Badge(label: '可更新', color: scheme.tertiaryContainer, textColor: scheme.onTertiaryContainer)
                        else if (isDownloaded)
                          _Badge(label: '已下载', color: scheme.secondaryContainer, textColor: scheme.onSecondaryContainer),
                      ],
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _Meta(icon: Icons.star_rounded, label: formatCount(repo.stars)),
                        _Meta(icon: Icons.fork_right_rounded, label: formatCount(repo.forks)),
                        if (repo.language != null)
                          _Meta(icon: Icons.circle, label: repo.language!, iconSize: 8),
                        _Meta(icon: Icons.update_rounded, label: formatRelativeTime(repo.pushedAt ?? repo.updatedAt)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color, required this.textColor});

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(fontSize: 10, color: textColor, fontWeight: FontWeight.w600)),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label, this.iconSize = 14});

  final IconData icon;
  final String label;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: iconSize, color: color),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
