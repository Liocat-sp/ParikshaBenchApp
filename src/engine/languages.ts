import type { LocalizedText } from './types';

export interface ExamLanguage {
  code: string;
  nativeLabel: string;
  englishLabel: string;
  rtl: boolean;
}

export const SUPPORTED_EXAM_LANGUAGES: ExamLanguage[] = [
  { code: 'en', nativeLabel: 'English', englishLabel: 'English', rtl: false },
  { code: 'hi', nativeLabel: 'हिन्दी', englishLabel: 'Hindi', rtl: false },
  { code: 'ta', nativeLabel: 'தமிழ்', englishLabel: 'Tamil', rtl: false },
  { code: 'te', nativeLabel: 'తెలుగు', englishLabel: 'Telugu', rtl: false },
  { code: 'mr', nativeLabel: 'मराठी', englishLabel: 'Marathi', rtl: false },
  { code: 'bn', nativeLabel: 'বাংলা', englishLabel: 'Bengali', rtl: false },
  { code: 'gu', nativeLabel: 'ગુજરાતી', englishLabel: 'Gujarati', rtl: false },
  { code: 'kn', nativeLabel: 'ಕನ್ನಡ', englishLabel: 'Kannada', rtl: false },
  { code: 'ml', nativeLabel: 'മലയാളം', englishLabel: 'Malayalam', rtl: false },
  { code: 'pa', nativeLabel: 'ਪੰਜਾਬੀ', englishLabel: 'Punjabi', rtl: false },
  { code: 'or', nativeLabel: 'ଓଡ଼ିଆ', englishLabel: 'Odia', rtl: false },
  { code: 'ur', nativeLabel: 'اردو', englishLabel: 'Urdu', rtl: true },
];

export function isRtlLanguage(code: string): boolean {
  return SUPPORTED_EXAM_LANGUAGES.find((l) => l.code === code)?.rtl ?? false;
}

export function resolveLocalizedText(map: LocalizedText, lang: string): string {
  const direct = (map[lang] ?? '').trim();
  return direct.length > 0 ? direct : (map.en ?? '').trim();
}
