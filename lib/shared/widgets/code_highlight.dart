import 'package:flutter/material.dart';

/// 轻量语法高亮支持的语言。
enum CodeLanguage {
  dart,
  kotlin,
  java,
  python,
  javascript,
  json,
  yaml,
  shell,
  markdown,
  plain;

  static CodeLanguage fromPath(String path) {
    final lower = path.toLowerCase();
    final dot = lower.lastIndexOf('.');
    final extension = dot < 0 ? '' : lower.substring(dot + 1);
    switch (extension) {
      case 'dart':
        return CodeLanguage.dart;
      case 'kt':
      case 'kts':
        return CodeLanguage.kotlin;
      case 'java':
        return CodeLanguage.java;
      case 'py':
        return CodeLanguage.python;
      case 'js':
      case 'jsx':
      case 'ts':
      case 'tsx':
        return CodeLanguage.javascript;
      case 'json':
        return CodeLanguage.json;
      case 'yml':
      case 'yaml':
        return CodeLanguage.yaml;
      case 'sh':
      case 'bash':
      case 'zsh':
        return CodeLanguage.shell;
      case 'md':
      case 'markdown':
        return CodeLanguage.markdown;
      default:
        return CodeLanguage.plain;
    }
  }
}

/// 简易 token 化高亮（关键词 / 字符串 / 注释 / 数字），不依赖第三方高亮包。
class CodeHighlighter {
  const CodeHighlighter._();

  static const Map<CodeLanguage, List<String>> keywords = {
    CodeLanguage.dart: [
      'abstract', 'as', 'async', 'await', 'bool', 'break', 'case', 'catch', 'class', 'const',
      'continue', 'default', 'do', 'double', 'dynamic', 'else', 'enum', 'extends', 'false',
      'final', 'finally', 'for', 'if', 'implements', 'import', 'in', 'int', 'is', 'late', 'final',
      'new', 'null', 'override', 'required', 'return', 'static', 'super', 'switch', 'this', 'throw',
      'true', 'try', 'var', 'void', 'while', 'with', 'yield',
    ],
    CodeLanguage.kotlin: [
      'abstract', 'as', 'break', 'class', 'companion', 'const', 'continue', 'data', 'do', 'else',
      'enum', 'false', 'for', 'fun', 'if', 'import', 'in', 'interface', 'is', 'null', 'object',
      'override', 'package', 'private', 'protected', 'public', 'return', 'sealed', 'super', 'suspend',
      'this', 'throw', 'true', 'try', 'val', 'var', 'when', 'while',
    ],
    CodeLanguage.java: [
      'abstract', 'boolean', 'break', 'case', 'catch', 'class', 'continue', 'default', 'do', 'else',
      'enum', 'extends', 'false', 'final', 'finally', 'for', 'if', 'implements', 'import', 'int',
      'interface', 'new', 'null', 'package', 'private', 'protected', 'public', 'return', 'static',
      'super', 'switch', 'this', 'throw', 'true', 'try', 'void', 'while',
    ],
    CodeLanguage.python: [
      'and', 'as', 'assert', 'async', 'await', 'break', 'class', 'continue', 'def', 'del', 'elif',
      'else', 'except', 'False', 'finally', 'for', 'from', 'global', 'if', 'import', 'in', 'is',
      'lambda', 'None', 'nonlocal', 'not', 'or', 'pass', 'raise', 'return', 'True', 'try', 'while',
      'with', 'yield',
    ],
    CodeLanguage.javascript: [
      'async', 'await', 'break', 'case', 'catch', 'class', 'const', 'continue', 'default', 'delete',
      'do', 'else', 'export', 'extends', 'false', 'finally', 'for', 'from', 'function', 'if',
      'import', 'in', 'instanceof', 'let', 'new', 'null', 'of', 'return', 'switch', 'this', 'throw',
      'true', 'try', 'typeof', 'undefined', 'var', 'void', 'while', 'yield',
    ],
    CodeLanguage.json: ['true', 'false', 'null'],
    CodeLanguage.yaml: ['true', 'false', 'null', 'yes', 'no'],
    CodeLanguage.shell: [
      'case', 'do', 'done', 'elif', 'else', 'esac', 'export', 'fi', 'for', 'function', 'if', 'in',
      'local', 'read', 'return', 'then', 'until', 'while',
    ],
    CodeLanguage.markdown: [],
    CodeLanguage.plain: [],
  };

  static TextSpan highlight(
    String code,
    CodeLanguage language, {
    required TextStyle baseStyle,
    required Color keywordColor,
    required Color stringColor,
    required Color commentColor,
    required Color numberColor,
  }) {
    final keywordList = keywords[language] ?? const [];
    final commentPrefix = switch (language) {
      CodeLanguage.python || CodeLanguage.shell || CodeLanguage.yaml => '#',
      CodeLanguage.markdown || CodeLanguage.plain => null,
      _ => '//',
    };
    final commentPattern = commentPrefix == null ? null : RegExp.escape(commentPrefix);
    final keywordPattern = keywordList.isEmpty
        ? null
        : '\\b(?:${keywordList.map(RegExp.escape).join('|')})\\b';

    final pattern = RegExp(
      '${commentPattern == null ? '((?!x)x)' : '($commentPattern[^\\n]*)'}'
      r'|("""[\s\S]*?"""|\x27\x27\x27[\s\S]*?\x27\x27\x27|"(?:[^"\\\n]|\\.)*"|\x27(?:[^\x27\\\n]|\\.)*\x27)'
      r'|(\b\d+(?:\.\d+)?\b)'
      '${keywordPattern == null ? '|((?!x)x)' : '|($keywordPattern)'}',
    );

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in pattern.allMatches(code)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: code.substring(cursor, match.start), style: baseStyle));
      }
      final token = match.group(0)!;
      Color color = baseStyle.color ?? Colors.white;
      if (match.group(1) != null) {
        color = commentColor;
      } else if (match.group(2) != null) {
        color = stringColor;
      } else if (match.group(3) != null) {
        color = numberColor;
      } else if (match.group(4) != null) {
        color = keywordColor;
      }
      spans.add(TextSpan(text: token, style: baseStyle.copyWith(color: color)));
      cursor = match.end;
    }
    if (cursor < code.length) {
      spans.add(TextSpan(text: code.substring(cursor), style: baseStyle));
    }
    return TextSpan(children: spans, style: baseStyle);
  }
}

/// 代码块渲染：等宽字体 + 横向滚动 + 简易高亮。
class CodeBlockView extends StatelessWidget {
  const CodeBlockView({
    super.key,
    required this.code,
    required this.language,
    this.maxHeight,
  });

  final String code;
  final CodeLanguage language;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 12.5,
      height: 1.45,
      color: isDark ? const Color(0xFFE6E8EF) : const Color(0xFF1F2430),
    );
    final span = CodeHighlighter.highlight(
      code,
      language,
      baseStyle: baseStyle,
      keywordColor: isDark ? const Color(0xFF8AB4FF) : const Color(0xFF2F5FDE),
      stringColor: isDark ? const Color(0xFF9CD68B) : const Color(0xFF1D7A3A),
      commentColor: isDark ? const Color(0xFF7E8799) : const Color(0xFF7A8394),
      numberColor: isDark ? const Color(0xFFE7B36B) : const Color(0xFFB06000),
    );
    final content = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(12),
      child: SelectableText.rich(span),
    );
    return Container(
      width: double.infinity,
      constraints: maxHeight == null ? null : BoxConstraints(maxHeight: maxHeight!),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141821) : const Color(0xFFF2F4F8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: maxHeight == null ? content : SingleChildScrollView(child: content),
    );
  }
}
