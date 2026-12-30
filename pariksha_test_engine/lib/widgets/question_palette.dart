import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../models/test_models.dart';
import 'theme_tokens.dart';

/// 5-state CBT question palette matching exact spec shapes:
/// - Answered: green top-rounded
/// - Not Answered: red bottom-rounded
/// - Not Visited: slate box
/// - Marked: purple circle
/// - Answered & Marked: solid purple circle with green border
class QuestionPalette extends StatelessWidget {
  const QuestionPalette({
    super.key,
    required this.questions,
    required this.statuses,
    required this.currentIdx,
    required this.onSelect,
    required this.onSubmitPressed,
    this.candidateName = '',
    this.isCompact = false,
  });

  final List<Question> questions;
  final Map<String, QuestionStatus> statuses;
  final int currentIdx;
  final ValueChanged<int> onSelect;
  final VoidCallback onSubmitPressed;
  final String candidateName;
  final bool isCompact;

  int _count(bool Function(QuestionStatus s) predicate) {
    var n = 0;
    for (final q in questions) {
      if (predicate(statuses[q.id] ?? QuestionStatus.notVisited)) n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final answered = _count((s) => s == QuestionStatus.answered);
    final notAnswered = _count((s) => s == QuestionStatus.notAnswered);
    final notVisited = _count((s) => s == QuestionStatus.notVisited);
    final marked = _count((s) => s == QuestionStatus.marked);
    final answeredMarked = _count((s) => s == QuestionStatus.answeredMarked);

    return Container(
      color: ParikshaColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (candidateName.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: ParikshaColors.subtle,
                border: Border(
                  bottom: BorderSide(color: ParikshaColors.border),
                ),
              ),
              child: Text(
                candidateName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ParikshaColors.ink,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _LegendItem(
                  status: QuestionStatus.answered,
                  count: answered,
                  label: 'Answered',
                ),
                _LegendItem(
                  status: QuestionStatus.notAnswered,
                  count: notAnswered,
                  label: 'Not Answered',
                ),
                _LegendItem(
                  status: QuestionStatus.notVisited,
                  count: notVisited,
                  label: 'Not Visited',
                ),
                _LegendItem(
                  status: QuestionStatus.marked,
                  count: marked,
                  label: 'Marked',
                ),
                _LegendItem(
                  status: QuestionStatus.answeredMarked,
                  count: answeredMarked,
                  label: 'Ans & Marked',
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: ParikshaColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Question Palette',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ParikshaColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < questions.length; i++)
                        _PaletteBadge(
                          number: questions[i].number,
                          status: statuses[questions[i].id] ??
                              QuestionStatus.notVisited,
                          isActive: i == currentIdx,
                          onTap: () => onSelect(i),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ParikshaColors.border)),
            ),
            child: ElevatedButton(
              onPressed: onSubmitPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: ParikshaColors.brand,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Submit Test',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _statusDecoration(QuestionStatus status, {bool isActive = false}) {
  final ring = isActive
      ? Border.all(color: ParikshaColors.brand, width: 2.2)
      : null;

  return switch (status) {
    QuestionStatus.answered => BoxDecoration(
        color: ParikshaColors.ok,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(14),
          bottom: Radius.circular(4),
        ),
        border: ring,
      ),
    QuestionStatus.notAnswered => BoxDecoration(
        color: ParikshaColors.danger,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(4),
          bottom: Radius.circular(14),
        ),
        border: ring,
      ),
    QuestionStatus.notVisited => BoxDecoration(
        color: ParikshaColors.subtle,
        borderRadius: BorderRadius.circular(6),
        border: ring ?? Border.all(color: ParikshaColors.border),
      ),
    QuestionStatus.marked => BoxDecoration(
        color: ParikshaColors.marked,
        shape: BoxShape.circle,
        border: ring,
      ),
    QuestionStatus.answeredMarked => BoxDecoration(
        color: ParikshaColors.marked,
        shape: BoxShape.circle,
        border: Border.all(
          color: ParikshaColors.ok,
          width: isActive ? 3.2 : 2.6,
        ),
      ),
  };
}

class _PaletteBadge extends StatelessWidget {
  const _PaletteBadge({
    required this.number,
    required this.status,
    required this.isActive,
    required this.onTap,
  });

  final int number;
  final QuestionStatus status;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = status == QuestionStatus.notVisited
        ? ParikshaColors.ink
        : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 42,
        height: 40,
        alignment: Alignment.center,
        decoration: _statusDecoration(status, isActive: isActive),
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textColor,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.status,
    required this.count,
    required this.label,
  });

  final QuestionStatus status;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textColor = status == QuestionStatus.notVisited
        ? ParikshaColors.ink
        : Colors.white;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 22,
          alignment: Alignment.center,
          decoration: _statusDecoration(status),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: textColor,
              fontFamily: 'monospace',
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: ParikshaColors.muted,
          ),
        ),
      ],
    );
  }
}
