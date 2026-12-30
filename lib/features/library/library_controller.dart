import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/domain/entities/download_record.dart';
import '../../core/providers/core_providers.dart';

part 'library_controller.g.dart';

/// Library：已下载项目文件的列表与管理。
@riverpod
class LibraryController extends _$LibraryController {
  @override
  Future<List<DownloadRecord>> build() async {
    return ref.watch(libraryRepositoryProvider).listRecords();
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  /// 删除本地文件与 Library 记录。
  Future<void> deleteRecord(DownloadRecord record) async {
    final file = File(record.filePath);
    if (await file.exists()) {
      await file.delete();
    }
    await ref.read(libraryRepositoryProvider).deleteRecord(record.id);
    ref.invalidateSelf();
  }

  /// 删除某个项目的全部本地文件与记录。
  Future<void> deleteRecordsOfRepo(String owner, String repo) async {
    final records = await ref.read(libraryRepositoryProvider).listRecords();
    for (final record in records) {
      if (record.owner == owner && record.repo == repo) {
        final file = File(record.filePath);
        if (await file.exists()) {
          await file.delete();
        }
      }
    }
    await ref.read(libraryRepositoryProvider).deleteRecordsOfRepo(owner, repo);
    ref.invalidateSelf();
  }
}
