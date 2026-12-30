import 'package:pariksha_test_engine/core/proctoring.dart';
import 'package:pariksha_test_engine/models/enums.dart';
import 'package:test/test.dart';

void main() {
  test('violation table weights and strikes match spec v1.0.0', () {
    expect(kViolationRules[ViolationType.fullscreenExit]!.basePenalty, 16);
    expect(kViolationRules[ViolationType.fullscreenExit]!.strike, 1);
    expect(kViolationRules[ViolationType.tabSwitch]!.basePenalty, 18);
    expect(kViolationRules[ViolationType.tabSwitch]!.strike, 1);
    expect(kViolationRules[ViolationType.windowBlur]!.basePenalty, 8);
    expect(kViolationRules[ViolationType.windowBlur]!.strike, 0);
    expect(kViolationRules[ViolationType.copyAttempt]!.basePenalty, 10);
    expect(kViolationRules[ViolationType.copyAttempt]!.strike, 1);
    expect(kViolationRules[ViolationType.contextMenu]!.basePenalty, 4);
    expect(kViolationRules[ViolationType.contextMenu]!.strike, 0);
    expect(kViolationRules[ViolationType.shortcutBlocked]!.basePenalty, 10);
    expect(kViolationRules[ViolationType.shortcutBlocked]!.strike, 1);
    expect(kViolationRules[ViolationType.cameraLost]!.basePenalty, 14);
    expect(kViolationRules[ViolationType.cameraLost]!.strike, 1);
    expect(kViolationRules[ViolationType.idleAnomaly]!.basePenalty, 5);
    expect(kViolationRules[ViolationType.idleAnomaly]!.strike, 0);
    expect(kViolationRules[ViolationType.autoTerminated]!.basePenalty, 25);
    expect(kViolationRules[ViolationType.autoTerminated]!.strike, 0);
  });

  test('absence scaling applies only to TAB_SWITCH and FULLSCREEN_EXIT > 10s', () {
    final tabShort = createProctorEvent(
      attemptId: 'a1',
      userId: 'u1',
      type: ViolationType.tabSwitch,
      questionNumber: 1,
      elapsedSec: 20,
      durationAwaySec: 10,
      detail: 'short',
    );
    expect(computeEventPenalty(tabShort), 18);

    final tabLong = createProctorEvent(
      attemptId: 'a1',
      userId: 'u1',
      type: ViolationType.tabSwitch,
      questionNumber: 1,
      elapsedSec: 40,
      durationAwaySec: 25,
      detail: 'long',
    );
    // base 18 + floor(25/10)*3 = 18 + 6 = 24
    expect(computeEventPenalty(tabLong), 24);

    final tabVeryLong = createProctorEvent(
      attemptId: 'a1',
      userId: 'u1',
      type: ViolationType.fullscreenExit,
      questionNumber: 2,
      elapsedSec: 120,
      durationAwaySec: 90,
      detail: 'very long',
    );
    // capped extra penalty = 12 => 16 + 12 = 28
    expect(computeEventPenalty(tabVeryLong), 28);

    final blurLong = createProctorEvent(
      attemptId: 'a1',
      userId: 'u1',
      type: ViolationType.windowBlur,
      questionNumber: 1,
      elapsedSec: 40,
      durationAwaySec: 50,
      detail: 'blur',
    );
    expect(computeEventPenalty(blurLong), 8);
  });

  test('risk tiers and auto-termination thresholds', () {
    expect(computeRiskLevel(80), RiskLevel.low);
    expect(computeRiskLevel(79), RiskLevel.moderate);
    expect(computeRiskLevel(50), RiskLevel.moderate);
    expect(computeRiskLevel(49), RiskLevel.high);

    final events = List.generate(
      3,
      (i) => createProctorEvent(
        attemptId: 'a1',
        userId: 'u1',
        type: ViolationType.copyAttempt,
        questionNumber: i + 1,
        elapsedSec: 10 * (i + 1),
        detail: 'copy',
      ),
    );
    expect(countTotalStrikes(events), 3);
    expect(computeIntegrityScore(events), 70);
    expect(shouldAutoTerminate(events, 3), isTrue);
    expect(shouldAutoTerminate(events, 4), isFalse);
  });
}
