import test from 'node:test';
import assert from 'node:assert/strict';
import {
  classifyTimeBucket,
  computeDetailedAnalytics,
  estimatePercentile,
  estimateRankRange,
  formatDuration,
  formatIndianNumber,
} from './scoring';
import { evaluateExpression, sampleFunctionSegments } from './mathParser';
import {
  computeEventPenalty,
  computeIntegrityScore,
  computeRiskLevel,
  countStrikes,
  shouldAutoTerminate,
} from './proctoring';
import { isRtlLanguage, resolveLocalizedText, SUPPORTED_EXAM_LANGUAGES } from './languages';
import { DEMO_MOCK_TEST } from './sampleData';

test('12 languages canonical order and Urdu RTL', () => {
  assert.deepEqual(
    SUPPORTED_EXAM_LANGUAGES.map((l) => l.code),
    ['en', 'hi', 'ta', 'te', 'mr', 'bn', 'gu', 'kn', 'ml', 'pa', 'or', 'ur'],
  );
  assert.equal(isRtlLanguage('ur'), true);
  assert.equal(isRtlLanguage('hi'), false);
  assert.equal(resolveLocalizedText({ en: ' Hello ', hi: '   ' }, 'hi'), 'Hello');
});

test('math parser precedence, right-assoc ^, implicit mult, discontinuity split', () => {
  assert.equal(evaluateExpression('2 + 3 * 4', 0), 14);
  assert.equal(evaluateExpression('2^3^2', 0), 512);
  assert.equal(evaluateExpression('-x^2', 3), -9);
  assert.equal(evaluateExpression('(-x)^2', 3), 9);
  assert.equal(evaluateExpression('2x', 5), 10);
  assert.equal(evaluateExpression('(x+1)(x-1)', 4), 15);
  assert.ok(Math.abs(evaluateExpression('2sin(x)', Math.PI / 6) - 1) < 1e-9);
  assert.ok(Number.isNaN(evaluateExpression('1/0', 0)));
  assert.ok(Number.isNaN(evaluateExpression('ln(-1)', 0)));
  assert.ok(sampleFunctionSegments('1/x', -4, 4, -5, 5, 280).length >= 2);
});

test('scoring, percentile, Indian rank range, time buckets, duration', () => {
  assert.equal(estimatePercentile(10, 10, 6), 50);
  assert.equal(estimatePercentile(1000, 10, 6), 99.9);
  assert.equal(estimatePercentile(-1000, 10, 6), 1.2);
  assert.equal(formatIndianNumber(1250000), '12,50,000');
  assert.equal(estimateRankRange('JEE_ADV', 99.9), 'AIR ~190');
  assert.equal(estimateRankRange('NEET_UG', 50.0), 'AIR 9,90,000 – 12,32,000');
  assert.equal(classifyTimeBucket('correct', 150), 'Ideal Solve');
  assert.equal(classifyTimeBucket('correct', 151), 'Slow Correct');
  assert.equal(classifyTimeBucket('incorrect', 25), 'Rushed Mistake');
  assert.equal(classifyTimeBucket('incorrect', 26), 'Slow Trap');
  assert.equal(formatDuration(125), '02:05');
  assert.equal(formatDuration(3600), '01:00:00');

  const analytics = computeDetailedAnalytics(
    DEMO_MOCK_TEST,
    { q1: 'A', q2: '2.005', q3: 'A', q4: null },
    { q1: 45, q2: 180, q3: 20, q4: 0 },
  );
  assert.equal(analytics.score, 7);
  assert.equal(analytics.maxScore, 16);
  assert.equal(analytics.correctCount, 2);
  assert.equal(analytics.incorrectCount, 1);
  assert.equal(analytics.unattemptedCount, 1);
});

test('proctoring weights, absence scaling, risk tiers, auto-termination', () => {
  const ev = {
    eventId: 'e1',
    attemptId: 'a1',
    userId: 'u1',
    type: 'TAB_SWITCH' as const,
    severity: 'high' as const,
    questionNumber: 1,
    elapsedSec: 30,
    durationAwaySec: 25,
    detail: 'left app',
    timestampIso: new Date().toISOString(),
  };
  assert.equal(computeEventPenalty(ev), 24);
  assert.equal(computeIntegrityScore([ev]), 76);
  assert.equal(computeRiskLevel(80), 'low');
  assert.equal(computeRiskLevel(76), 'moderate');
  assert.equal(computeRiskLevel(49), 'high');
  assert.equal(countStrikes([ev]), 1);
  assert.equal(shouldAutoTerminate([ev], 1), true);
  assert.equal(shouldAutoTerminate([ev], 5), false);
});
