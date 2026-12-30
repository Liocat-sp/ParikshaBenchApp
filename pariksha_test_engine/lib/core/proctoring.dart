/// Violation weights, integrity score, risk tiers, and strike auto-termination.
/// Pure Dart — zero Flutter UI imports.
library;

import 'dart:math' as math;

import '../models/enums.dart';
import '../models/proctor_models.dart';

class ViolationRule {
  const ViolationRule({
    required this.severity,
    required this.basePenalty,
    required this.strike,
  });

  final SeverityLevel severity;
  final int basePenalty;
  final int strike;
}

/// Exact penalty & strike table from `TEST_ENGINE_FLUTTER_HANDOFF.md` v1.0.0.
const Map<ViolationType, ViolationRule> kViolationRules = {
  ViolationType.fullscreenExit:
      ViolationRule(severity: SeverityLevel.high, basePenalty: 16, strike: 1),
  ViolationType.tabSwitch:
      ViolationRule(severity: SeverityLevel.high, basePenalty: 18, strike: 1),
  ViolationType.windowBlur:
      ViolationRule(severity: SeverityLevel.medium, basePenalty: 8, strike: 0),
  ViolationType.copyAttempt:
      ViolationRule(severity: SeverityLevel.medium, basePenalty: 10, strike: 1),
  ViolationType.contextMenu:
      ViolationRule(severity: SeverityLevel.low, basePenalty: 4, strike: 0),
  ViolationType.shortcutBlocked:
      ViolationRule(severity: SeverityLevel.medium, basePenalty: 10, strike: 1),
  ViolationType.cameraLost:
      ViolationRule(severity: SeverityLevel.high, basePenalty: 14, strike: 1),
  ViolationType.idleAnomaly:
      ViolationRule(severity: SeverityLevel.low, basePenalty: 5, strike: 0),
  ViolationType.autoTerminated:
      ViolationRule(severity: SeverityLevel.critical, basePenalty: 25, strike: 0),
};

/// Inactivity threshold in seconds before logging `IDLE_ANOMALY`.
const int kIdleAnomalyThresholdSec = 90;

/// Computes penalty for a single event including absence scaling.
int computeEventPenalty(ProctorEventRecord event) {
  final rule = kViolationRules[event.type]!;
  var penalty = rule.basePenalty;
  if ((event.type == ViolationType.tabSwitch ||
          event.type == ViolationType.fullscreenExit) &&
      event.durationAwaySec > 10) {
    penalty += math.min(12, (event.durationAwaySec ~/ 10) * 3);
  }
  return penalty;
}

/// Total strikes accumulated across [events].
int countTotalStrikes(List<ProctorEventRecord> events) {
  var strikes = 0;
  for (final e in events) {
    strikes += kViolationRules[e.type]?.strike ?? 0;
  }
  return strikes;
}

/// `integrityScore = clamp(round(100 - sum(penalties)), 0, 100)`.
int computeIntegrityScore(List<ProctorEventRecord> events) {
  var totalPenalty = 0;
  for (final e in events) {
    totalPenalty += computeEventPenalty(e);
  }
  return (100 - totalPenalty).clamp(0, 100);
}

/// `riskLevel`: `>= 80` low, `>= 50` moderate, `< 50` high.
RiskLevel computeRiskLevel(int integrityScore) {
  if (integrityScore >= 80) return RiskLevel.low;
  if (integrityScore >= 50) return RiskLevel.moderate;
  return RiskLevel.high;
}

/// `shouldAutoTerminate`: `sum(strikes) >= max(1, maxViolationsBeforeAutoSubmit)`.
bool shouldAutoTerminate(
  List<ProctorEventRecord> events,
  int maxViolationsBeforeAutoSubmit,
) {
  final threshold = math.max(1, maxViolationsBeforeAutoSubmit);
  return countTotalStrikes(events) >= threshold;
}

class ProctorSummary {
  const ProctorSummary({
    required this.integrityScore,
    required this.riskLevel,
    required this.totalStrikes,
    required this.shouldAutoTerminate,
  });

  final int integrityScore;
  final RiskLevel riskLevel;
  final int totalStrikes;
  final bool shouldAutoTerminate;
}

ProctorSummary summarizeProctoring(
  List<ProctorEventRecord> events,
  int maxViolationsBeforeAutoSubmit,
) {
  final score = computeIntegrityScore(events);
  final strikes = countTotalStrikes(events);
  final threshold = math.max(1, maxViolationsBeforeAutoSubmit);
  return ProctorSummary(
    integrityScore: score,
    riskLevel: computeRiskLevel(score),
    totalStrikes: strikes,
    shouldAutoTerminate: strikes >= threshold,
  );
}

/// Builds a normalized `ProctorEventRecord` using canonical severity & timestamp.
ProctorEventRecord createProctorEvent({
  required String attemptId,
  required String userId,
  required ViolationType type,
  required int questionNumber,
  required int elapsedSec,
  int durationAwaySec = 0,
  required String detail,
  String? eventId,
  DateTime? timestamp,
}) {
  final now = (timestamp ?? DateTime.now()).toUtc();
  final rule = kViolationRules[type]!;
  return ProctorEventRecord(
    eventId: eventId ?? 'ev_${now.microsecondsSinceEpoch}',
    attemptId: attemptId,
    userId: userId,
    type: type,
    severity: rule.severity,
    questionNumber: questionNumber,
    elapsedSec: math.max(0, elapsedSec),
    durationAwaySec: math.max(0, durationAwaySec),
    detail: detail,
    timestampIso: now.toIso8601String(),
  );
}
