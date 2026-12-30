/// Grading, percentile, rank range, time buckets, and duration formatter.
/// Pure Dart — zero Flutter UI imports.
library;

import 'dart:math' as math;

import '../models/analytics_models.dart';
import '../models/enums.dart';
import '../models/test_models.dart';

const Map<ExamType, int> kExamPoolSizes = {
  ExamType.neetUg: 2200000,
  ExamType.jeeMain: 1250000,
  ExamType.jeeAdv: 190000,
};

double _roundTo1Decimal(num value) => (value * 10).round() / 10.0;

/// Formats an integer with Indian numbering commas (e.g. `1250000` -> `12,50,000`).
String formatIndianNumber(int value) {
  final isNegative = value < 0;
  final digits = value.abs().toString();
  if (digits.length <= 3) return isNegative ? '-$digits' : digits;

  final lastThree = digits.substring(digits.length - 3);
  var remaining = digits.substring(0, digits.length - 3);
  final parts = <String>[];

  while (remaining.length > 2) {
    parts.insert(0, remaining.substring(remaining.length - 2));
    remaining = remaining.substring(0, remaining.length - 2);
  }
  if (remaining.isNotEmpty) parts.insert(0, remaining);

  final formatted = '${parts.join(',')},$lastThree';
  return isNegative ? '-$formatted' : formatted;
}

/// Evaluates whether [rawAnswer] is correct, incorrect, or unattempted.
QuestionOutcome evaluateAnswer(Question question, String? rawAnswer) {
  final trimmed = (rawAnswer ?? '').trim();
  if (trimmed.isEmpty) return QuestionOutcome.unattempted;

  if (question.type == QuestionType.mcq) {
    final isMatch =
        trimmed.toLowerCase() == question.correctAnswer.trim().toLowerCase();
    return isMatch ? QuestionOutcome.correct : QuestionOutcome.incorrect;
  }

  // NUMERICAL
  final parsed = double.tryParse(trimmed);
  final expected = double.tryParse(question.correctAnswer.trim());
  if (parsed == null || expected == null || !parsed.isFinite || !expected.isFinite) {
    return QuestionOutcome.incorrect;
  }

  final tol = question.numericTolerance;
  return (parsed - expected).abs() <= tol
      ? QuestionOutcome.correct
      : QuestionOutcome.incorrect;
}

/// Computes time-outcome bucket per spec v1.0.0.
TimeBucket classifyTimeBucket(QuestionOutcome outcome, int timeSec) {
  return switch (outcome) {
    QuestionOutcome.unattempted => TimeBucket.skipped,
    QuestionOutcome.correct =>
      timeSec > 150 ? TimeBucket.slowCorrect : TimeBucket.idealSolve,
    QuestionOutcome.incorrect =>
      timeSec <= 25 ? TimeBucket.rushedMistake : TimeBucket.slowTrap,
  };
}

/// Estimates percentile using logistic CDF approximation clamped to `[1.2, 99.9]`.
double estimatePercentile({
  required num score,
  required num benchmarkMean,
  required num benchmarkStdDev,
}) {
  final safeStd = math.max(1.0, benchmarkStdDev.toDouble());
  final z = (score - benchmarkMean) / safeStd;
  final cdf = 1.0 / (1.0 + math.exp(-1.702 * z));
  final clamped = (cdf * 100.0).clamp(1.2, 99.9);
  return _roundTo1Decimal(clamped);
}

/// Estimates AIR rank range string using Indian locale comma formatting.
String estimateRankRange({
  required ExamType examType,
  required double percentile,
}) {
  final poolSize = kExamPoolSizes[examType] ?? 1250000;
  final est = math.max(1, (((100.0 - percentile) / 100.0) * poolSize).round());
  if (est <= 1000) {
    return 'AIR ~${formatIndianNumber(est)}';
  }
  final low = math.max(1, (est * 0.9).round());
  final high = (est * 1.12).round();
  return 'AIR ${formatIndianNumber(low)} – ${formatIndianNumber(high)}';
}

/// Formats seconds as `HH:MM:SS` if `>= 3600s`, else `MM:SS`.
String formatDuration(int totalSeconds) {
  final safe = math.max(0, totalSeconds);
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final seconds = safe % 60;

  String pad2(int v) => v.toString().padLeft(2, '0');
  if (hours > 0) {
    return '${pad2(hours)}:${pad2(minutes)}:${pad2(seconds)}';
  }
  return '${pad2(minutes)}:${pad2(seconds)}';
}

/// Computes full `DetailedResultAnalytics` matching Web output identically.
DetailedResultAnalytics computeDetailedAnalytics({
  required MockTest test,
  required Map<String, String?> answers,
  required Map<String, int> timings,
}) {
  num totalScore = 0;
  num maxScore = 0;
  var correctCount = 0;
  var incorrectCount = 0;
  var unattemptedCount = 0;

  final subjectAccum = <SubjectName, _SubjectAccum>{};
  final topicAccum = <String, _TopicAccum>{};
  final difficultyAccum = <Difficulty, _DiffAccum>{
    Difficulty.easy: _DiffAccum(Difficulty.easy),
    Difficulty.medium: _DiffAccum(Difficulty.medium),
    Difficulty.hard: _DiffAccum(Difficulty.hard),
  };
  final timeOutcome = <TimeOutcomeEntry>[];

  for (final q in test.questions) {
    maxScore += q.positiveMarks;
    final outcome = evaluateAnswer(q, answers[q.id]);
    final timeSec = math.max(0, timings[q.id] ?? 0);

    num qDelta = 0;
    if (outcome == QuestionOutcome.correct) {
      qDelta = q.positiveMarks;
      correctCount++;
    } else if (outcome == QuestionOutcome.incorrect) {
      qDelta = -q.negativeMarks;
      incorrectCount++;
    } else {
      unattemptedCount++;
    }
    totalScore += qDelta;

    final sAcc = subjectAccum.putIfAbsent(q.subject, () => _SubjectAccum(q.subject));
    sAcc.score += qDelta;
    sAcc.maxScore += q.positiveMarks;
    sAcc.totalTimeSec += timeSec;
    sAcc.questionCount++;
    if (outcome == QuestionOutcome.correct) sAcc.correct++;
    if (outcome == QuestionOutcome.incorrect) sAcc.incorrect++;
    if (outcome == QuestionOutcome.unattempted) sAcc.unattempted++;

    final topicKey = '${q.subject.value}::${q.topic}';
    final tAcc = topicAccum.putIfAbsent(
      topicKey,
      () => _TopicAccum(q.subject, q.topic),
    );
    if (outcome == QuestionOutcome.correct) tAcc.correct++;
    if (outcome == QuestionOutcome.incorrect) tAcc.incorrect++;
    if (outcome == QuestionOutcome.unattempted) tAcc.unattempted++;

    final dAcc = difficultyAccum[q.difficulty]!;
    if (outcome == QuestionOutcome.correct) dAcc.correct++;
    if (outcome == QuestionOutcome.incorrect) dAcc.incorrect++;
    if (outcome == QuestionOutcome.unattempted) dAcc.unattempted++;

    timeOutcome.add(TimeOutcomeEntry(
      questionId: q.id,
      number: q.number,
      subject: q.subject,
      topic: q.topic,
      timeSec: timeSec,
      outcome: outcome,
      bucket: classifyTimeBucket(outcome, timeSec),
    ));
  }

  final attempted = correctCount + incorrectCount;
  final accuracy = attempted > 0 ? ((correctCount / attempted) * 100).round() : 0;
  final percentage =
      maxScore > 0 ? _roundTo1Decimal((totalScore / maxScore) * 100) : 0.0;
  final percentile = estimatePercentile(
    score: totalScore,
    benchmarkMean: test.benchmarkMean,
    benchmarkStdDev: test.benchmarkStdDev,
  );
  final rankRange = estimateRankRange(
    examType: test.examType,
    percentile: percentile,
  );

  int calcAcc(int c, int inc) {
    final a = c + inc;
    return a > 0 ? ((c / a) * 100).round() : 0;
  }

  final bySubject = subjectAccum.values
      .map((s) => SubjectAnalytics(
            subject: s.subject,
            score: s.score,
            maxScore: s.maxScore,
            correct: s.correct,
            incorrect: s.incorrect,
            unattempted: s.unattempted,
            accuracy: calcAcc(s.correct, s.incorrect),
            avgTimeSec:
                s.questionCount > 0 ? (s.totalTimeSec / s.questionCount).round() : 0,
            totalTimeSec: s.totalTimeSec,
          ))
      .toList();

  final byTopic = topicAccum.values
      .map((t) => TopicAnalytics(
            subject: t.subject,
            topic: t.topic,
            correct: t.correct,
            incorrect: t.incorrect,
            unattempted: t.unattempted,
            accuracy: calcAcc(t.correct, t.incorrect),
          ))
      .toList();

  // Always Easy, Medium, Hard in canonical order
  final byDifficulty = [
    Difficulty.easy,
    Difficulty.medium,
    Difficulty.hard,
  ].map((d) {
    final acc = difficultyAccum[d]!;
    return DifficultyAnalytics(
      difficulty: d,
      correct: acc.correct,
      incorrect: acc.incorrect,
      unattempted: acc.unattempted,
      accuracy: calcAcc(acc.correct, acc.incorrect),
    );
  }).toList();

  return DetailedResultAnalytics(
    score: totalScore,
    maxScore: maxScore,
    percentage: percentage,
    correctCount: correctCount,
    incorrectCount: incorrectCount,
    unattemptedCount: unattemptedCount,
    accuracy: accuracy,
    estimatedPercentile: percentile,
    estimatedRankRange: rankRange,
    bySubject: bySubject,
    byTopic: byTopic,
    byDifficulty: byDifficulty,
    timeOutcome: timeOutcome,
  );
}

class _SubjectAccum {
  _SubjectAccum(this.subject);
  final SubjectName subject;
  num score = 0;
  num maxScore = 0;
  int correct = 0;
  int incorrect = 0;
  int unattempted = 0;
  int totalTimeSec = 0;
  int questionCount = 0;
}

class _TopicAccum {
  _TopicAccum(this.subject, this.topic);
  final SubjectName subject;
  final String topic;
  int correct = 0;
  int incorrect = 0;
  int unattempted = 0;
}

class _DiffAccum {
  _DiffAccum(this.difficulty);
  final Difficulty difficulty;
  int correct = 0;
  int incorrect = 0;
  int unattempted = 0;
}
