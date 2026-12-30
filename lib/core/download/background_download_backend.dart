import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'download_backend.dart';
import 'download_models.dart';

/// 基于 background_downloader 的后端：Android 前台服务 + 通知栏进度。
class BackgroundDownloadBackend implements DownloadBackend {
  BackgroundDownloadBackend({FileDownloader? downloader})
      : _downloader = downloader ?? FileDownloader();

  static const String group = 'ming_store';
  static const String directory = 'downloads';

  final FileDownloader _downloader;
  final Map<String, DownloadTask> _tasks = {};
  final StreamController<DownloadBackendEvent> _controller =
      StreamController<DownloadBackendEvent>.broadcast();
  StreamSubscription<TaskUpdate>? _subscription;
  bool _configured = false;

  @override
  Stream<DownloadBackendEvent> get events => _controller.stream;

  @override
  Future<void> configure() async {
    if (_configured) return;
    _configured = true;
    _subscription ??= _downloader.updates.listen(_onUpdate);
    await _downloader.configure(
      globalConfig: [
        (Config.runInForeground, true),
        (Config.holdingQueue, (3, null, null)),
      ],
    );
    _downloader.configureNotificationForGroup(
      group,
      running: const TaskNotification('正在下载 {filename}', '{progress}'),
      complete: const TaskNotification('下载完成', '{filename}'),
      error: const TaskNotification('下载失败', '{filename}'),
      paused: const TaskNotification('已暂停', '{filename}'),
      canceled: const TaskNotification('已取消', '{filename}'),
      progressBar: true,
    );
  }

  void _onUpdate(TaskUpdate update) {
    final taskId = update.task.taskId;
    if (update is TaskProgressUpdate) {
      final total = update.expectedFileSize > 0 ? update.expectedFileSize : 0;
      final downloaded = total > 0 ? (update.progress * total).round() : 0;
      _controller.add(DownloadProgressEvent(
        taskId,
        progress: update.progress.isNaN ? 0 : update.progress.clamp(0.0, 1.0),
        bytesDownloaded: downloaded,
        totalBytes: total,
        speedBytesPerSecond: update.networkSpeed > 0 ? update.networkSpeed * 1024 * 1024 : 0,
      ));
      return;
    }
    if (update is TaskStatusUpdate) {
      _controller.add(DownloadStatusEvent(
        taskId,
        _mapStatus(update.status),
        error: update.exception == null ? null : '${update.exception!.description}',
      ));
    }
  }

  static DownloadStatus _mapStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.enqueued:
      case TaskStatus.waitingToRetry:
        return DownloadStatus.queued;
      case TaskStatus.running:
        return DownloadStatus.running;
      case TaskStatus.complete:
        return DownloadStatus.completed;
      case TaskStatus.failed:
      case TaskStatus.notFound:
        return DownloadStatus.failed;
      case TaskStatus.canceled:
        return DownloadStatus.canceled;
      case TaskStatus.paused:
        return DownloadStatus.paused;
    }
  }

  @override
  Future<void> enqueue(DownloadJob job) async {
    await configure();
    final task = DownloadTask(
      taskId: job.taskId,
      url: job.url,
      filename: job.localFileName,
      directory: directory,
      baseDirectory: BaseDirectory.applicationDocuments,
      group: group,
      updates: Updates.statusAndProgress,
      allowPause: true,
      retries: 3,
      displayName: job.displayName,
      metaData: job.repoKey,
    );
    _tasks[job.taskId] = task;
    await _downloader.enqueue(task);
  }

  @override
  Future<void> pause(String taskId) async {
    final task = _tasks[taskId];
    if (task != null) await _downloader.pause(task);
  }

  @override
  Future<void> resume(String taskId) async {
    final task = _tasks[taskId];
    if (task != null) await _downloader.resume(task);
  }

  @override
  Future<void> cancel(String taskId) async {
    _tasks.remove(taskId);
    await _downloader.cancelTaskWithId(taskId);
  }

  @override
  Future<void> pauseAll() async {
    for (final task in _tasks.values) {
      await _downloader.pause(task);
    }
  }

  @override
  Future<void> resumeAll() async {
    for (final task in _tasks.values) {
      await _downloader.resume(task);
    }
  }

  @override
  Future<String> resolveLocalPath(DownloadJob job) async {
    final base = await getApplicationDocumentsDirectory();
    return p.join(base.path, directory, job.localFileName);
  }

  /// 供测试或页面销毁时释放资源。
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }

  /// 检查下载出的文件是否存在。
  Future<bool> fileExists(DownloadJob job) async {
    final path = await resolveLocalPath(job);
    return File(path).exists();
  }
}
