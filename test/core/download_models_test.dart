import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/domain/entities/download_record.dart';
import 'package:ming_store/core/download/download_models.dart';

void main() {
  group('DownloadRequest', () {
    test('localFileName 采用 owner_repo_filename 规则', () {
      final request = DownloadRequest(
        owner: 'Ming-QWQ520',
        repo: 'Ming-Store-Eazo',
        tag: 'v0.1.0',
        assetName: 'ming store.apk',
        downloadUrl: 'https://github.com/x/y/releases/download/v0.1.0/app.apk',
        sizeBytes: 10,
      );
      expect(request.localFileName, 'Ming-QWQ520_Ming-Store-Eazo_ming_store.apk');
      expect(request.repoKey, 'Ming-QWQ520/Ming-Store-Eazo');
    });

    test('DownloadJob.fromRequest 生成稳定的 taskId', () {
      final request = DownloadRequest(
        owner: 'o',
        repo: 'r',
        tag: 'v1',
        assetName: 'a.apk',
        downloadUrl: 'https://github.com/o/r/releases/download/v1/a.apk',
        sizeBytes: 100,
      );
      final job = DownloadJob.fromRequest(request, acceleratedUrl: 'https://gh-proxy.com/https://github.com/o/r/...');
      expect(job.taskId, 'o_r_a.apk_v1');
      expect(job.status, DownloadStatus.queued);
      expect(job.progress, 0);
      expect(job.displayName, contains('o/r'));
    });
  });

  group('aggregateProgress', () {
    test('多任务聚合：已完成数、总数与整体进度', () {
      final jobs = [
        const DownloadJob(
          taskId: 'a',
          owner: 'o',
          repo: 'r',
          tag: 'v1',
          assetName: 'a.apk',
          localFileName: 'a',
          url: 'u',
          totalBytes: 100,
          expectedSha256: null,
          status: DownloadStatus.completed,
          progress: 1,
          bytesDownloaded: 100,
        ),
        const DownloadJob(
          taskId: 'b',
          owner: 'o',
          repo: 'r',
          tag: 'v1',
          assetName: 'b.apk',
          localFileName: 'b',
          url: 'u',
          totalBytes: 100,
          expectedSha256: null,
          status: DownloadStatus.running,
          progress: 0.5,
          bytesDownloaded: 50,
          speedBytesPerSecond: 2048,
        ),
        const DownloadJob(
          taskId: 'c',
          owner: 'o',
          repo: 'r',
          tag: 'v1',
          assetName: 'c.apk',
          localFileName: 'c',
          url: 'u',
          totalBytes: 100,
          expectedSha256: null,
          status: DownloadStatus.paused,
          progress: 0.2,
          bytesDownloaded: 20,
        ),
      ];

      final aggregate = aggregateProgress(jobs);
      expect(aggregate.total, 3);
      expect(aggregate.completed, 1);
      expect(aggregate.active, 1);
      expect(aggregate.speedBytesPerSecond, 2048);
      expect(aggregate.overallFraction, closeTo((100 + 50 + 20) / 300, 0.001));
      expect(aggregate.hasActive, isTrue);
    });

    test('空列表返回零进度', () {
      final aggregate = aggregateProgress(const []);
      expect(aggregate.total, 0);
      expect(aggregate.overallFraction, 0);
      expect(aggregate.hasActive, isFalse);
    });
  });

  group('DownloadRecord', () {
    test('toMap / fromMap 往返保持字段', () {
      final record = DownloadRecord(
        id: 3,
        owner: 'o',
        repo: 'r',
        tag: 'v1',
        assetName: 'a.apk',
        filePath: '/tmp/a.apk',
        sizeBytes: 123,
        sha256: 'f' * 64,
        downloadedAt: DateTime.utc(2026, 12, 30),
        downloadUrl: 'https://github.com/o/r/releases/download/v1/a.apk',
      );
      final restored = DownloadRecord.fromMap(record.toMap());
      expect(restored.id, 3);
      expect(restored.fullName, 'o/r');
      expect(restored.sha256, 'f' * 64);
      expect(restored.downloadedAt, DateTime.utc(2026, 12, 30));
    });
  });
}
