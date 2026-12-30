import 'enums.dart';
import 'proctor_models.dart';

class SubjectAnalytics {
  const SubjectAnalytics({
    required this.subject,
    required this.score,
    required this.maxScore,
    required this.correct,
    required this.incorrect,
    required this.unattempted,
    required this.accuracy,
    required this.avgTimeSec,
    required this.totalTimeSec,
  });

  final SubjectName subject;
  final num score;
  final num maxScore;
  final int correct;
  final int incorrect;
  final int unattempted;
  final int accuracy;
  final int avgTimeSec;
  final int totalTimeSec;

  factory SubjectAnalytics.fromJson(Map<String, dynamic> json) =>
      SubjectAnalytics(
        subject: SubjectName.fromValue(json['subject'] as String?),
        score: json['score'] as num? ?? 0,
        maxScore: json['maxScore'] as num? ?? 0,
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        incorrect: (json['incorrect'] as num?)?.toInt() ?? 0,
        unattempted: (json['unattempted'] as num?)?.toInt() ?? 0,
        accuracy: (json['accuracy'] as num?)?.toInt() ?? 0,
        avgTimeSec: (json['avgTimeSec'] as num?)?.toInt() ?? 0,
        totalTimeSec: (json['totalTimeSec'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'subject': subject.value,
        'score': score,
        'maxScore': maxScore,
        'correct': correct,
        'incorrect': incorrect,
        'unattempted': unattempted,
        'accuracy': accuracy,
        'avgTimeSec': avgTimeSec,
        'totalTimeSec': totalTimeSec,
      };
}

class TopicAnalytics {
  const TopicAnalytics({
    required this.subject,
    required this.topic,
    required this.correct,
    required this.incorrect,
    required this.unattempted,
    required this.accuracy,
  });

  final SubjectName subject;
  final String topic;
  final int correct;
  final int incorrect;
  final int unattempted;
  final int accuracy;

  factory TopicAnalytics.fromJson(Map<String, dynamic> json) => TopicAnalytics(
        subject: SubjectName.fromValue(json['subject'] as String?),
        topic: json['topic'] as String? ?? 'General',
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        incorrect: (json['incorrect'] as num?)?.toInt() ?? 0,
        unattempted: (json['unattempted'] as num?)?.toInt() ?? 0,
        accuracy: (json['accuracy'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'subject': subject.value,
        'topic': topic,
        'correct': correct,
        'incorrect': incorrect,
        'unattempted': unattempted,
        'accuracy': accuracy,
      };
}

class DifficultyAnalytics {
  const DifficultyAnalytics({
    required this.difficulty,
    required this.correct,
    required this.incorrect,
    required this.unattempted,
    required this.accuracy,
  });

  final Difficulty difficulty;
  final int correct;
  final int incorrect;
  final int unattempted;
  final int accuracy;

  factory DifficultyAnalytics.fromJson(Map<String, dynamic> json) =>
      DifficultyAnalytics(
        difficulty: Difficulty.fromValue(json['difficulty'] as String?),
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        incorrect: (json['incorrect'] as num?)?.toInt() ?? 0,
        unattempted: (json['unattempted'] as num?)?.toInt() ?? 0,
        accuracy: (json['accuracy'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'difficulty': difficulty.value,
        'correct': correct,
        'incorrect': incorrect,
        'unattempted': unattempted,
        'accuracy': accuracy,
      };
}

class TimeOutcomeEntry {
  const TimeOutcomeEntry({
    required this.questionId,
    required this.number,
    required this.subject,
    required this.topic,
    required this.timeSec,
    required this.outcome,
    required this.bucket,
  });

  final String questionId;
  final int number;
  final SubjectName subject;
  final String topic;
  final int timeSec;
  final QuestionOutcome outcome;
  final TimeBucket bucket;

  factory TimeOutcomeEntry.fromJson(Map<String, dynamic> json) =>
      TimeOutcomeEntry(
        questionId: json['questionId'] as String? ?? '',
        number: (json['number'] as num?)?.toInt() ?? 1,
        subject: SubjectName.fromValue(json['subject'] as String?),
        topic: json['topic'] as String? ?? 'General',
        timeSec: (json['timeSec'] as num?)?.toInt() ?? 0,
        outcome: QuestionOutcome.fromValue(json['outcome'] as String?),
        bucket: TimeBucket.fromValue(json['bucket'] as String?),
      );

  Map<String, dynamic> toJson() => {
        'questionId': questionId,
        'number': number,
        'subject': subject.value,
        'topic': topic,
        'timeSec': timeSec,
        'outcome': outcome.value,
        'bucket': bucket.value,
      };
}

class DetailedResultAnalytics {
  const DetailedResultAnalytics({
    required this.score,
    required this.maxScore,
    required this.percentage,
    required this.correctCount,
    required this.incorrectCount,
    required this.unattemptedCount,
    required this.accuracy,
    required this.estimatedPercentile,
    required this.estimatedRankRange,
    required this.bySubject,
    required this.byTopic,
    required this.byDifficulty,
    required this.timeOutcome,
  });

  final num score;
  final num maxScore;
  final double percentage;
  final int correctCount;
  final int incorrectCount;
  final int unattemptedCount;
  final int accuracy;
  final double estimatedPercentile;
  final String estimatedRankRange;
  final List<SubjectAnalytics> bySubject;
  final List<TopicAnalytics> byTopic;
  final List<DifficultyAnalytics> byDifficulty;
  final List<TimeOutcomeEntry> timeOutcome;

  factory DetailedResultAnalytics.fromJson(Map<String, dynamic> json) =>
      DetailedResultAnalytics(
        score: json['score'] as num? ?? 0,
        maxScore: json['maxScore'] as num? ?? 0,
        percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
        correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
        incorrectCount: (json['incorrectCount'] as num?)?.toInt() ?? 0,
        unattemptedCount: (json['unattemptedCount'] as num?)?.toInt() ?? 0,
        accuracy: (json['accuracy'] as num?)?.toInt() ?? 0,
        estimatedPercentile:
            (json['estimatedPercentile'] as num?)?.toDouble() ?? 1.2,
        estimatedRankRange: json['estimatedRankRange'] as String? ?? 'AIR ~1',
        bySubject: (json['bySubject'] as List<dynamic>? ?? [])
            .map((e) => SubjectAnalytics.fromJson(e as Map<String, dynamic>))
            .toList(),
        byTopic: (json['byTopic'] as List<dynamic>? ?? [])
            .map((e) => TopicAnalytics.fromJson(e as Map<String, dynamic>))
            .toList(),
        byDifficulty: (json['byDifficulty'] as List<dynamic>? ?? [])
            .map((e) => DifficultyAnalytics.fromJson(e as Map<String, dynamic>))
            .toList(),
        timeOutcome: (json['timeOutcome'] as List<dynamic>? ?? [])
            .map((e) => TimeOutcomeEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'score': score,
        'maxScore': maxScore,
        'percentage': percentage,
        'correctCount': correctCount,
        'incorrectCount': incorrectCount,
        'unattemptedCount': unattemptedCount,
        'accuracy': accuracy,
        'estimatedPercentile': estimatedPercentile,
        'estimatedRankRange': estimatedRankRange,
        'bySubject': bySubject.map((e) => e.toJson()).toList(),
        'byTopic': byTopic.map((e) => e.toJson()).toList(),
        'byDifficulty': byDifficulty.map((e) => e.toJson()).toList(),
        'timeOutcome': timeOutcome.map((e) => e.toJson()).toList(),
      };
}

class EngineSubmitPayload {
  const EngineSubmitPayload({
    required this.attemptId,
    required this.testId,
    required this.userId,
    required this.candidateName,
    required this.status,
    required this.language,
    required this.answers,
    required this.timings,
    required this.events,
    required this.timeTakenSec,
    required this.analytics,
    required this.integrityScore,
    required this.riskLevel,
    required this.submittedAtIso,
  });

  final String attemptId;
  final String testId;
  final String userId;
  final String candidateName;
  final AttemptStatus status;
  final String language;
  final Map<String, String?> answers;
  final Map<String, int> timings;
  final List<ProctorEventRecord> events;
  final int timeTakenSec;
  final DetailedResultAnalytics analytics;
  final int integrityScore;
  final RiskLevel riskLevel;
  final String submittedAtIso;

  factory EngineSubmitPayload.fromJson(Map<String, dynamic> json) =>
      EngineSubmitPayload(
        attemptId: json['attemptId'] as String? ?? '',
        testId: json['testId'] as String? ?? '',
        userId: json['userId'] as String? ?? '',
        candidateName: json['candidateName'] as String? ?? '',
        status: AttemptStatus.fromValue(json['status'] as String?),
        language: json['language'] as String? ?? 'en',
        answers: (json['answers'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, v?.toString())),
        timings: (json['timings'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0)),
        events: (json['events'] as List<dynamic>? ?? [])
            .map((e) => ProctorEventRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
        timeTakenSec: (json['timeTakenSec'] as num?)?.toInt() ?? 1,
        analytics: DetailedResultAnalytics.fromJson(
            json['analytics'] as Map<String, dynamic>? ?? {}),
        integrityScore: (json['integrityScore'] as num?)?.toInt() ?? 100,
        riskLevel: RiskLevel.fromValue(json['riskLevel'] as String?),
        submittedAtIso: json['submittedAtIso'] as String? ??
            DateTime.now().toUtc().toIso8601String(),
      );

  Map<String, dynamic> toJson() => {
        'attemptId': attemptId,
        'testId': testId,
        'userId': userId,
        'candidateName': candidateName,
        'status': status.value,
        'language': language,
        'answers': answers,
        'timings': timings,
        'events': events.map((e) => e.toJson()).toList(),
        'timeTakenSec': timeTakenSec,
        'analytics': analytics.toJson(),
        'integrityScore': integrityScore,
        'riskLevel': riskLevel.value,
        'submittedAtIso': submittedAtIso,
      };
}
