import type { ProctorEventRecord, RiskLevel, SeverityLevel, ViolationType } from './types';

export const VIOLATION_RULES: Record<
  ViolationType,
  { severity: SeverityLevel; basePenalty: number; strike: number }
> = {
  FULLSCREEN_EXIT: { severity: 'high', basePenalty: 16, strike: 1 },
  TAB_SWITCH: { severity: 'high', basePenalty: 18, strike: 1 },
  WINDOW_BLUR: { severity: 'medium', basePenalty: 8, strike: 0 },
  COPY_ATTEMPT: { severity: 'medium', basePenalty: 10, strike: 1 },
  CONTEXT_MENU: { severity: 'low', basePenalty: 4, strike: 0 },
  SHORTCUT_BLOCKED: { severity: 'medium', basePenalty: 10, strike: 1 },
  CAMERA_LOST: { severity: 'high', basePenalty: 14, strike: 1 },
  IDLE_ANOMALY: { severity: 'low', basePenalty: 5, strike: 0 },
  AUTO_TERMINATED: { severity: 'critical', basePenalty: 25, strike: 0 },
};

export function computeEventPenalty(e: ProctorEventRecord): number {
  const rule = VIOLATION_RULES[e.type];
  let penalty = rule.basePenalty;
  if ((e.type === 'TAB_SWITCH' || e.type === 'FULLSCREEN_EXIT') && e.durationAwaySec > 10) {
    penalty += Math.min(12, Math.floor(e.durationAwaySec / 10) * 3);
  }
  return penalty;
}

export function countStrikes(events: ProctorEventRecord[]): number {
  return events.reduce((sum, e) => sum + VIOLATION_RULES[e.type].strike, 0);
}

export function computeIntegrityScore(events: ProctorEventRecord[]): number {
  const total = events.reduce((sum, e) => sum + computeEventPenalty(e), 0);
  return Math.max(0, Math.min(100, Math.round(100 - total)));
}

export function computeRiskLevel(score: number): RiskLevel {
  if (score >= 80) return 'low';
  if (score >= 50) return 'moderate';
  return 'high';
}

export function shouldAutoTerminate(
  events: ProctorEventRecord[],
  maxViolationsBeforeAutoSubmit: number,
): boolean {
  return countStrikes(events) >= Math.max(1, maxViolationsBeforeAutoSubmit);
}
