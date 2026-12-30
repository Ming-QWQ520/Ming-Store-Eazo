import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/download/download_controller.dart';
import 'package:ming_store/core/download/download_models.dart';
import 'package:ming_store/core/domain/repositories/library_repository.dart';
import 'package:ming_store/core/providers/core_providers.dart';
import 'package:ming_store/core/providers/shared_preferences_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late FakeDownloadBackend backend;
  late InMemoryLibraryRepository library;
  late ProviderContainer container;

  Future<void> setUpContainer() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tempDir = await Directory.systemTemp.createTemp('ming_store_dl');
    backend = FakeDownloadBackend(tempDir: tempDir.path);
    library = InMemoryLibraryRepository();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        downloadBackendProvider.overrideWithValue(backend),
        libraryRepositoryProvider.overrideWithValue(library),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await backend.dispose();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });
  }

  Future<DownloadJob> enqueueSample({String? expectedSha}) async {
    final controller = container.read(downloadControllerProvider.notifier);
    return controller.enqueue(sampleRequest(expectedSha: expectedSha));
  }

  test('enqueue 生成任务并通过 gh-proxy 加速下载地址', () async {
    await setUpContainer();
    final job = await enqueueSample();
    expect(job.url, startsWith('https://gh-proxy.com/https://github.com/'));
    expect(backend.enqueued.single.taskId, job.taskId);
    expect(container.read(downloadControllerProvider).jobs[job.taskId]!.status, DownloadStatus.queued);
  });

  test('进度事件按 500ms 节流，完成后必达', () async {
    await setUpContainer();
    final job = await enqueueSample();
    backend.emitProgress(job.taskId, progress: 0.1);
    backend.emitProgress(job.taskId, progress: 0.2);
    await Future<void>.delayed(Duration.zero);

    final first = container.read(downloadControllerProvider).jobs[job.taskId]!;
    expect(first.progress, closeTo(0.1, 0.001));
    expect(first.status, DownloadStatus.running);

    await Future<void>.delayed(const Duration(milliseconds: 550));
    backend.emitProgress(job.taskId, progress: 0.5);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(downloadControllerProvider).jobs[job.taskId]!.progress, closeTo(0.5, 0.001));

    backend.emitProgress(job.taskId, progress: 1);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(downloadControllerProvider).jobs[job.taskId]!.progress, 1);
  });

  test('pause / resume / cancel / 全部操作转发到后端', () async {
    await setUpContainer();
    final job = await enqueueSample();
    final controller = container.read(downloadControllerProvider.notifier);

    await controller.pause(job.taskId);
    await controller.resume(job.taskId);
    await controller.pauseAll();
    await controller.resumeAll();
    await controller.cancel(job.taskId);

    expect(backend.paused, [job.taskId]);
    expect(backend.resumed, [job.taskId]);
    expect(backend.pauseAllCount, 1);
    expect(backend.resumeAllCount, 1);
    expect(backend.canceled, [job.taskId]);
    expect(container.read(downloadControllerProvider).jobs[job.taskId]!.status, DownloadStatus.canceled);
  });

  test('clearFinished 只清掉终态任务', () async {
    await setUpContainer();
    final job = await enqueueSample();
    container.read(downloadControllerProvider.notifier).clearFinished();
    expect(container.read(downloadControllerProvider).jobs.length, 1);

    backend.emitStatus(job.taskId, DownloadStatus.canceled);
    await Future<void>.delayed(Duration.zero);
    container.read(downloadControllerProvider.notifier).clearFinished();
    expect(container.read(downloadControllerProvider).jobs, isEmpty);
  });

  test('下载完成后 SHA-256 校验通过，写入 Library', () async {
    await setUpContainer();
    final content = 'ming-store apk bytes';
    final expected = sha256.convert(content.codeUnits).toString();
    final job = await enqueueSample(expectedSha: expected);
    final file = File(backend.tempDir + '/' + job.localFileName);
    await file.writeAsString(content);

    backend.emitStatus(job.taskId, DownloadStatus.completed);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final updated = container.read(downloadControllerProvider).jobs[job.taskId]!;
    expect(updated.status, DownloadStatus.completed);

    final records = await library.listRecords();
    expect(records.length, 1);
    expect(records.single.sha256, expected);
    expect(records.single.tag, 'v0.1.0');
  });

  test('哈希不匹配时任务失败，不写入 Library', () async {
    await setUpContainer();
    final job = await enqueueSample(expectedSha: 'a' * 64);
    final file = File(backend.tempDir + '/' + job.localFileName);
    await file.writeAsString('tampered');

    backend.emitStatus(job.taskId, DownloadStatus.completed);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final updated = container.read(downloadControllerProvider).jobs[job.taskId]!;
    expect(updated.status, DownloadStatus.failed);
    expect(updated.error, contains('哈希校验失败'));
    expect(await library.listRecords(), isEmpty);
  });

  test('聚合进度反映运行中的任务数与速度', () async {
    await setUpContainer();
    final job = await enqueueSample();
    backend.emitProgress(job.taskId, progress: 0.4, totalBytes: 1000, speed: 512);
    await Future<void>.delayed(Duration.zero);
    final aggregate = container.read(downloadControllerProvider).aggregate;
    expect(aggregate.total, 1);
    expect(aggregate.active, 1);
    expect(aggregate.hasActive, isTrue);
    expect(aggregate.speedBytesPerSecond, 512);
  });
}
