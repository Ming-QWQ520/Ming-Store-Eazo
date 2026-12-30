import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/core_providers.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/gh_avatar.dart';
import '../../shared/widgets/common_views.dart';
import '../downloads/download_actions.dart';
import '../feed/description_translation.dart';
import 'repo_detail_controllers.dart';
import 'tabs/actions_tab.dart';
import 'tabs/code_tab.dart';
import 'tabs/commits_tab.dart';
import 'tabs/contributors_tab.dart';
import 'tabs/issues_tab.dart';
import 'tabs/pulls_tab.dart';
import 'tabs/readme_tab.dart';

class RepoDetailPage extends ConsumerStatefulWidget {
  const RepoDetailPage({super.key, required this.owner, required this.repo});

  final String owner;
  final String repo;

  @override
  ConsumerState<RepoDetailPage> createState() => _RepoDetailPageState();
}

class _RepoDetailPageState extends ConsumerState<RepoDetailPage> with SingleTickerProviderStateMixin {
  static const List<String> _tabLabels = ['README', '议题', 'PR', 'Actions', '贡献者', '代码', '提交'];

  late final TabController _tabController = TabController(length: _tabLabels.length, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    final repo = widget.repo;
    final bundleAsync = ref.watch(repoBundleProvider(owner, repo));
    final selectedBranch = ref.watch(branchSelectionProvider(owner, repo));

    return Scaffold(
      appBar: AppBar(
        title: Text('$owner/$repo', overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: '在 GitHub 打开',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => launchUrl(
              Uri.parse('https://github.com/$owner/$repo'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(repoBundleProvider(owner, repo));
            },
          ),
        ],
      ),
      body: bundleAsync.when(
        loading: () => const LoadingView(message: '正在加载仓库信息…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(repoBundleProvider(owner, repo)),
        ),
        data: (bundle) {
          final branch = selectedBranch ?? bundle.detail.defaultBranch;
          return Column(
            children: [
              _RepoHeader(
                bundle: bundle,
                branch: branch,
                onBranchChanged: (value) => ref.read(branchSelectionProvider(owner, repo).notifier).select(value),
              ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [for (final label in _tabLabels) Tab(text: label)],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ReadmeTab(owner: owner, repo: repo, branch: branch),
                    IssuesTab(owner: owner, repo: repo),
                    PullsTab(owner: owner, repo: repo),
                    ActionsTab(owner: owner, repo: repo),
                    ContributorsTab(owner: owner, repo: repo),
                    CodeTab(owner: owner, repo: repo, branch: branch),
                    CommitsTab(owner: owner, repo: repo, branch: branch),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: RepoDownloadBar(owner: owner, repo: repo),
    );
  }
}

class _RepoHeader extends ConsumerStatefulWidget {
  const _RepoHeader({
    required this.bundle,
    required this.branch,
    required this.onBranchChanged,
  });

  final RepoBundle bundle;
  final String branch;
  final ValueChanged<String> onBranchChanged;

  @override
  ConsumerState<_RepoHeader> createState() => _RepoHeaderState();
}

class _RepoHeaderState extends ConsumerState<_RepoHeader> {
  bool _showOriginalDescription = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detail = widget.bundle.detail;
    final proxy = ref.watch(ghProxyProvider);
    final description = detail.description ?? '';
    String? translated;
    if (description.trim().isNotEmpty) {
      translated = ref.watch(translatedDescriptionProvider(description)).valueOrNull;
    }
    final shownDescription =
        (!_showOriginalDescription && translated != null) ? translated : description;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 236),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GhAvatar(
                  imageUrl: proxy.avatarUrl(detail.ownerAvatarUrl),
                  fallbackText: detail.owner,
                  size: 44,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              detail.owner,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              detail.ownerType == 'Organization' ? '组织' : '用户',
                              style: TextStyle(fontSize: 10, color: scheme.onSecondaryContainer),
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: detail.fullName));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已复制仓库全名')),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(detail.fullName, style: theme.textTheme.bodySmall),
                            const SizedBox(width: 4),
                            Icon(Icons.copy_rounded, size: 13, color: scheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (detail.language != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(detail.language!, style: const TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            if (shownDescription.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(shownDescription, style: theme.textTheme.bodyMedium),
                  ),
                  if (translated != null)
                    IconButton(
                      tooltip: _showOriginalDescription ? '看译文' : '看原文',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        _showOriginalDescription ? Icons.translate_rounded : Icons.text_fields_rounded,
                        size: 18,
                      ),
                      onPressed: () => setState(() => _showOriginalDescription = !_showOriginalDescription),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                InfoChip(icon: Icons.star_rounded, label: '${formatCount(detail.stars)} Star'),
                InfoChip(icon: Icons.visibility_rounded, label: '${formatCount(detail.watchers)} 关注者(watchers)'),
                InfoChip(icon: Icons.notifications_active_rounded, label: '${formatCount(detail.subscribers)} 订阅者'),
                InfoChip(icon: Icons.fork_right_rounded, label: '${formatCount(detail.forks)} Fork'),
                InfoChip(icon: Icons.adjust_rounded, label: '${formatCount(detail.openIssuesCount)} Open Issues'),
                if (detail.licenseName != null)
                  InfoChip(icon: Icons.balance_rounded, label: detail.licenseName!),
                InfoChip(icon: Icons.update_rounded, label: formatRelativeTime(detail.pushedAt)),
              ],
            ),
            if (widget.bundle.topics.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final topic in widget.bundle.topics)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(topic, style: TextStyle(fontSize: 11, color: scheme.onPrimaryContainer)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.call_split_rounded, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text('分支', style: theme.textTheme.bodySmall),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: widget.bundle.branches.any((item) => item.name == widget.branch)
                      ? widget.branch
                      : null,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final branch in widget.bundle.branches)
                      DropdownMenuItem(value: branch.name, child: Text(branch.name, style: const TextStyle(fontSize: 13))),
                  ],
                  onChanged: (value) {
                    if (value != null) widget.onBranchChanged(value);
                  },
                ),
                const Spacer(),
                if (detail.isArchived)
                  Text('已归档', style: TextStyle(fontSize: 12, color: scheme.error)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
