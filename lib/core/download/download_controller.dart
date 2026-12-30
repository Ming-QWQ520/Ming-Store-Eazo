import 'dart:async';
import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/entities/download_record.dart';
import '../providers/core_providers.dart';
import 'download_backend.dart';
import 'download_models.dart';
import 'hash_verifier.dart';

part 'download_controller.g.dart';

/// 下载任务的集合状态。
class DownloadTasksState {
  const DownloadTasksState({this.jobs = const {}});

  final Map<String, DownloadJob> jobs;

  List<DownloadJob> get list {
    final all = jobs.values.toList();
    all.sort((a, b) {
      final activeCompare = (b.status.isActive ? 1 : 0) - (a.status.isActive ? 1 : 0);
      if (activeCompare != 0) return activeCompare;
      return a.taskId.compareTo(b.taskId);
    });
    return all;
  }

  List<DownloadJob> get activeJobs => list.where((job) => job.status.isActive).toList(growable: false);

  List<DownloadJob> get finishedJobs => list.where((job) => job.status.isFinal).toList(growable: false);

  AggregateProgress get aggregate => aggregateProgress(jobs.values);

  bool get hasActive => activeJobs.isNotEmpty;

  DownloadJob? jobOfRepo(String repoKey) {
    for (final job in jobs.values) {
      if (job.repoKey == repoKey) return job;
    }
    return null;
  }

  DownloadTasksState copyWith({Map<String, DownloadJob>? jobs}) =>
      DownloadTasksState(jobs: jobs ?? this.jobs);
}

@Riverpod(keepAlive: true)
class DownloadController extends _$DownloadController {
  /// 进度 UI 更新节流：500ms，避免 ANR / 耗电。
  static const Duration progressThrottle = Duration(milliseconds: 500);

  final Map<String, DateTime> _lastProgressAt = {};

  @override
  DownloadTasksState build() {
    final backend = ref.watch(downloadBackendProvider);
    final subscription = backend.events.listen(_onBackendEvent);
    ref.onDispose(subscription.cancel);
    return const DownloadTasksState();
  }

  DownloadBackend get _backend => ref.read(downloadBackendProvider);

  DownloadJob? jobById(String taskId) => state.jobs[taskId];

  Future<DownloadJob> enqueue(DownloadRequest request) async {
    final proxy = ref.read(ghProxyProvider);
    final job = DownloadJob.fromRequest(request, acceleratedUrl: proxy.accelerate(request.downloadUrl));
    state = state.copyWith(jobs: {...state.jobs, job.taskId: job});
    await _backend.enqueue(job);
    return job;
  }

  Future<void> pause(String taskId) async {
    await _backend.pause(taskId);
  }

  Future<void> resume(String taskId) async {
    await _backend.resume(taskId);
  }

  Future<void> cancel(String taskId) async {
    await _backend.cancel(taskId);
    _updateJob(taskId, (job) => job.copyWith(status: DownloadStatus.canceled));
  }

  Future<void> pauseAll() async {
    await _backend.pauseAll();
  }

  Future<void> resumeAll() async {
    await _backend.resumeAll();
  }

  /// 清除已完成 / 已取消 / 失败的任务（不影响已下载文件）。
  void clearFinished() {
    final remaining = <String, DownloadJob>{};
    for (final entry in state.jobs.entries) {
      if (!entry.value.status.isFinal) remaining[entry.key] = entry.value;
    }
    state = state.copyWith(jobs: remaining);
  }

  void _updateJob(String taskId, DownloadJob Function(DownloadJob job) update) {
    final current = state.jobs[taskId];
    if (current == null) return;
    state = state.copyWith(jobs: {...state.jobs, taskId: update(current)});
  }

  void _onBackendEvent(DownloadBackendEvent event) {
    if (event is DownloadProgressEvent) {
      final now = DateTime.now();
      final last = _lastProgressAt[event.taskId];
      final finished = event.progress >= 1;
      if (!finished && last != null && now.difference(last) < progressThrottle) {
        return;
      }
      _lastProgressAt[event.taskId] = now;
      _updateJob(
        event.taskId,
        (job) => job.copyWith(
          status: DownloadStatus.running,
          progress: event.progress,
          bytesDownloaded: event.bytesDownloaded,
          totalBytes: event.totalBytes > 0 ? event.totalBytes : job.totalBytes,
          speedBytesPerSecond: event.speedBytesPerSecond,
        ),
      );
      return;
    }
    if (event is DownloadStatusEvent) {
      final job = state.jobs[event.taskId];
      if (job == null) return;
      _updateJob(
        event.taskId,
        (current) => current.copyWith(
          status: event.status,
          error: event.error,
          speedBytesPerSecond: event.status == DownloadStatus.running ? current.speedBytesPerSecond : 0,
        ),
      );
      if (event.status == DownloadStatus.completed) {
        unawaited(_finalize(job));
      }
    }
  }

  /// 下载完成后的收尾：SHA-256 校验 → 写入 Library。
  Future<void> _finalize(DownloadJob job) async {
    try {
      final path = await _backend.resolveLocalPath(job);
      final file = File(path);
      final expected = job.expectedSha256;
      final verifier = ref.read(hashVerifierProvider);
      var actual = '';
      if (await file.exists()) {
        actual = await verifier.sha256OfFile(file);
      }
      if (expected != null && expected.trim().isNotEmpty) {
        if (!HashVerifier.matches(expected: expected, actual: actual)) {
          _updateJob(
            job.taskId,
            (current) => current.copyWith(
              status: DownloadStatus.failed,
              error: '哈希校验失败：期望 ${HashVerifier.normalize(expected).substring(0, 12)}…，'
                  '实际 ${actual.length >= 12 ? actual.substring(0, 12) : actual}…',
            ),
          );
          return;
        }
      }
      final size = await file.exists() ? await file.length() : job.totalBytes;
      final record = DownloadRecord(
        id: 0,
        owner: job.owner,
        repo: job.repo,
        tag: job.tag,
        assetName: job.assetName,
        filePath: path,
        sizeBytes: size,
        sha256: actual,
        downloadedAt: DateTime.now().toUtc(),
        downloadUrl: job.url,
      );
      final saved = await ref.read(libraryRepositoryProvider).saveRecord(record);
      _updateJob(
        job.taskId,
        (current) => current.copyWith(
          status: DownloadStatus.completed,
          progress: 1,
          bytesDownloaded: saved.sizeBytes,
          totalBytes: saved.sizeBytes > 0 ? saved.sizeBytes : current.totalBytes,
          speedBytesPerSecond: 0,
        ),
      );
    } on Object catch (error) {
      _updateJob(
        job.taskId,
        (current) => current.copyWith(status: DownloadStatus.failed, error: '写入 Library 失败：$error'),
      );
    }
  }
}
