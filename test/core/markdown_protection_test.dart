import 'package:flutter_test/flutter_test.dart';
import 'package:ming_store/core/translation/markdown_protection.dart';

void main() {
  group('MarkdownProtection.protect', () {
    test('链接锚文本可翻译，URL 被占位符保护', () {
      final protection = MarkdownProtection.protect('See [the docs](https://example.com/docs) for details.');
      expect(protection.skeleton, contains('[the docs]⟦0⟧'));
      expect(protection.placeholders, ['(https://example.com/docs)']);
      expect(protection.restore(protection.skeleton), 'See [the docs](https://example.com/docs) for details.');
    });

    test('图片整个被保护，不会被翻译', () {
      final protection =
          MarkdownProtection.protect('Logo: ![alt text](https://img.example.com/logo.png) here');
      expect(protection.placeholders, ['![alt text](https://img.example.com/logo.png)']);
      expect(protection.skeleton, isNot(contains('alt text')));
    });

    test('代码块、行内 code、HTML 标签与裸 URL 都被保护', () {
      const source = '''
Run `flutter pub get` now.

```dart
final a = 1;
```

<div align="center">x</div>

https://github.com/o/r
''';
      final protection = MarkdownProtection.protect(source);
      expect(protection.skeleton, isNot(contains('final a = 1;')));
      expect(protection.skeleton, isNot(contains('flutter pub get')));
      expect(protection.skeleton, isNot(contains('<div')));
      expect(protection.skeleton, isNot(contains('https://github.com/o/r')));
      expect(protection.restore(protection.skeleton), source);
    });

    test('表格分隔行被保护，表格内容可翻译', () {
      const source = '''
| name | desc |
| --- | --- |
| alpha | beta |
''';
      final protection = MarkdownProtection.protect(source);
      expect(protection.placeholders.any((p) => p.contains('---')), isTrue);
      expect(protection.skeleton, contains('alpha'));
      expect(protection.restore(protection.skeleton), source);
    });

    test('徽章（图片链接）整体被保护', () {
      const source = '[![Build](https://img.shields.io/badge/build-passing-green)](https://ci.example.com)';
      final protection = MarkdownProtection.protect(source);
      // 图片被保护，外链 URL 被保护，锚文本（图片本身）保留占位
      expect(protection.restore(protection.skeleton), source);
      expect(protection.skeleton, isNot(contains('shields.io')));
    });
  });

  group('MarkdownProtection.validate', () {
    test('占位符完整时校验通过', () {
      final protection = MarkdownProtection.protect('See [docs](https://a.b) and ![img](https://c.d).');
      final translated = protection.skeleton.replaceAll('See', '见').replaceAll('and', '以及');
      expect(protection.validate(translated), isEmpty);
    });

    test('占位符丢失时校验失败', () {
      final protection = MarkdownProtection.protect('See [docs](https://a.b) please.');
      final translated = protection.skeleton.replaceAll('⟦0⟧', '');
      expect(protection.validate(translated), isNotEmpty);
    });

    test('标题数量变化时校验失败', () {
      final protection = MarkdownProtection.protect('# Title\n\nBody text.');
      expect(protection.validate('Title\n\n正文'), isNotEmpty);
    });

    test('表格行数量变化时校验失败', () {
      const source = '| a | b |\n| --- | --- |\n| 1 | 2 |\n';
      final protection = MarkdownProtection.protect(source);
      final broken = protection.skeleton.replaceAll('| 1 | 2 |', '1 2');
      expect(protection.validate(broken), isNotEmpty);
    });
  });

  group('MarkdownChunker', () {
    test('按行切分后可用换行无损拼回', () {
      final source = List.generate(60, (i) => 'line $i').join('\n');
      const chunker = MarkdownChunker(maxChars: 60);
      final chunks = chunker.split(source);
      expect(chunks.length, greaterThan(1));
      expect(chunks.every((chunk) => chunk.length <= 80), isTrue);
      expect(chunker.reassemble(chunks), source);
    });

    test('短文本不切分', () {
      const chunker = MarkdownChunker(maxChars: 200);
      expect(chunker.split('short'), ['short']);
    });
  });
}
