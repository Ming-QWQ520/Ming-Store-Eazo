import 'download_models.dart';

/// 下载后端产生的事件。
sealed class DownloadBackendEvent {
  const DownloadBackendEvent(this.taskId);

  final String taskId;
}

class DownloadStatusEvent extends DownloadBackendEvent {
  const DownloadStatusEvent(super.taskId, this.status, {this.error});

  final DownloadStatus status;
  final String? error;
}

class DownloadProgressEvent extends DownloadBackendEvent {
  const DownloadProgressEvent(
    super.taskId, {
    required this.progress,
    required this.bytesDownloaded,
    required this.totalBytes,
    required this.speedBytesPerSecond,
  });

  final double progress;
  final int bytesDownloaded;
  final int totalBytes;
  final double speedBytesPerSecond;
}

/// 下载后端抽象：App 里是 background_downloader，测试里是假实现。
abstract class DownloadBackend {
  Stream<DownloadBackendEvent> get events;

  Future<void> configure();

  Future<void> enqueue(DownloadJob job);

  Future<void> pause(String taskId);

  Future<void> resume(String taskId);

  Future<void> cancel(String taskId);

  Future<void> pauseAll();

  Future<void> resumeAll();

  /// 任务完成后的本地文件路径（Android 上是应用专属目录下的 downloads/）。
  Future<String> resolveLocalPath(DownloadJob job);
}
