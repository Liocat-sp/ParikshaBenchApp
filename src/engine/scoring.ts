import type {
  DetailedResultAnalytics,
  ExamType,
  MockTest,
  Question,
  SubjectName,
} from './types';

export const EXAM_POOL_SIZES: Record<ExamType, number> = {
  NEET_UG: 2_200_000,
  JEE_MAIN: 1_250_000,
  JEE_ADV: 190_000,
};

const round1 = (n: number) => Math.round(n * 10) / 10;

export function formatIndianNumber(value: number): string {
  const neg = value < 0;
  const s = Math.abs(Math.round(value)).toString();
  if (s.length <= 3) return neg ? `-${s}` : s;
  const last3 = s.slice(-3);
  let rest = s.slice(0, -3);
  const parts: string[] = [];
  while (rest.length > 2) {
    parts.unshift(rest.slice(-2));
    rest = rest.slice(0, -2);
  }
  if (rest) parts.unshift(rest);
  return `${neg ? '-' : ''}${parts.join(',')},${last3}`;
}

export function evaluateAnswer(
  q: Question,
  raw: string | null | undefined,
): 'correct' | 'incorrect' | 'unattempted' {
  const trimmed = (raw ?? '').trim();
  if (!trimmed) return 'unattempted';
  if (q.type === 'MCQ') {
    return trimmed.toLowerCase() === q.correctAnswer.trim().toLowerCase()
      ? 'correct'
      : 'incorrect';
  }
  const parsed = Number(trimmed);
  const expected = Number(q.correctAnswer.trim());
  if (!Number.isFinite(parsed) || !Number.isFinite(expected)) return 'incorrect';
  return Math.abs(parsed - expected) <= (q.numericTolerance ?? 0.01)
    ? 'correct'
    : 'incorrect';
}

export function classifyTimeBucket(
  outcome: 'correct' | 'incorrect' | 'unattempted',
  timeSec: number,
): 'Skipped' | 'Ideal Solve' | 'Slow Correct' | 'Rushed Mistake' | 'Slow Trap' {
  if (outcome === 'unattempted') return 'Skipped';
  if (outcome === 'correct') return timeSec > 150 ? 'Slow Correct' : 'Ideal Solve';
  return timeSec <= 25 ? 'Rushed Mistake' : 'Slow Trap';
}

export function estimatePercentile(score: number, mean: number, stdDev: number): number {
  const safeStd = Math.max(1, stdDev);
  const z = (score - mean) / safeStd;
  const cdf = 1 / (1 + Math.exp(-1.702 * z));
  return round1(Math.max(1.2, Math.min(99.9, cdf * 100)));
}

export function estimateRankRange(examType: ExamType, percentile: number): string {
  const pool = EXAM_POOL_SIZES[examType];
  const est = Math.max(1, Math.round(((100 - percentile) / 100) * pool));
  if (est <= 1000) return `AIR ~${formatIndianNumber(est)}`;
  return `AIR ${formatIndianNumber(Math.max(1, Math.round(est * 0.9)))} – ${formatIndianNumber(Math.round(est * 1.12))}`;
}

export function formatDuration(totalSec: number): string {
  const s = Math.max(0, Math.floor(totalSec));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = s % 60;
  const p = (v: number) => String(v).padStart(2, '0');
  return h > 0 ? `${p(h)}:${p(m)}:${p(sec)}` : `${p(m)}:${p(sec)}`;
}

export function computeDetailedAnalytics(
  test: MockTest,
  answers: Record<string, string | null>,
  timings: Record<string, number>,
): DetailedResultAnalytics {
  let score = 0;
  let maxScore = 0;
  let correctCount = 0;
  let incorrectCount = 0;
  let unattemptedCount = 0;

  const bySubj = new Map<
    SubjectName,
    { subject: SubjectName; score: number; maxScore: number; correct: number; incorrect: number; unattempted: number; totalTimeSec: number; count: number }
  >();
  const byTopic = new Map<
    string,
    { subject: SubjectName; topic: string; correct: number; incorrect: number; unattempted: number }
  >();
  const byDiff = {
    Easy: { difficulty: 'Easy' as const, correct: 0, incorrect: 0, unattempted: 0 },
    Medium: { difficulty: 'Medium' as const, correct: 0, incorrect: 0, unattempted: 0 },
    Hard: { difficulty: 'Hard' as const, correct: 0, incorrect: 0, unattempted: 0 },
  };
  const timeOutcome: DetailedResultAnalytics['timeOutcome'] = [];

  for (const q of test.questions) {
    maxScore += q.positiveMarks;
    const outcome = evaluateAnswer(q, answers[q.id]);
    const tSec = Math.max(0, timings[q.id] ?? 0);
    let delta = 0;
    if (outcome === 'correct') {
      delta = q.positiveMarks;
      correctCount++;
    } else if (outcome === 'incorrect') {
      delta = -q.negativeMarks;
      incorrectCount++;
    } else {
      unattemptedCount++;
    }
    score += delta;

    const sRec = bySubj.get(q.subject) ?? {
      subject: q.subject,
      score: 0,
      maxScore: 0,
      correct: 0,
      incorrect: 0,
      unattempted: 0,
      totalTimeSec: 0,
      count: 0,
    };
    sRec.score += delta;
    sRec.maxScore += q.positiveMarks;
    sRec.totalTimeSec += tSec;
    sRec.count++;
    sRec[outcome]++;
    bySubj.set(q.subject, sRec);

    const tk = `${q.subject}::${q.topic}`;
    const tRec = byTopic.get(tk) ?? {
      subject: q.subject,
      topic: q.topic,
      correct: 0,
      incorrect: 0,
      unattempted: 0,
    };
    tRec[outcome]++;
    byTopic.set(tk, tRec);

    byDiff[q.difficulty][outcome]++;

    timeOutcome.push({
      questionId: q.id,
      number: q.number,
      subject: q.subject,
      topic: q.topic,
      timeSec: tSec,
      outcome,
      bucket: classifyTimeBucket(outcome, tSec),
    });
  }

  const acc = (c: number, i: number) => (c + i > 0 ? Math.round((c / (c + i)) * 100) : 0);
  const percentile = estimatePercentile(score, test.benchmarkMean, test.benchmarkStdDev);

  return {
    score,
    maxScore,
    percentage: maxScore > 0 ? round1((score / maxScore) * 100) : 0,
    correctCount,
    incorrectCount,
    unattemptedCount,
    accuracy: acc(correctCount, incorrectCount),
    estimatedPercentile: percentile,
    estimatedRankRange: estimateRankRange(test.examType, percentile),
    bySubject: [...bySubj.values()].map((s) => ({
      subject: s.subject,
      score: s.score,
      maxScore: s.maxScore,
      correct: s.correct,
      incorrect: s.incorrect,
      unattempted: s.unattempted,
      accuracy: acc(s.correct, s.incorrect),
      avgTimeSec: s.count > 0 ? Math.round(s.totalTimeSec / s.count) : 0,
      totalTimeSec: s.totalTimeSec,
    })),
    byTopic: [...byTopic.values()].map((t) => ({
      ...t,
      accuracy: acc(t.correct, t.incorrect),
    })),
    byDifficulty: (['Easy', 'Medium', 'Hard'] as const).map((d) => ({
      ...byDiff[d],
      accuracy: acc(byDiff[d].correct, byDiff[d].incorrect),
    })),
    timeOutcome,
  };
}
