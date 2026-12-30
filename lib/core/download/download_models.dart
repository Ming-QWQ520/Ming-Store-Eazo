import '../domain/entities/download_record.dart';

/// 下载任务状态。
enum DownloadStatus {
  queued,
  running,
  paused,
  completed,
  failed,
  canceled;

  bool get isActive => this == queued || this == running;

  bool get isFinal => this == completed || this == failed || this == canceled;

  String get label => switch (this) {
        DownloadStatus.queued => '排队中',
        DownloadStatus.running => '下载中',
        DownloadStatus.paused => '已暂停',
        DownloadStatus.completed => '已完成',
        DownloadStatus.failed => '失败',
        DownloadStatus.canceled => '已取消',
      };
}

/// 一个下载任务的 UI 状态。
class DownloadJob {
  const DownloadJob({
    required this.taskId,
    required this.owner,
    required this.repo,
    required this.tag,
    required this.assetName,
    required this.localFileName,
    required this.url,
    required this.totalBytes,
    required this.expectedSha256,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.bytesDownloaded = 0,
    this.speedBytesPerSecond = 0,
    this.error,
  });

  factory DownloadJob.fromRequest(DownloadRequest request, {required String acceleratedUrl}) {
    return DownloadJob(
      taskId: '${request.owner}_${request.repo}_${request.assetName}_${request.tag}'
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_'),
      owner: request.owner,
      repo: request.repo,
      tag: request.tag,
      assetName: request.assetName,
      localFileName: request.localFileName,
      url: acceleratedUrl,
      totalBytes: request.sizeBytes,
      expectedSha256: request.expectedSha256,
    );
  }

  final String taskId;
  final String owner;
  final String repo;
  final String tag;
  final String assetName;
  final String localFileName;
  final String url;
  final int totalBytes;
  final String? expectedSha256;
  final DownloadStatus status;
  final double progress;
  final int bytesDownloaded;
  final double speedBytesPerSecond;
  final String? error;

  String get repoKey => '$owner/$repo';

  String get displayName => '$owner/$repo · $assetName';

  DownloadJob copyWith({
    DownloadStatus? status,
    double? progress,
    int? bytesDownloaded,
    int? totalBytes,
    double? speedBytesPerSecond,
    String? error,
    String? url,
  }) =>
      DownloadJob(
        taskId: taskId,
        owner: owner,
        repo: repo,
        tag: tag,
        assetName: assetName,
        localFileName: localFileName,
        url: url ?? this.url,
        totalBytes: totalBytes ?? this.totalBytes,
        expectedSha256: expectedSha256,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        bytesDownloaded: bytesDownloaded ?? this.bytesDownloaded,
        speedBytesPerSecond: speedBytesPerSecond ?? this.speedBytesPerSecond,
        error: error ?? this.error,
      );
}

/// 多任务聚合进度（灵动岛 / 通知栏“已完成 X / 总计 Y”）。
class AggregateProgress {
  const AggregateProgress({
    required this.total,
    required this.completed,
    required this.active,
    required this.overallFraction,
    required this.speedBytesPerSecond,
  });

  final int total;
  final int completed;
  final int active;
  final double overallFraction;
  final double speedBytesPerSecond;

  bool get hasActive => active > 0;
}

AggregateProgress aggregateProgress(Iterable<DownloadJob> jobs) {
  final list = jobs.toList(growable: false);
  if (list.isEmpty) {
    return const AggregateProgress(
      total: 0,
      completed: 0,
      active: 0,
      overallFraction: 0,
      speedBytesPerSecond: 0,
    );
  }
  var totalBytes = 0;
  var downloadedBytes = 0;
  var completed = 0;
  var active = 0;
  var speed = 0.0;
  for (final job in list) {
    final jobTotal = job.totalBytes > 0 ? job.totalBytes : 0;
    totalBytes += jobTotal;
    if (job.status == DownloadStatus.completed) {
      completed++;
      downloadedBytes += jobTotal;
    } else if (job.status.isActive || job.status == DownloadStatus.paused) {
      if (job.status.isActive) active++;
      downloadedBytes += job.totalBytes > 0
          ? (job.progress * jobTotal).round().clamp(0, jobTotal)
          : job.bytesDownloaded;
      if (job.status == DownloadStatus.running) speed += job.speedBytesPerSecond;
    }
  }
  final fraction = totalBytes <= 0 ? 0.0 : (downloadedBytes / totalBytes).clamp(0.0, 1.0);
  return AggregateProgress(
    total: list.length,
    completed: completed,
    active: active,
    overallFraction: fraction,
    speedBytesPerSecond: speed,
  );
}
