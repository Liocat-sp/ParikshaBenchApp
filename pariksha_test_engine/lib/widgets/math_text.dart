import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../core/rich_text.dart';
import 'theme_tokens.dart';

/// Renders rich text + LaTeX AST produced by `core/rich_text.dart`.
/// Uses `flutter_math_fork` for `inlineMath` and `displayMath` nodes.
class MathText extends StatelessWidget {
  const MathText(
    this.text, {
    super.key,
    this.style,
    this.textDirection = TextDirection.ltr,
  });

  final String text;
  final TextStyle? style;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ??
        const TextStyle(
          fontSize: 15,
          height: 1.55,
          color: ParikshaColors.ink,
        );
    final blocks = parseBlocks(text);

    return Directionality(
      textDirection: textDirection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            _buildBlock(blocks[i], baseStyle),
            if (i < blocks.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildBlock(BlockNode block, TextStyle baseStyle) {
    return switch (block) {
      ParagraphBlockNode(:final inlines) =>
        _buildInlines(inlines, baseStyle),
      DisplayMathBlockNode(:final latex) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: Math.tex(
              latex,
              mathStyle: MathStyle.display,
              textStyle: baseStyle.copyWith(fontSize: (baseStyle.fontSize ?? 15) + 1),
              onErrorFallback: (err) => Text(
                latex,
                style: baseStyle.copyWith(fontFamily: 'monospace'),
              ),
            ),
          ),
        ),
      BlockquoteBlockNode(:final inlines) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: ParikshaColors.subtle,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ParikshaColors.border),
          ),
          child: _buildInlines(
            inlines,
            baseStyle.copyWith(color: ParikshaColors.muted),
          ),
        ),
      BulletListBlockNode(:final items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1, left: 4, right: 8),
                      child: Text('•', style: baseStyle),
                    ),
                    Expanded(child: _buildInlines(item, baseStyle)),
                  ],
                ),
              ),
          ],
        ),
      OrderedListBlockNode(:final items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 2, right: 8),
                      child: Text(
                        '${i + 1}.',
                        style: baseStyle.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(child: _buildInlines(items[i], baseStyle)),
                  ],
                ),
              ),
          ],
        ),
      TableBlockNode(:final headers, :final rows) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: ParikshaColors.border),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: ParikshaColors.subtle),
                children: [
                  for (final cell in headers)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: _buildInlines(
                        cell,
                        baseStyle.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
              for (final row in rows)
                TableRow(
                  children: [
                    for (final cell in row)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: _buildInlines(cell, baseStyle),
                      ),
                  ],
                ),
            ],
          ),
        ),
    };
  }

  Widget _buildInlines(List<InlineNode> nodes, TextStyle baseStyle) {
    final spans = <InlineSpan>[];
    for (final node in nodes) {
      spans.addAll(_nodeToSpans(node, baseStyle));
    }
    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      textDirection: textDirection,
    );
  }

  List<InlineSpan> _nodeToSpans(InlineNode node, TextStyle style) {
    return switch (node) {
      TextInlineNode(:final value) => [TextSpan(text: value, style: style)],
      LineBreakInlineNode() => [const TextSpan(text: '\n')],
      CodeInlineNode(:final value) => [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: ParikshaColors.subtle,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: ParikshaColors.border),
              ),
              child: Text(
                value,
                style: style.copyWith(
                  fontFamily: 'monospace',
                  fontSize: (style.fontSize ?? 15) - 1,
                ),
              ),
            ),
          ),
        ],
      BoldInlineNode(:final children) => [
          for (final c in children)
            ..._nodeToSpans(c, style.copyWith(fontWeight: FontWeight.w700)),
        ],
      UnderlineInlineNode(:final children) => [
          for (final c in children)
            ..._nodeToSpans(
              c,
              style.copyWith(decoration: TextDecoration.underline),
            ),
        ],
      ItalicInlineNode(:final children) => [
          for (final c in children)
            ..._nodeToSpans(c, style.copyWith(fontStyle: FontStyle.italic)),
        ],
      SupInlineNode(:final value) => [
          WidgetSpan(
            alignment: PlaceholderAlignment.top,
            child: Transform.translate(
              offset: const Offset(0, -3),
              child: Text(
                value,
                style: style.copyWith(fontSize: (style.fontSize ?? 15) * 0.72),
              ),
            ),
          ),
        ],
      SubInlineNode(:final value) => [
          WidgetSpan(
            alignment: PlaceholderAlignment.bottom,
            child: Transform.translate(
              offset: const Offset(0, 2),
              child: Text(
                value,
                style: style.copyWith(fontSize: (style.fontSize ?? 15) * 0.72),
              ),
            ),
          ),
        ],
      InlineMathNode(:final latex) => [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Math.tex(
                latex,
                mathStyle: MathStyle.text,
                textStyle: style,
                onErrorFallback: (_) => Text(
                  latex,
                  style: style.copyWith(fontFamily: 'monospace'),
                ),
              ),
            ),
          ),
        ],
      DisplayMathInlineNode(:final latex) => [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Math.tex(
                  latex,
                  mathStyle: MathStyle.display,
                  textStyle: style,
                  onErrorFallback: (_) => Text(
                    latex,
                    style: style.copyWith(fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ),
        ],
    };
  }
}
