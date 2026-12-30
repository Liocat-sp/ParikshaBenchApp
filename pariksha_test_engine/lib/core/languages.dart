/// 12 Indian exam languages, RTL flag, and EN fallback.
/// Pure Dart — zero Flutter UI imports.
library;

import '../models/enums.dart';

class ExamLanguage {
  const ExamLanguage({
    required this.code,
    required this.nativeLabel,
    required this.englishLabel,
    this.rtl = false,
  });

  final String code;
  final String nativeLabel;
  final String englishLabel;
  final bool rtl;
}

/// Canonical order of the 12 supported Indian exam languages.
const List<ExamLanguage> kSupportedExamLanguages = [
  ExamLanguage(code: 'en', nativeLabel: 'English', englishLabel: 'English'),
  ExamLanguage(code: 'hi', nativeLabel: 'हिन्दी', englishLabel: 'Hindi'),
  ExamLanguage(code: 'ta', nativeLabel: 'தமிழ்', englishLabel: 'Tamil'),
  ExamLanguage(code: 'te', nativeLabel: 'తెలుగు', englishLabel: 'Telugu'),
  ExamLanguage(code: 'mr', nativeLabel: 'मराठी', englishLabel: 'Marathi'),
  ExamLanguage(code: 'bn', nativeLabel: 'বাংলা', englishLabel: 'Bengali'),
  ExamLanguage(code: 'gu', nativeLabel: 'ગુજરાતી', englishLabel: 'Gujarati'),
  ExamLanguage(code: 'kn', nativeLabel: 'ಕನ್ನಡ', englishLabel: 'Kannada'),
  ExamLanguage(code: 'ml', nativeLabel: 'മലയാളം', englishLabel: 'Malayalam'),
  ExamLanguage(code: 'pa', nativeLabel: 'ਪੰਜਾਬੀ', englishLabel: 'Punjabi'),
  ExamLanguage(code: 'or', nativeLabel: 'ଓଡ଼ିଆ', englishLabel: 'Odia'),
  ExamLanguage(
    code: 'ur',
    nativeLabel: 'اردو',
    englishLabel: 'Urdu',
    rtl: true,
  ),
];

final Map<String, ExamLanguage> _languageByCode = {
  for (final lang in kSupportedExamLanguages) lang.code: lang,
};

bool isSupportedLanguage(String code) => _languageByCode.containsKey(code);

ExamLanguage getLanguageMeta(String code) =>
    _languageByCode[code] ?? kSupportedExamLanguages.first;

bool isRtlLanguage(String code) => _languageByCode[code]?.rtl ?? false;

/// Resolves localized text with exact EN fallback rule:
/// `direct = (map[lang] ?? '').trim(); return direct.isNotEmpty ? direct : (map['en'] ?? '').trim();`
String resolveLocalizedText(LocalizedText map, String lang) {
  final direct = (map[lang] ?? '').trim();
  if (direct.isNotEmpty) return direct;
  return (map['en'] ?? '').trim();
}

/// Filters and orders test-advertised language codes against canonical order.
List<ExamLanguage> resolveAvailableLanguages(List<String> codes) {
  final requested = codes.toSet();
  final resolved = kSupportedExamLanguages
      .where((l) => requested.contains(l.code))
      .toList(growable: false);
  return resolved.isNotEmpty ? resolved : [kSupportedExamLanguages.first];
}
