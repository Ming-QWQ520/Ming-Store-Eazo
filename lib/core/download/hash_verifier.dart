import 'dart:io';

import 'package:crypto/crypto.dart';

class HashVerificationResult {
  const HashVerificationResult({
    required this.expected,
    required this.actual,
    required this.matches,
  });

  final String expected;
  final String actual;
  final bool matches;
}

/// SHA-256 校验。
class HashVerifier {
  const HashVerifier();

  /// 流式计算文件 SHA-256（避免把大文件读进内存）。
  Future<String> sha256OfFile(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<HashVerificationResult> verifyFile(File file, String expectedSha256) async {
    final actual = await sha256OfFile(file);
    return HashVerificationResult(
      expected: normalize(expectedSha256),
      actual: actual,
      matches: matches(expected: expectedSha256, actual: actual),
    );
  }

  static String normalize(String hex) => hex.trim().toLowerCase().replaceFirst('sha256:', '');

  static bool matches({required String expected, required String actual}) {
    final a = normalize(expected);
    final b = normalize(actual);
    if (a.isEmpty || b.isEmpty) return false;
    return a == b;
  }

  /// 从 checksums.txt 一类文件里解析指定文件名的哈希。
  ///
  /// 支持 `sha256sum` 输出（`<hex>  <name>`）以及 `<name>: <hex>` 形式。
  static String? parseChecksumText(String content, String fileName) {
    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.isEmpty) continue;
      final hashCandidate = normalize(parts.first);
      final isHash = RegExp(r'^[0-9a-f]{64}$').hasMatch(hashCandidate);
      if (parts.length >= 2 && isHash) {
        final name = parts.last.replaceFirst(RegExp(r'^\*'), '').split('/').last;
        if (name == fileName) return hashCandidate;
        continue;
      }
      final colonIndex = line.indexOf(':');
      if (colonIndex > 0) {
        final name = line.substring(0, colonIndex).trim().split('/').last;
        final hash = normalize(line.substring(colonIndex + 1));
        if (name == fileName && RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) return hash;
      }
    }
    return null;
  }
}
