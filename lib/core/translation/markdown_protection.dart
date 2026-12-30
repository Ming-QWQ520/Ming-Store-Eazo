/// README 翻译时的 Markdown 结构保护。
///
/// 思路：把不能翻译的东西（代码块、行内 code、图片、HTML、URL、表格分隔线）
/// 换成 `⟦n⟧` 形式的占位符，让 LLM 只看到自然语言；翻译后再把占位符还原。
/// 还原前会校验占位符数量与结构是否被破坏，校验失败则回退原文。
library;

class MarkdownProtection {
  const MarkdownProtection({
    required this.skeleton,
    required this.placeholders,
  });

  static final RegExp placeholderPattern = RegExp(r'⟦(\d+)⟧');
  static const String _placeholderOpen = '⟦';
  static const String _placeholderClose = '⟧';

  /// 可翻译的骨架文本（含占位符）。
  final String skeleton;

  /// 占位符 `⟦i⟧` 对应的原始 Markdown 片段。
  final List<String> placeholders;

  static String _token(int index) => '$_placeholderOpen$index$_placeholderClose';

  /// 把 Markdown 拆成「骨架 + 占位符」。
  static MarkdownProtection protect(String markdown) {
    final buffer = StringBuffer();
    final placeholders = <String>[];
    var cursor = 0;

    for (final match in _protectedPattern.allMatches(markdown)) {
      if (match.start < cursor) continue;
      buffer.write(markdown.substring(cursor, match.start));
      final token = match.group(0)!;

      final linkText = _linkText(token);
      if (linkText != null) {
        // [锚文本](url)：锚文本可翻译，URL 用占位符保护
        final closeIndex = token.indexOf('](');
        buffer.write('[');
        buffer.write(linkText);
        buffer.write('](');
        buffer.write(_token(placeholders.length));
        buffer.write(')');
        placeholders.add(token.substring(closeIndex + 2, token.length - 1));
      } else {
        buffer.write(_token(placeholders.length));
        placeholders.add(token);
      }
      cursor = match.end;
    }
    buffer.write(markdown.substring(cursor));
    return MarkdownProtection(skeleton: buffer.toString(), placeholders: placeholders);
  }

  /// 若 token 是 `[text](url)` 形式返回锚文本，否则返回 null。
  static String? _linkText(String token) {
    if (!token.startsWith('[') || !token.endsWith(')')) return null;
    if (token.startsWith('![') || token.startsWith('[![')) return null;
    final closeIndex = token.indexOf('](');
    if (closeIndex <= 1) return null;
    return token.substring(1, closeIndex);
  }

  /// 把占位符还原回原始 Markdown。
  String restore(String translatedSkeleton) {
    return translatedSkeleton.replaceAllMapped(placeholderPattern, (match) {
      final index = int.tryParse(match.group(1) ?? '');
      if (index == null || index < 0 || index >= placeholders.length) {
        return match.group(0)!;
      }
      return placeholders[index];
    });
  }

  /// 检查译文骨架是否破坏了结构，返回错误列表（空列表表示通过）。
  ///
  /// - 每个占位符出现次数必须与骨架完全一致；
  /// - 标题（`#`）数量不能变化；
  /// - 表格行（含 `|`）数量不能变化。
  List<String> validate(String translatedSkeleton) {
    final errors = <String>[];

    final expected = _placeholderCounts(skeleton);
    final actual = _placeholderCounts(translatedSkeleton);
    if (expected.length != actual.length) {
      errors.add('占位符种类数量不一致（原 ${expected.length} / 译 ${actual.length}）');
    } else {
      for (var i = 0; i < expected.length; i++) {
        if (expected[i] != actual[i]) {
          errors.add('占位符 ⟦$i⟧ 出现次数不一致（原 ${expected[i]} / 译 ${actual[i]}）');
          break;
        }
      }
    }

    final expectedHeadings = _countHeadingLines(skeleton);
    final actualHeadings = _countHeadingLines(translatedSkeleton);
    if (expectedHeadings != actualHeadings) {
      errors.add('标题数量不一致（原 $expectedHeadings / 译 $actualHeadings）');
    }

    final expectedTableLines = _countTableLines(skeleton);
    final actualTableLines = _countTableLines(translatedSkeleton);
    if (expectedTableLines != actualTableLines) {
      errors.add('表格行数量不一致（原 $expectedTableLines / 译 $actualTableLines）');
    }

    return errors;
  }

  static List<int> _placeholderCounts(String text) {
    final counts = List<int>.filled(placeholdersCapacity(text), 0);
    for (final match in placeholderPattern.allMatches(text)) {
      final index = int.tryParse(match.group(1) ?? '');
      if (index == null || index < 0 || index >= counts.length) continue;
      counts[index]++;
    }
    return counts;
  }

  static int placeholdersCapacity(String text) {
    var maxIndex = -1;
    for (final match in placeholderPattern.allMatches(text)) {
      final index = int.tryParse(match.group(1) ?? '');
      if (index != null && index > maxIndex) maxIndex = index;
    }
    return maxIndex + 1;
  }

  static int _countHeadingLines(String text) =>
      text.split('\n').where((line) => RegExp(r'^\s{0,3}#{1,6}\s').hasMatch(line)).length;

  static int _countTableLines(String text) =>
      text.split('\n').where((line) => line.trimLeft().startsWith('|')).length;

  /// 受保护片段：代码块 > 表格分隔行 > 行内 code > 图片 > 链接 > HTML/尖括号 > 裸 URL。
  static final RegExp _protectedPattern = RegExp(
    r'(\[!\[[^\]]*\]\([^)]*\)\]\([^)]*\))'
    r'|(```[\s\S]*?```)'
    r'|(^[ \t]*\|?[ \t:-]*\|[ \t:|-]*$)'
    r'|(`[^`\n]*`)'
    r'|(!\[[^\]]*\]\([^)]*\))'
    r'|(\[[^\]]*\]\([^)]*\))'
    r'|(<[^>\n]+>)'
    r'|(https?://[^\s)\]>]+)',
    multiLine: true,
  );
}

/// 把骨架按行切成适合单次请求的块；占位符总在单行内，因此不会被切断。
class MarkdownChunker {
  const MarkdownChunker({this.maxChars = 2400});

  final int maxChars;

  List<String> split(String text) {
    if (text.length <= maxChars) return [text];
    final chunks = <String>[];
    final buffer = <String>[];
    var length = 0;

    for (final line in text.split('\n')) {
      final add = line.length + (buffer.isEmpty ? 0 : 1);
      if (buffer.isNotEmpty && length + add > maxChars) {
        chunks.add(buffer.join('\n'));
        buffer.clear();
        length = 0;
      }
      buffer.add(line);
      length += add;
    }
    if (buffer.isNotEmpty) chunks.add(buffer.join('\n'));
    return chunks;
  }

  String reassemble(List<String> chunks) => chunks.join('\n');
}
