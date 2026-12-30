import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/utils/formatters.dart';
import '../../shared/widgets/code_highlight.dart';
import '../../shared/widgets/common_views.dart';
import 'repo_detail_controllers.dart';

/// 源码文件查看页（文本高亮，二进制文件提供下载）。
class BlobPage extends ConsumerWidget {
  const BlobPage({
    super.key,
    required this.owner,
    required this.repo,
    required this.branch,
    required this.path,
  });

  final String owner;
  final String repo;
  final String branch;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(fileContentProvider(owner, repo, branch, path));

    return Scaffold(
      appBar: AppBar(
        title: Text(path.split('/').last, overflow: TextOverflow.ellipsis),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '$owner/$repo · $branch · $path',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
        ),
      ),
      body: async.when(
        loading: () => const LoadingView(message: '加载文件内容…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(fileContentProvider(owner, repo, branch, path)),
        ),
        data: (file) {
          if (file.isBinary) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.insert_drive_file_outlined, size: 44),
                    const SizedBox(height: 12),
                    Text('${file.name}（${formatBytes(file.size)}）'),
                    const SizedBox(height: 6),
                    const Text('二进制或超大文件不支持预览'),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(file.downloadUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('下载文件（gh-proxy）'),
                    ),
                  ],
                ),
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: CodeBlockView(
              code: file.content,
              language: CodeLanguage.fromPath(file.path),
            ),
          );
        },
      ),
    );
  }
}
