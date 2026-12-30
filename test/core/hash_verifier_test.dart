import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/download/hash_verifier.dart';

void main() {
  group('HashVerifier', () {
    test('matches 对比时忽略大小写与 sha256: 前缀', () {
      final hex = 'a' * 64;
      expect(HashVerifier.matches(expected: 'SHA256:${hex.toUpperCase()}', actual: hex), isTrue);
      expect(HashVerifier.matches(expected: hex, actual: 'b' * 64), isFalse);
      expect(HashVerifier.matches(expected: '', actual: hex), isFalse);
    });

    test('parseChecksumText 解析 sha256sum 输出', () {
      final hex = '1' * 64;
      final content = '''
# checksums
$hex  ming-store-release.apk
${'2' * 64}  other.zip
''';
      expect(HashVerifier.parseChecksumText(content, 'ming-store-release.apk'), hex);
      expect(HashVerifier.parseChecksumText(content, 'other.zip'), '2' * 64);
      expect(HashVerifier.parseChecksumText(content, 'missing.apk'), isNull);
    });

    test('parseChecksumText 解析 name: hash 形式', () {
      final hex = '3' * 64;
      expect(HashVerifier.parseChecksumText('ming-store-release.apk: $hex', 'ming-store-release.apk'), hex);
    });

    test('sha256OfFile 与 crypto 直接计算一致', () async {
      final dir = await Directory.systemTemp.createTemp('ming_store_hash');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/demo.apk');
      await file.writeAsString('hello ming-store');
      final expected = sha256.convert('hello ming-store'.codeUnits).toString();
      final verifier = const HashVerifier();
      expect(await verifier.sha256OfFile(file), expected);
      final result = await verifier.verifyFile(file, expected);
      expect(result.matches, isTrue);
    });
  });
}
