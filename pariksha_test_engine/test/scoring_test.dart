import 'package:pariksha_test_engine/core/scoring.dart';
import 'package:pariksha_test_engine/models/enums.dart';
import 'package:pariksha_test_engine/models/test_models.dart';
import 'package:test/test.dart';

void main() {
  final sampleTest = MockTest(
    id: 't_score',
    title: 'Scoring Parity Test',
    examType: ExamType.jeeMain,
    durationSec: 1800,
    benchmarkMean: 4,
    benchmarkStdDev: 4,
    questions: const [
      Question(
        id: 'q1',
        number: 1,
        subject: SubjectName.physics,
        topic: 'Kinematics',
        difficulty: Difficulty.easy,
        type: QuestionType.mcq,
        positiveMarks: 4,
        negativeMarks: 1,
        text: {'en': 'Q1'},
        options: [
          QuestionOption(id: 'A', text: {'en': '1'}),
          QuestionOption(id: 'B', text: {'en': '2'}),
        ],
        correctAnswer: 'A',
      ),
      Question(
        id: 'q2',
        number: 2,
        subject: SubjectName.chemistry,
        topic: 'Equilibrium',
        difficulty: Difficulty.medium,
        type: QuestionType.numerical,
        positiveMarks: 4,
        negativeMarks: 0,
        text: {'en': 'Q2'},
        correctAnswer: '3.14',
        numericTolerance: 0.01,
      ),
      Question(
        id: 'q3',
        number: 3,
        subject: SubjectName.mathematics,
        topic: 'Calculus',
        difficulty: Difficulty.hard,
        type: QuestionType.mcq,
        positiveMarks: 4,
        negativeMarks: 1,
        text: {'en': 'Q3'},
        options: [
          QuestionOption(id: 'A', text: {'en': 'x'}),
          QuestionOption(id: 'B', text: {'en': 'y'}),
        ],
        correctAnswer: 'B',
      ),
    ],
  );

  group('evaluateAnswer', () {
    test('handles empty/whitespace as unattempted', () {
      expect(evaluateAnswer(sampleTest.questions[0], null),
          QuestionOutcome.unattempted);
      expect(evaluateAnswer(sampleTest.questions[0], '   '),
          QuestionOutcome.unattempted);
    });

    test('MCQ comparison is case-insensitive and trimmed', () {
      expect(evaluateAnswer(sampleTest.questions[0], ' a '),
          QuestionOutcome.correct);
      expect(evaluateAnswer(sampleTest.questions[0], 'b'),
          QuestionOutcome.incorrect);
    });

    test('NUMERICAL respects tolerance and rejects non-finite strings', () {
      expect(evaluateAnswer(sampleTest.questions[1], '3.149'),
          QuestionOutcome.correct);
      expect(evaluateAnswer(sampleTest.questions[1], '3.16'),
          QuestionOutcome.incorrect);
      expect(evaluateAnswer(sampleTest.questions[1], 'NaN'),
          QuestionOutcome.incorrect);
      expect(evaluateAnswer(sampleTest.questions[1], 'Infinity'),
          QuestionOutcome.incorrect);
    });
  });

  group('percentile, rank range, time buckets, duration', () {
    test('logistic percentile clamps to [1.2, 99.9]', () {
      expect(
        estimatePercentile(score: 4, benchmarkMean: 4, benchmarkStdDev: 4),
        50.0,
      );
      expect(
        estimatePercentile(score: 1000, benchmarkMean: 4, benchmarkStdDev: 4),
        99.9,
      );
      expect(
        estimatePercentile(score: -1000, benchmarkMean: 4, benchmarkStdDev: 4),
        1.2,
      );
    });

    test('Indian locale comma formatting works accurately', () {
      expect(formatIndianNumber(999), '999');
      expect(formatIndianNumber(12500), '12,500');
      expect(formatIndianNumber(1250000), '12,50,000');
      expect(formatIndianNumber(2200000), '22,00,000');
    });

    test('rank range formats <= 1000 with tilde and > 1000 with range', () {
      final top = estimateRankRange(examType: ExamType.jeeAdv, percentile: 99.9);
      expect(top, 'AIR ~190');

      final mid =
          estimateRankRange(examType: ExamType.neetUg, percentile: 50.0);
      expect(mid, 'AIR 9,90,000 – 12,32,000');
    });

    test('time outcome buckets match spec thresholds', () {
      expect(classifyTimeBucket(QuestionOutcome.unattempted, 10),
          TimeBucket.skipped);
      expect(classifyTimeBucket(QuestionOutcome.correct, 150),
          TimeBucket.idealSolve);
      expect(classifyTimeBucket(QuestionOutcome.correct, 151),
          TimeBucket.slowCorrect);
      expect(classifyTimeBucket(QuestionOutcome.incorrect, 25),
          TimeBucket.rushedMistake);
      expect(classifyTimeBucket(QuestionOutcome.incorrect, 26),
          TimeBucket.slowTrap);
    });

    test('formatDuration outputs MM:SS below 1h and HH:MM:SS at/above 1h', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(125), '02:05');
      expect(formatDuration(3600), '01:00:00');
      expect(formatDuration(3723), '01:02:03');
    });
  });

  test('computeDetailedAnalytics produces exact totals and difficulty order', () {
    final analytics = computeDetailedAnalytics(
      test: sampleTest,
      answers: {'q1': 'A', 'q2': '3.14', 'q3': 'A'},
      timings: {'q1': 40, 'q2': 160, 'q3': 20},
    );

    expect(analytics.score, 7); // 4 + 4 - 1
    expect(analytics.maxScore, 12);
    expect(analytics.percentage, 58.3);
    expect(analytics.correctCount, 2);
    expect(analytics.incorrectCount, 1);
    expect(analytics.unattemptedCount, 0);
    expect(analytics.accuracy, 67);
    expect(
      analytics.byDifficulty.map((d) => d.difficulty).toList(),
      [Difficulty.easy, Difficulty.medium, Difficulty.hard],
    );
    expect(analytics.timeOutcome[0].bucket, TimeBucket.idealSolve);
    expect(analytics.timeOutcome[1].bucket, TimeBucket.slowCorrect);
    expect(analytics.timeOutcome[2].bucket, TimeBucket.rushedMistake);
  });
}
