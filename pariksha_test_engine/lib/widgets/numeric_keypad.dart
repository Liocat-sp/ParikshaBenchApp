import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'theme_tokens.dart';

/// Regex enforcing valid numerical input matching spec v1.0.0.
final RegExp kNumericalInputRegex = RegExp(r'^-?[0-9]*\.?[0-9]*$');

/// Built-in 3x4 decimal keypad (`7 8 9 / 4 5 6 / 1 2 3 / - 0 .`) + Backspace/Clear.
class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  void _append(String token) {
    String next;
    if (token == '-') {
      next = value.startsWith('-') ? value.substring(1) : '-$value';
    } else {
      next = '$value$token';
    }
    if (kNumericalInputRegex.hasMatch(next)) {
      onChanged(next);
    }
  }

  void _backspace() {
    if (value.isNotEmpty) {
      onChanged(value.substring(0, value.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['7', '8', '9'],
      ['4', '5', '6'],
      ['1', '2', '3'],
      ['-', '0', '.'],
    ];

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ParikshaColors.subtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ParikshaColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows) ...[
            Row(
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  Expanded(
                    child: _KeyButton(
                      label: row[i],
                      onTap: () => _append(row[i]),
                    ),
                  ),
                  if (i < row.length - 1) const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _backspace,
                  icon: const Icon(LucideIcons.delete, size: 16),
                  label: const Text('Backspace'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ParikshaColors.ink,
                    backgroundColor: ParikshaColors.surface,
                    side: const BorderSide(color: ParikshaColors.border),
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onChanged(''),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ParikshaColors.danger,
                    backgroundColor: ParikshaColors.surface,
                    side: const BorderSide(color: ParikshaColors.border),
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Clear'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ParikshaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ParikshaColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: ParikshaColors.ink,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }
}
