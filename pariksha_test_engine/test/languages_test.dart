import 'package:pariksha_test_engine/core/languages.dart';
import 'package:test/test.dart';

void main() {
  test('contains all 12 Indian exam languages in canonical order', () {
    expect(
      kSupportedExamLanguages.map((l) => l.code).toList(),
      ['en', 'hi', 'ta', 'te', 'mr', 'bn', 'gu', 'kn', 'ml', 'pa', 'or', 'ur'],
    );
  });

  test('only Urdu is flagged RTL', () {
    expect(isRtlLanguage('ur'), isTrue);
    for (final lang in kSupportedExamLanguages) {
      if (lang.code != 'ur') {
        expect(lang.rtl, isFalse, reason: '${lang.code} should be LTR');
      }
    }
  });

  test('EN fallback handles missing, empty, and whitespace-only values', () {
    const text = {'en': ' Velocity ', 'hi': '   ', 'ta': 'திசைவேகம்'};
    expect(resolveLocalizedText(text, 'ta'), 'திசைவேகம்');
    expect(resolveLocalizedText(text, 'hi'), 'Velocity');
    expect(resolveLocalizedText(text, 'ur'), 'Velocity');
  });
}
