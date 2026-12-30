import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

/// 打开已下载文件：APK 走系统安装器，其它文件提示“文件已就绪”。
///
/// 只有在哈希校验通过后，UI 才允许调用这里。
Future<void> openDownloadedFile(BuildContext context, String filePath) async {
  final messenger = ScaffoldMessenger.of(context);
  final file = File(filePath);
  if (!await file.exists()) {
    messenger.showSnackBar(const SnackBar(content: Text('文件不存在，可能已被删除')));
    return;
  }
  if (!filePath.toLowerCase().endsWith('.apk')) {
    messenger.showSnackBar(SnackBar(content: Text('文件已就绪：$filePath')));
    return;
  }
  final result = await OpenFilex.open(filePath);
  if (result.type != ResultType.done) {
    messenger.showSnackBar(SnackBar(content: Text('无法打开安装器：${result.message}')));
  }
}
