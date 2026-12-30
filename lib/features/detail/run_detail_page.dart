import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_views.dart';
import 'repo_detail_controllers.dart';

class RunDetailPage extends ConsumerWidget {
  const RunDetailPage({
    super.key,
    required this.owner,
    required this.repo,
    required this.runId,
  });

  final String owner;
  final String repo;
  final int runId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(workflowRunJobsProvider(owner, repo, runId));

    return Scaffold(
      appBar: AppBar(title: Text('Run #$runId')),
      body: async.when(
        loading: () => const LoadingView(message: '加载运行任务…'),
        error: (error, _) => ErrorView(
          message: error.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(workflowRunJobsProvider(owner, repo, runId)),
        ),
        data: (jobs) {
          if (jobs.isEmpty) {
            return const EmptyView(message: '没有 job 信息');
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            itemCount: jobs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final job = jobs[index];
              final scheme = Theme.of(context).colorScheme;
              return Card(
                child: ExpansionTile(
                  shape: const Border(),
                  leading: Icon(
                    job.conclusion == 'success'
                        ? Icons.check_circle_rounded
                        : (job.conclusion == null ? Icons.sync_rounded : Icons.cancel_rounded),
                    color: job.conclusion == 'success' ? const Color(0xFF2E9E5B) : scheme.error,
                  ),
                  title: Text(job.name, style: const TextStyle(fontSize: 14)),
                  subtitle: Text(
                    '${job.status}${job.conclusion == null ? '' : ' · ${job.conclusion}'} · ${formatDuration(job.duration)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  children: [
                    for (final step in job.steps)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          step.conclusion == 'success'
                              ? Icons.check_rounded
                              : (step.conclusion == null ? Icons.radio_button_unchecked : Icons.close_rounded),
                          size: 16,
                          color: step.conclusion == 'success' ? const Color(0xFF2E9E5B) : scheme.outline,
                        ),
                        title: Text('${step.number}. ${step.name}', style: const TextStyle(fontSize: 13)),
                        trailing: Text(step.conclusion ?? step.status, style: const TextStyle(fontSize: 11)),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
