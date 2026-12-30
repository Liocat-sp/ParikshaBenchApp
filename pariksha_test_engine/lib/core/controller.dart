/// Pure headless exam state controller.
/// Zero Flutter UI imports — safe to run directly in `dart test`.
library;

import 'dart:math' as math;

import '../models/analytics_models.dart';
import '../models/enums.dart';
import '../models/proctor_models.dart';
import '../models/test_models.dart';
import 'languages.dart';
import 'proctoring.dart';
import 'scoring.dart';

class ExamState {
  const ExamState({
    required this.attemptId,
    required this.currentIdx,
    required this.remainingSec,
    required this.language,
    required this.answers,
    required this.statuses,
    required this.timings,
    required this.events,
    required this.isSubmitted,
    this.submitStatus,
  });

  final String attemptId;
  final int currentIdx;
  final int remainingSec;
  final String language;
  final Map<String, String?> answers;
  final Map<String, QuestionStatus> statuses;
  final Map<String, int> timings;
  final List<ProctorEventRecord> events;
  final bool isSubmitted;
  final AttemptStatus? submitStatus;

  int get answeredCount => statuses.values
      .where((s) =>
          s == QuestionStatus.answered || s == QuestionStatus.answeredMarked)
      .length;

  int get markedCount => statuses.values
      .where((s) =>
          s == QuestionStatus.marked || s == QuestionStatus.answeredMarked)
      .length;

  int get notAnsweredCount =>
      statuses.values.where((s) => s == QuestionStatus.notAnswered).length;

  int get notVisitedCount =>
      statuses.values.where((s) => s == QuestionStatus.notVisited).length;

  ExamState copyWith({
    int? currentIdx,
    int? remainingSec,
    String? language,
    Map<String, String?>? answers,
    Map<String, QuestionStatus>? statuses,
    Map<String, int>? timings,
    List<ProctorEventRecord>? events,
    bool? isSubmitted,
    AttemptStatus? submitStatus,
  }) {
    return ExamState(
      attemptId: attemptId,
      currentIdx: currentIdx ?? this.currentIdx,
      remainingSec: remainingSec ?? this.remainingSec,
      language: language ?? this.language,
      answers: answers ?? this.answers,
      statuses: statuses ?? this.statuses,
      timings: timings ?? this.timings,
      events: events ?? this.events,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      submitStatus: submitStatus ?? this.submitStatus,
    );
  }
}

class ExamController {
  ExamController({
    required this.test,
    required this.userId,
    required this.candidateName,
    String? attemptId,
    String initialLanguage = 'en',
  })  : attemptId = (attemptId != null && attemptId.trim().isNotEmpty)
            ? attemptId.trim()
            : 'att_${DateTime.now().toUtc().millisecondsSinceEpoch}',
        _state = _buildInitialState(
          test: test,
          attemptId: (attemptId != null && attemptId.trim().isNotEmpty)
              ? attemptId.trim()
              : 'att_${DateTime.now().toUtc().millisecondsSinceEpoch}',
          initialLanguage: isSupportedLanguage(initialLanguage)
              ? initialLanguage
              : 'en',
        );

  final MockTest test;
  final String userId;
  final String candidateName;
  final String attemptId;

  ExamState _state;
  ExamState get state => _state;

  static ExamState _buildInitialState({
    required MockTest test,
    required String attemptId,
    required String initialLanguage,
  }) {
    final answers = <String, String?>{};
    final statuses = <String, QuestionStatus>{};
    final timings = <String, int>{};

    for (var i = 0; i < test.questions.length; i++) {
      final q = test.questions[i];
      answers[q.id] = null;
      statuses[q.id] =
          i == 0 ? QuestionStatus.notAnswered : QuestionStatus.notVisited;
      timings[q.id] = 0;
    }

    return ExamState(
      attemptId: attemptId,
      currentIdx: 0,
      remainingSec: math.max(1, test.durationSec),
      language: initialLanguage,
      answers: answers,
      statuses: statuses,
      timings: timings,
      events: const [],
      isSubmitted: false,
    );
  }

  Question get currentQuestion => test.questions[_state.currentIdx];

  int get elapsedSec =>
      math.max(0, math.max(1, test.durationSec) - _state.remainingSec);

  void setLanguage(String code) {
    if (_state.isSubmitted) return;
    if (!isSupportedLanguage(code)) return;
    _state = _state.copyWith(language: code);
  }

  /// Navigates to [idx] and transitions target from `not_visited` -> `not_answered`.
  void navigate(int idx) {
    if (_state.isSubmitted) return;
    if (idx < 0 || idx >= test.questions.length) return;
    final targetId = test.questions[idx].id;
    final nextStatuses = Map<String, QuestionStatus>.from(_state.statuses);
    if (nextStatuses[targetId] == QuestionStatus.notVisited) {
      nextStatuses[targetId] = QuestionStatus.notAnswered;
    }
    _state = _state.copyWith(currentIdx: idx, statuses: nextStatuses);
  }

  /// Saves [value] for [questionId] with exact 4-way status transition table.
  void saveAnswer(
    String questionId,
    String? value, {
    bool markForReview = false,
  }) {
    if (_state.isSubmitted) return;
    if (!_state.answers.containsKey(questionId)) return;

    final trimmed = (value ?? '').trim();
    final hasValue = trimmed.isNotEmpty;

    final nextStatus = switch ((hasValue, markForReview)) {
      (true, false) => QuestionStatus.answered,
      (true, true) => QuestionStatus.answeredMarked,
      (false, false) => QuestionStatus.notAnswered,
      (false, true) => QuestionStatus.marked,
    };

    final nextAnswers = Map<String, String?>.from(_state.answers);
    nextAnswers[questionId] = hasValue ? trimmed : null;

    final nextStatuses = Map<String, QuestionStatus>.from(_state.statuses);
    nextStatuses[questionId] = nextStatus;

    _state = _state.copyWith(answers: nextAnswers, statuses: nextStatuses);
  }

  /// Clears the answer for [questionId] and sets status to `not_answered`.
  void clearAnswer(String questionId) {
    if (_state.isSubmitted) return;
    if (!_state.answers.containsKey(questionId)) return;

    final nextAnswers = Map<String, String?>.from(_state.answers);
    nextAnswers[questionId] = null;

    final nextStatuses = Map<String, QuestionStatus>.from(_state.statuses);
    nextStatuses[questionId] = QuestionStatus.notAnswered;

    _state = _state.copyWith(answers: nextAnswers, statuses: nextStatuses);
  }

  /// Decrements timer (floor 0) and increments `timings[currentQuestionId]`.
  /// Returns `true` when timer hits `0` and auto-submits as `completed`.
  bool tickTimer() {
    if (_state.isSubmitted) return false;
    final nextRemaining = math.max(0, _state.remainingSec - 1);
    final qId = currentQuestion.id;
    final nextTimings = Map<String, int>.from(_state.timings);
    nextTimings[qId] = (nextTimings[qId] ?? 0) + 1;

    _state = _state.copyWith(
      remainingSec: nextRemaining,
      timings: nextTimings,
    );

    if (nextRemaining == 0) {
      _state = _state.copyWith(
        isSubmitted: true,
        submitStatus: AttemptStatus.completed,
      );
      return true;
    }
    return false;
  }

  /// Logs a proctoring event and returns the appended record(s) plus whether
  /// auto-termination was triggered.
  ({
    ProctorEventRecord event,
    ProctorEventRecord? terminationEvent,
    bool autoTerminated,
  }) recordViolation({
    required ViolationType type,
    required String detail,
    int durationAwaySec = 0,
    DateTime? timestamp,
  }) {
    if (_state.isSubmitted) {
      final noop = createProctorEvent(
        attemptId: attemptId,
        userId: userId,
        type: type,
        questionNumber: currentQuestion.number,
        elapsedSec: elapsedSec,
        durationAwaySec: durationAwaySec,
        detail: detail,
        timestamp: timestamp,
      );
      return (event: noop, terminationEvent: null, autoTerminated: false);
    }

    final event = createProctorEvent(
      attemptId: attemptId,
      userId: userId,
      type: type,
      questionNumber: currentQuestion.number,
      elapsedSec: elapsedSec,
      durationAwaySec: durationAwaySec,
      detail: detail,
      timestamp: timestamp,
    );

    final nextEvents = <ProctorEventRecord>[..._state.events, event];
    ProctorEventRecord? terminationEvent;
    var autoTerminated = false;

    if (shouldAutoTerminate(nextEvents, test.maxViolationsBeforeAutoSubmit)) {
      terminationEvent = createProctorEvent(
        attemptId: attemptId,
        userId: userId,
        type: ViolationType.autoTerminated,
        questionNumber: currentQuestion.number,
        elapsedSec: elapsedSec,
        detail:
            'Attempt auto-terminated after reaching ${test.maxViolationsBeforeAutoSubmit} strike(s).',
        timestamp: timestamp,
      );
      nextEvents.add(terminationEvent);
      autoTerminated = true;
    }

    _state = _state.copyWith(
      events: nextEvents,
      isSubmitted: autoTerminated ? true : _state.isSubmitted,
      submitStatus:
          autoTerminated ? AttemptStatus.autoTerminated : _state.submitStatus,
    );

    return (
      event: event,
      terminationEvent: terminationEvent,
      autoTerminated: autoTerminated,
    );
  }

  /// Finalizes attempt and produces the exact `EngineSubmitPayload`.
  EngineSubmitPayload submit({
    AttemptStatus? status,
    DateTime? submittedAt,
  }) {
    final finalStatus =
        _state.submitStatus ?? status ?? AttemptStatus.completed;
    _state = _state.copyWith(isSubmitted: true, submitStatus: finalStatus);

    final timeTaken =
        math.max(1, math.max(1, test.durationSec) - _state.remainingSec);
    final analytics = computeDetailedAnalytics(
      test: test,
      answers: _state.answers,
      timings: _state.timings,
    );
    final integrityScore = computeIntegrityScore(_state.events);
    final riskLevel = computeRiskLevel(integrityScore);

    return EngineSubmitPayload(
      attemptId: attemptId,
      testId: test.id,
      userId: userId,
      candidateName: candidateName,
      status: finalStatus,
      language: _state.language,
      answers: Map<String, String?>.from(_state.answers),
      timings: Map<String, int>.from(_state.timings),
      events: List<ProctorEventRecord>.from(_state.events),
      timeTakenSec: timeTaken,
      analytics: analytics,
      integrityScore: integrityScore,
      riskLevel: riskLevel,
      submittedAtIso: (submittedAt ?? DateTime.now()).toUtc().toIso8601String(),
    );
  }

  /// Lightweight progress snapshot emitted via `onProgress`.
  Map<String, dynamic> buildProgressSnapshot() => {
        'attemptId': attemptId,
        'testId': test.id,
        'currentIdx': _state.currentIdx,
        'questionNumber': currentQuestion.number,
        'remainingSec': _state.remainingSec,
        'answeredCount': _state.answeredCount,
        'markedCount': _state.markedCount,
        'notAnsweredCount': _state.notAnsweredCount,
        'notVisitedCount': _state.notVisitedCount,
        'language': _state.language,
        'integrityScore': computeIntegrityScore(_state.events),
        'strikes': countTotalStrikes(_state.events),
      };
}
