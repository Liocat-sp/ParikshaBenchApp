import 'package:pariksha_test_engine/core/rich_text.dart';
import 'package:test/test.dart';

void main() {
  test('tokenizes LaTeX before inline formatting so math is uncorrupted', () {
    final nodes = parseInline(r'Solve $x^2 + a_i + 2 * 3$ with **bold**');
    expect(nodes.whereType<InlineMathNode>().single.latex, 'x^2 + a_i + 2 * 3');
    expect(nodes.whereType<BoldInlineNode>().length, 1);
  });

  test('supports escaped dollars, inline code, underline, italic, sup, sub', () {
    final nodes = parseInline(r'Cost \$5 `code` __u__ *it* H~2~O x^2^');
    expect(nodes.whereType<TextInlineNode>().first.value, contains(r'$5'));
    expect(nodes.whereType<CodeInlineNode>().single.value, 'code');
    expect(nodes.whereType<UnderlineInlineNode>().length, 1);
    expect(nodes.whereType<ItalicInlineNode>().length, 1);
    expect(nodes.whereType<SubInlineNode>().single.value, '2');
    expect(nodes.whereType<SupInlineNode>().single.value, '2');
  });

  test('splitTableRow ignores pipes inside inline LaTeX', () {
    final cells = splitTableRow(r'| $|x|$ | Value |');
    expect(cells, [r'$|x|$', 'Value']);
  });

  test('parseBlocks detects display math, tables, blockquotes, lists', () {
    const sample = r'''
$$
E = mc^2
$$

| Quantity | Value |
| --- | --- |
| $|v|$ | $5\text{ m/s}$ |

> Note: take $g = 10$

- Item one
- Item two

1. First
2. Second
''';
    final blocks = parseBlocks(sample);
    expect(blocks.whereType<DisplayMathBlockNode>().length, 1);
    expect(blocks.whereType<TableBlockNode>().length, 1);
    expect(blocks.whereType<BlockquoteBlockNode>().length, 1);
    expect(blocks.whereType<BulletListBlockNode>().single.items.length, 2);
    expect(blocks.whereType<OrderedListBlockNode>().single.items.length, 2);
  });
}
