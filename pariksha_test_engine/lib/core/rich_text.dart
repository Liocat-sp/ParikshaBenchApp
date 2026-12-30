/// Inline & block rich-text + LaTeX AST parser.
/// Tokenizes LaTeX (`$$...$$`, `$...$`) BEFORE inline formatting so math
/// expressions like `x^2`, `a_i`, `2 * 3` are never corrupted.
/// Pure Dart — zero Flutter UI imports.
library;

// ---------------------------------------------------------------------------
// Inline AST
// ---------------------------------------------------------------------------

sealed class InlineNode {
  const InlineNode();
}

class TextInlineNode extends InlineNode {
  const TextInlineNode(this.value);
  final String value;
}

class InlineMathNode extends InlineNode {
  const InlineMathNode(this.latex);
  final String latex;
}

class DisplayMathInlineNode extends InlineNode {
  const DisplayMathInlineNode(this.latex);
  final String latex;
}

class CodeInlineNode extends InlineNode {
  const CodeInlineNode(this.value);
  final String value;
}

class BoldInlineNode extends InlineNode {
  const BoldInlineNode(this.children);
  final List<InlineNode> children;
}

class UnderlineInlineNode extends InlineNode {
  const UnderlineInlineNode(this.children);
  final List<InlineNode> children;
}

class ItalicInlineNode extends InlineNode {
  const ItalicInlineNode(this.children);
  final List<InlineNode> children;
}

class SupInlineNode extends InlineNode {
  const SupInlineNode(this.value);
  final String value;
}

class SubInlineNode extends InlineNode {
  const SubInlineNode(this.value);
  final String value;
}

class LineBreakInlineNode extends InlineNode {
  const LineBreakInlineNode();
}

// ---------------------------------------------------------------------------
// Block AST
// ---------------------------------------------------------------------------

sealed class BlockNode {
  const BlockNode();
}

class ParagraphBlockNode extends BlockNode {
  const ParagraphBlockNode(this.inlines);
  final List<InlineNode> inlines;
}

class DisplayMathBlockNode extends BlockNode {
  const DisplayMathBlockNode(this.latex);
  final String latex;
}

class TableBlockNode extends BlockNode {
  const TableBlockNode({required this.headers, required this.rows});
  final List<List<InlineNode>> headers;
  final List<List<List<InlineNode>>> rows;
}

class BlockquoteBlockNode extends BlockNode {
  const BlockquoteBlockNode(this.inlines);
  final List<InlineNode> inlines;
}

class BulletListBlockNode extends BlockNode {
  const BulletListBlockNode(this.items);
  final List<List<InlineNode>> items;
}

class OrderedListBlockNode extends BlockNode {
  const OrderedListBlockNode(this.items);
  final List<List<InlineNode>> items;
}

// ---------------------------------------------------------------------------
// Inline Parser (LaTeX-first tokenization)
// ---------------------------------------------------------------------------

List<InlineNode> parseInline(String input) {
  final nodes = <InlineNode>[];
  final buffer = StringBuffer();
  var i = 0;
  final n = input.length;

  void flushText() {
    if (buffer.isNotEmpty) {
      nodes.add(TextInlineNode(buffer.toString()));
      buffer.clear();
    }
  }

  while (i < n) {
    // Escaped dollar sign: \$
    if (input[i] == r'\' && i + 1 < n && input[i + 1] == r'$') {
      buffer.write(r'$');
      i += 2;
      continue;
    }

    // Display math: $$...$$
    if (input.startsWith(r'$$', i)) {
      final close = input.indexOf(r'$$', i + 2);
      if (close != -1) {
        flushText();
        nodes.add(DisplayMathInlineNode(input.substring(i + 2, close).trim()));
        i = close + 2;
        continue;
      }
    }

    // Inline math: $...$ (ignoring escaped \$)
    if (input[i] == r'$') {
      var close = i + 1;
      var found = false;
      while (close < n) {
        if (input[close] == r'\' && close + 1 < n) {
          close += 2;
          continue;
        }
        if (input[close] == r'$') {
          found = true;
          break;
        }
        close++;
      }
      if (found && close > i + 1) {
        flushText();
        nodes.add(InlineMathNode(input.substring(i + 1, close).trim()));
        i = close + 1;
        continue;
      }
    }

    // Line break: \n
    if (input[i] == '\n') {
      flushText();
      nodes.add(const LineBreakInlineNode());
      i++;
      continue;
    }

    // Inline code: `code`
    if (input[i] == '`') {
      final close = input.indexOf('`', i + 1);
      if (close != -1 && close > i + 1) {
        flushText();
        nodes.add(CodeInlineNode(input.substring(i + 1, close)));
        i = close + 1;
        continue;
      }
    }

    // Bold: **bold**
    if (input.startsWith('**', i)) {
      final close = input.indexOf('**', i + 2);
      if (close != -1 && close > i + 2) {
        flushText();
        nodes.add(BoldInlineNode(parseInline(input.substring(i + 2, close))));
        i = close + 2;
        continue;
      }
    }

    // Underline: __underline__
    if (input.startsWith('__', i)) {
      final close = input.indexOf('__', i + 2);
      if (close != -1 && close > i + 2) {
        flushText();
        nodes.add(
          UnderlineInlineNode(parseInline(input.substring(i + 2, close))),
        );
        i = close + 2;
        continue;
      }
    }

    // Italic: *italic* (no leading/trailing space inside)
    if (input[i] == '*' && i + 1 < n && input[i + 1] != ' ' && input[i + 1] != '*') {
      final close = input.indexOf('*', i + 1);
      if (close != -1 && close > i + 1 && input[close - 1] != ' ') {
        flushText();
        nodes.add(ItalicInlineNode(parseInline(input.substring(i + 1, close))));
        i = close + 1;
        continue;
      }
    }

    // Superscript: ^sup^ (no spaces, <= 24 chars)
    if (input[i] == '^') {
      final close = input.indexOf('^', i + 1);
      if (close != -1 && close > i + 1) {
        final inner = input.substring(i + 1, close);
        if (inner.length <= 24 && !inner.contains(' ') && !inner.contains('\n')) {
          flushText();
          nodes.add(SupInlineNode(inner));
          i = close + 1;
          continue;
        }
      }
    }

    // Subscript: ~sub~ (no spaces, <= 24 chars)
    if (input[i] == '~') {
      final close = input.indexOf('~', i + 1);
      if (close != -1 && close > i + 1) {
        final inner = input.substring(i + 1, close);
        if (inner.length <= 24 && !inner.contains(' ') && !inner.contains('\n')) {
          flushText();
          nodes.add(SubInlineNode(inner));
          i = close + 1;
          continue;
        }
      }
    }

    buffer.write(input[i]);
    i++;
  }

  flushText();
  return nodes;
}

// ---------------------------------------------------------------------------
// Block Parser
// ---------------------------------------------------------------------------

final RegExp _kSeparatorRowRe = RegExp(r'^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)+\|?\s*$');
final RegExp _kBulletRe = RegExp(r'^[-*]\s+(.+)$');
final RegExp _kOrderedRe = RegExp(r'^\d+\.\s+(.+)$');

/// Splits a markdown table row on `|` while ignoring pipes inside `$...$`.
List<String> splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);

  final cells = <String>[];
  final buf = StringBuffer();
  var inMath = false;

  for (var i = 0; i < trimmed.length; i++) {
    final ch = trimmed[i];
    if (ch == r'\' && i + 1 < trimmed.length) {
      buf.write(ch);
      buf.write(trimmed[i + 1]);
      i++;
      continue;
    }
    if (ch == r'$') {
      inMath = !inMath;
      buf.write(ch);
      continue;
    }
    if (ch == '|' && !inMath) {
      cells.add(buf.toString().trim());
      buf.clear();
      continue;
    }
    buf.write(ch);
  }
  cells.add(buf.toString().trim());
  return cells;
}

List<BlockNode> parseBlocks(String input) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');
  final blocks = <BlockNode>[];
  var i = 0;

  while (i < lines.length) {
    final line = lines[i];
    final trimmed = line.trim();

    if (trimmed.isEmpty) {
      i++;
      continue;
    }

    // Standalone single-line $$...$$
    if (trimmed.startsWith(r'$$') && trimmed.endsWith(r'$$') && trimmed.length > 4) {
      final latex = trimmed.substring(2, trimmed.length - 2).trim();
      blocks.add(DisplayMathBlockNode(latex));
      i++;
      continue;
    }

    // Multi-line $$ block
    if (trimmed == r'$$' || (trimmed.startsWith(r'$$') && !trimmed.substring(2).contains(r'$$'))) {
      final mathBuf = StringBuffer();
      if (trimmed.length > 2) mathBuf.writeln(trimmed.substring(2));
      i++;
      while (i < lines.length) {
        final lt = lines[i].trim();
        if (lt.endsWith(r'$$')) {
          final before = lt.substring(0, lt.length - 2);
          if (before.isNotEmpty) mathBuf.write(before);
          i++;
          break;
        }
        mathBuf.writeln(lines[i]);
        i++;
      }
      blocks.add(DisplayMathBlockNode(mathBuf.toString().trim()));
      continue;
    }

    // Markdown pipe table (header + separator row)
    if (trimmed.contains('|') &&
        i + 1 < lines.length &&
        _kSeparatorRowRe.hasMatch(lines[i + 1].trim())) {
      final headerCells = splitTableRow(trimmed).map(parseInline).toList();
      i += 2;
      final rows = <List<List<InlineNode>>>[];
      while (i < lines.length && lines[i].trim().contains('|') && lines[i].trim().isNotEmpty) {
        rows.add(splitTableRow(lines[i]).map(parseInline).toList());
        i++;
      }
      blocks.add(TableBlockNode(headers: headerCells, rows: rows));
      continue;
    }

    // Blockquote callout
    if (trimmed.startsWith('> ')) {
      final quoteLines = <String>[];
      while (i < lines.length && lines[i].trim().startsWith('> ')) {
        quoteLines.add(lines[i].trim().substring(2));
        i++;
      }
      blocks.add(BlockquoteBlockNode(parseInline(quoteLines.join('\n'))));
      continue;
    }

    // Bullet list
    if (_kBulletRe.hasMatch(trimmed)) {
      final items = <List<InlineNode>>[];
      while (i < lines.length) {
        final m = _kBulletRe.firstMatch(lines[i].trim());
        if (m == null) break;
        items.add(parseInline(m.group(1)!));
        i++;
      }
      blocks.add(BulletListBlockNode(items));
      continue;
    }

    // Numbered list
    if (_kOrderedRe.hasMatch(trimmed)) {
      final items = <List<InlineNode>>[];
      while (i < lines.length) {
        final m = _kOrderedRe.firstMatch(lines[i].trim());
        if (m == null) break;
        items.add(parseInline(m.group(1)!));
        i++;
      }
      blocks.add(OrderedListBlockNode(items));
      continue;
    }

    // Paragraph (collect consecutive plain lines)
    final paraLines = <String>[];
    while (i < lines.length) {
      final lt = lines[i].trim();
      if (lt.isEmpty) break;
      if (lt.startsWith(r'$$')) break;
      if (lt.startsWith('> ')) break;
      if (_kBulletRe.hasMatch(lt)) break;
      if (_kOrderedRe.hasMatch(lt)) break;
      if (lt.contains('|') &&
          i + 1 < lines.length &&
          _kSeparatorRowRe.hasMatch(lines[i + 1].trim())) {
        break;
      }
      paraLines.add(lines[i]);
      i++;
    }
    blocks.add(ParagraphBlockNode(parseInline(paraLines.join('\n'))));
  }

  return blocks;
}
