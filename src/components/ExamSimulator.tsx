import React, { useEffect, useMemo, useState } from 'react';
import {
  Check,
  Copy,
  Delete,
  LayoutGrid,
  RotateCcw,
  ShieldAlert,
  Smartphone,
  Tablet,
  X,
} from 'lucide-react';
import type {
  AttemptStatus,
  EngineSubmitPayload,
  ProctorEventRecord,
  QuestionStatus,
  ViolationType,
} from '../engine/types';
import { DEMO_MOCK_TEST } from '../engine/sampleData';
import { isRtlLanguage, resolveLocalizedText } from '../engine/languages';
import { computeDetailedAnalytics, formatDuration } from '../engine/scoring';
import {
  computeIntegrityScore,
  computeRiskLevel,
  countStrikes,
  shouldAutoTerminate,
  VIOLATION_RULES,
} from '../engine/proctoring';
import { MathText } from './MathText';
import { DiagramRenderer } from './DiagramRenderer';

const NUM_RE = /^-?[0-9]*\.?[0-9]*$/;

function paletteShapeClass(status: QuestionStatus, isActive: boolean): string {
  const ring = isActive ? 'ring-2 ring-[#1D4ED8] ring-offset-1' : '';
  switch (status) {
    case 'answered':
      return `bg-[#047857] text-white rounded-t-[14px] rounded-b-[4px] ${ring}`;
    case 'not_answered':
      return `bg-[#B91C1C] text-white rounded-t-[4px] rounded-b-[14px] ${ring}`;
    case 'not_visited':
      return `bg-[#EEF1F5] text-[#142033] border border-[#DFE3EA] rounded-[6px] ${ring}`;
    case 'marked':
      return `bg-[#6D28D9] text-white rounded-full ${ring}`;
    case 'answered_marked':
      return `bg-[#6D28D9] text-white rounded-full border-[3px] border-[#047857] ${ring}`;
  }
}

export const ExamSimulator: React.FC = () => {
  const test = DEMO_MOCK_TEST;
  const [viewport, setViewport] = useState<'tablet' | 'phone'>('tablet');
  const [lang, setLang] = useState<'en' | 'hi' | 'ur'>('en');
  const [currentIdx, setCurrentIdx] = useState(0);
  const [remainingSec, setRemainingSec] = useState(test.durationSec);
  const [answers, setAnswers] = useState<Record<string, string | null>>(() =>
    Object.fromEntries(test.questions.map((q) => [q.id, null])),
  );
  const [statuses, setStatuses] = useState<Record<string, QuestionStatus>>(() =>
    Object.fromEntries(test.questions.map((q, i) => [q.id, i === 0 ? 'not_answered' : 'not_visited'])),
  );
  const [timings, setTimings] = useState<Record<string, number>>(() =>
    Object.fromEntries(test.questions.map((q) => [q.id, 0])),
  );
  const [draft, setDraft] = useState<string>('');
  const [events, setEvents] = useState<ProctorEventRecord[]>([]);
  const [sheetOpen, setSheetOpen] = useState(false);
  const [payload, setPayload] = useState<EngineSubmitPayload | null>(null);
  const [copiedJson, setCopiedJson] = useState(false);
  const [warningText, setWarningText] = useState<string | null>(null);

  const currentQ = test.questions[currentIdx];
  const isRtl = isRtlLanguage(lang);
  const strikes = useMemo(() => countStrikes(events), [events]);
  const integrity = useMemo(() => computeIntegrityScore(events), [events]);
  const risk = useMemo(() => computeRiskLevel(integrity), [integrity]);

  useEffect(() => {
    if (payload) return;
    const id = window.setInterval(() => {
      setRemainingSec((prev) => {
        if (prev <= 1) return 0;
        return prev - 1;
      });
      setTimings((prev) => ({
        ...prev,
        [currentQ.id]: (prev[currentQ.id] ?? 0) + 1,
      }));
    }, 1000);
    return () => window.clearInterval(id);
  }, [currentQ.id, payload]);

  const finalize = (status: AttemptStatus, finalEvents = events) => {
    const score = computeIntegrityScore(finalEvents);
    const analytics = computeDetailedAnalytics(test, answers, timings);
    const nextPayload: EngineSubmitPayload = {
      attemptId: 'att_preview_01',
      testId: test.id,
      userId: 'usr_demo_01',
      candidateName: 'Aarav Sharma',
      status,
      language: lang,
      answers,
      timings,
      events: finalEvents,
      timeTakenSec: Math.max(1, test.durationSec - remainingSec),
      analytics,
      integrityScore: score,
      riskLevel: computeRiskLevel(score),
      submittedAtIso: new Date().toISOString(),
    };
    setPayload(nextPayload);
    setSheetOpen(false);
  };

  const navigate = (idx: number) => {
    const target = test.questions[idx];
    if (!target) return;
    setStatuses((prev) =>
      prev[target.id] === 'not_visited' ? { ...prev, [target.id]: 'not_answered' } : prev,
    );
    setCurrentIdx(idx);
    setDraft(answers[target.id] ?? '');
    setSheetOpen(false);
  };

  const saveAnswer = (markForReview: boolean) => {
    const trimmed = draft.trim();
    const has = trimmed.length > 0;
    const nextStatus: QuestionStatus = has
      ? markForReview
        ? 'answered_marked'
        : 'answered'
      : markForReview
        ? 'marked'
        : 'not_answered';
    setAnswers((prev) => ({ ...prev, [currentQ.id]: has ? trimmed : null }));
    setStatuses((prev) => ({ ...prev, [currentQ.id]: nextStatus }));
    if (currentIdx < test.questions.length - 1) {
      navigate(currentIdx + 1);
    }
  };

  const markOnly = () => {
    setAnswers((prev) => ({ ...prev, [currentQ.id]: null }));
    setStatuses((prev) => ({ ...prev, [currentQ.id]: 'marked' }));
    setDraft('');
    if (currentIdx < test.questions.length - 1) navigate(currentIdx + 1);
  };

  const clearResponse = () => {
    setAnswers((prev) => ({ ...prev, [currentQ.id]: null }));
    setStatuses((prev) => ({ ...prev, [currentQ.id]: 'not_answered' }));
    setDraft('');
  };

  const appendKeypad = (tok: string) => {
    const next = tok === '-' ? (draft.startsWith('-') ? draft.slice(1) : `-${draft}`) : `${draft}${tok}`;
    if (NUM_RE.test(next)) setDraft(next);
  };

  const triggerViolation = (type: ViolationType, durationAwaySec = 0) => {
    if (payload) return;
    const rule = VIOLATION_RULES[type];
    const ev: ProctorEventRecord = {
      eventId: `ev_${Date.now()}`,
      attemptId: 'att_preview_01',
      userId: 'usr_demo_01',
      type,
      severity: rule.severity,
      questionNumber: currentQ.number,
      elapsedSec: test.durationSec - remainingSec,
      durationAwaySec,
      detail:
        type === 'TAB_SWITCH'
          ? `App returned from background after ${durationAwaySec}s.`
          : `Simulated ${type} event.`,
      timestampIso: new Date().toISOString(),
    };
    const nextEvents = [...events, ev];
    if (shouldAutoTerminate(nextEvents, test.maxViolationsBeforeAutoSubmit)) {
      const term: ProctorEventRecord = {
        eventId: `ev_${Date.now() + 1}`,
        attemptId: 'att_preview_01',
        userId: 'usr_demo_01',
        type: 'AUTO_TERMINATED',
        severity: 'critical',
        questionNumber: currentQ.number,
        elapsedSec: test.durationSec - remainingSec,
        durationAwaySec: 0,
        detail: `Attempt auto-terminated after reaching ${test.maxViolationsBeforeAutoSubmit} strikes.`,
        timestampIso: new Date().toISOString(),
      };
      const all = [...nextEvents, term];
      setEvents(all);
      finalize('auto_terminated', all);
      return;
    }
    setEvents(nextEvents);
    setWarningText(ev.detail);
  };

  const resetExam = () => {
    setCurrentIdx(0);
    setRemainingSec(test.durationSec);
    setAnswers(Object.fromEntries(test.questions.map((q) => [q.id, null])));
    setStatuses(
      Object.fromEntries(test.questions.map((q, i) => [q.id, i === 0 ? 'not_answered' : 'not_visited'])),
    );
    setTimings(Object.fromEntries(test.questions.map((q) => [q.id, 0])));
    setDraft('');
    setEvents([]);
    setPayload(null);
    setWarningText(null);
  };

  const timerBg =
    remainingSec <= 120 ? 'bg-[#B91C1C]' : remainingSec <= 300 ? 'bg-[#B45309]' : 'bg-white/15';

  const countBy = (fn: (s: QuestionStatus) => boolean) =>
    test.questions.filter((q) => fn(statuses[q.id])).length;

  const paletteContent = (
    <div className="flex flex-col h-full bg-white">
      <div className="px-4 py-2.5 bg-[#EEF1F5] border-b border-[#DFE3EA] text-xs font-semibold text-[#142033]">
        Aarav Sharma
      </div>
      <div className="p-3 grid grid-cols-2 gap-2 text-[11px] text-[#526075] border-b border-[#DFE3EA]">
        <div className="flex items-center gap-1.5">
          <span className={`w-6 h-5 inline-flex items-center justify-center font-mono font-bold text-[10px] ${paletteShapeClass('answered', false)}`}>
            {countBy((s) => s === 'answered')}
          </span>
          Answered
        </div>
        <div className="flex items-center gap-1.5">
          <span className={`w-6 h-5 inline-flex items-center justify-center font-mono font-bold text-[10px] ${paletteShapeClass('not_answered', false)}`}>
            {countBy((s) => s === 'not_answered')}
          </span>
          Not Answered
        </div>
        <div className="flex items-center gap-1.5">
          <span className={`w-6 h-5 inline-flex items-center justify-center font-mono font-bold text-[10px] ${paletteShapeClass('not_visited', false)}`}>
            {countBy((s) => s === 'not_visited')}
          </span>
          Not Visited
        </div>
        <div className="flex items-center gap-1.5">
          <span className={`w-6 h-5 inline-flex items-center justify-center font-mono font-bold text-[10px] ${paletteShapeClass('marked', false)}`}>
            {countBy((s) => s === 'marked')}
          </span>
          Marked
        </div>
        <div className="col-span-2 flex items-center gap-1.5">
          <span className={`w-6 h-5 inline-flex items-center justify-center font-mono font-bold text-[10px] ${paletteShapeClass('answered_marked', false)}`}>
            {countBy((s) => s === 'answered_marked')}
          </span>
          Answered &amp; Marked
        </div>
      </div>
      <div className="p-3 flex-1 overflow-y-auto">
        <div className="text-[11px] font-semibold text-[#526075] mb-2.5">Question Palette</div>
        <div className="flex flex-wrap gap-2">
          {test.questions.map((q, idx) => (
            <button
              key={q.id}
              type="button"
              onClick={() => navigate(idx)}
              className={`w-10 h-10 font-mono text-xs font-bold flex items-center justify-center transition-transform active:scale-95 ${paletteShapeClass(statuses[q.id], idx === currentIdx)}`}
            >
              {q.number}
            </button>
          ))}
        </div>
      </div>
      <div className="p-3 border-t border-[#DFE3EA]">
        <button
          type="button"
          onClick={() => finalize('completed')}
          className="w-full py-2.5 rounded-lg bg-[#1D4ED8] text-white text-xs font-semibold hover:bg-[#1E40AF] transition-colors"
        >
          Submit Test
        </button>
      </div>
    </div>
  );

  if (payload) {
    const jsonText = JSON.stringify(payload, null, 2);
    return (
      <div className="max-w-[1100px] mx-auto px-4 sm:px-6 py-6">
        <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
          <div>
            <h1 className="text-xl font-bold text-[#142033]">EngineSubmitPayload</h1>
            <p className="text-xs text-[#526075] mt-0.5 tabular-nums">
              Status: {payload.status} · Score: {payload.analytics.score}/{payload.analytics.maxScore} · Integrity: {payload.integrityScore}/100 ({payload.riskLevel})
            </p>
          </div>
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={async () => {
                await navigator.clipboard.writeText(jsonText);
                setCopiedJson(true);
                setTimeout(() => setCopiedJson(false), 1500);
              }}
              className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-medium rounded-lg border border-[#DFE3EA] bg-white text-[#142033] hover:bg-[#EEF1F5]"
            >
              {copiedJson ? <Check className="w-3.5 h-3.5 text-[#047857]" /> : <Copy className="w-3.5 h-3.5" />}
              {copiedJson ? 'Copied JSON' : 'Copy JSON'}
            </button>
            <button
              type="button"
              onClick={resetExam}
              className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-semibold rounded-lg bg-[#1D4ED8] text-white hover:bg-[#1E40AF]"
            >
              <RotateCcw className="w-3.5 h-3.5" />
              Restart Exam
            </button>
          </div>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mb-4">
          <div className="bg-white border border-[#DFE3EA] rounded-lg p-3.5">
            <div className="text-xs text-[#526075]">Score</div>
            <div className="text-lg font-bold font-mono tabular-nums text-[#142033] mt-0.5">
              {payload.analytics.score} / {payload.analytics.maxScore}
            </div>
          </div>
          <div className="bg-white border border-[#DFE3EA] rounded-lg p-3.5">
            <div className="text-xs text-[#526075]">Accuracy</div>
            <div className="text-lg font-bold font-mono tabular-nums text-[#142033] mt-0.5">
              {payload.analytics.accuracy}%
            </div>
          </div>
          <div className="bg-white border border-[#DFE3EA] rounded-lg p-3.5">
            <div className="text-xs text-[#526075]">Percentile</div>
            <div className="text-lg font-bold font-mono tabular-nums text-[#142033] mt-0.5">
              {payload.analytics.estimatedPercentile}
            </div>
          </div>
          <div className="bg-white border border-[#DFE3EA] rounded-lg p-3.5">
            <div className="text-xs text-[#526075]">Rank Range</div>
            <div className="text-sm font-bold font-mono tabular-nums text-[#142033] mt-1.5">
              {payload.analytics.estimatedRankRange}
            </div>
          </div>
        </div>

        <div className="bg-white border border-[#DFE3EA] rounded-lg overflow-hidden">
          <pre className="p-4 text-xs font-mono leading-relaxed text-[#142033] overflow-auto max-h-[520px]">
            {jsonText}
          </pre>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-[1440px] mx-auto px-4 sm:px-6 py-5">
      {/* Simulator Controls Bar */}
      <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
        <div className="flex items-center gap-1 p-1 bg-[#EEF1F5] rounded-lg">
          <button
            type="button"
            onClick={() => setViewport('tablet')}
            className={`inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap ${
              viewport === 'tablet' ? 'bg-white text-[#142033] shadow-sm' : 'text-[#526075] hover:text-[#142033]'
            }`}
          >
            <Tablet className="w-3.5 h-3.5" />
            Tablet (&ge;900dp)
          </button>
          <button
            type="button"
            onClick={() => setViewport('phone')}
            className={`inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap ${
              viewport === 'phone' ? 'bg-white text-[#142033] shadow-sm' : 'text-[#526075] hover:text-[#142033]'
            }`}
          >
            <Smartphone className="w-3.5 h-3.5" />
            Phone (&lt;900dp)
          </button>
        </div>

        <div className="flex flex-wrap items-center gap-2 text-xs">
          <span className="text-[#526075]">Simulate anti-cheat:</span>
          <button
            type="button"
            onClick={() => triggerViolation('TAB_SWITCH', 22)}
            className="px-2.5 py-1.5 rounded-md border border-[#DFE3EA] bg-white text-[#142033] hover:bg-[#FEF2F2] hover:border-[#FCA5A5] hover:text-[#B91C1C] transition-colors whitespace-nowrap"
          >
            Tab Switch (+22s)
          </button>
          <button
            type="button"
            onClick={() => triggerViolation('COPY_ATTEMPT')}
            className="px-2.5 py-1.5 rounded-md border border-[#DFE3EA] bg-white text-[#142033] hover:bg-[#FEF2F2] hover:border-[#FCA5A5] hover:text-[#B91C1C] transition-colors whitespace-nowrap"
          >
            Screenshot
          </button>
          <button
            type="button"
            onClick={() => triggerViolation('WINDOW_BLUR')}
            className="px-2.5 py-1.5 rounded-md border border-[#DFE3EA] bg-white text-[#142033] hover:bg-[#FFFBEB] hover:border-[#FCD34D] hover:text-[#B45309] transition-colors whitespace-nowrap"
          >
            App Inactive
          </button>
          <span className="text-[#526075] font-mono tabular-nums pl-1">
            Integrity {integrity} · {risk} · Strikes {strikes}/{test.maxViolationsBeforeAutoSubmit}
          </span>
        </div>
      </div>

      {/* Warning banner */}
      {warningText && (
        <div className="mb-3 px-4 py-2.5 rounded-lg bg-[#FEF2F2] border border-[#FECACA] flex items-center justify-between gap-3 text-xs text-[#991B1B]">
          <div className="flex items-center gap-2">
            <ShieldAlert className="w-4 h-4 shrink-0" />
            <span>
              {warningText} Strikes: {strikes} / {test.maxViolationsBeforeAutoSubmit}.
            </span>
          </div>
          <button
            type="button"
            onClick={() => setWarningText(null)}
            aria-label="Dismiss warning"
            className="text-[#991B1B] hover:opacity-75"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
      )}

      {/* Simulated Device Frame */}
      <div
        className={`mx-auto border border-[#DFE3EA] rounded-xl overflow-hidden bg-[#F6F7F9] relative flex flex-col ${
          viewport === 'phone' ? 'max-w-[400px] h-[700px]' : 'w-full h-[calc(100vh-158px)] min-h-[540px]'
        }`}
      >
        {/* CBT Dark Header */}
        <div className="bg-[#142033] text-white px-3 py-2.5 flex items-center justify-between gap-2 shrink-0">
          <div className="text-sm font-semibold truncate">{test.title}</div>
          <div className="flex items-center gap-2 shrink-0">
            <select
              aria-label="Exam language"
              value={lang}
              onChange={(e) => setLang(e.target.value as 'en' | 'hi' | 'ur')}
              className="bg-white/10 text-white text-xs rounded-md px-2 py-1 border border-white/15 focus:outline-none"
            >
              <option value="en" className="text-[#142033]">English</option>
              <option value="hi" className="text-[#142033]">हिन्दी</option>
              <option value="ur" className="text-[#142033]">اردو (RTL)</option>
            </select>
            <span className={`px-2 py-1 rounded-md font-mono text-xs font-bold tabular-nums ${timerBg}`}>
              {formatDuration(remainingSec)}
            </span>
            {viewport === 'phone' && (
              <button
                type="button"
                onClick={() => setSheetOpen(true)}
                aria-label="Open question palette"
                className="p-1 rounded-md hover:bg-white/10"
              >
                <LayoutGrid className="w-4 h-4" />
              </button>
            )}
          </div>
        </div>

        {/* Body */}
        <div className={`grid flex-1 min-h-0 ${viewport === 'tablet' ? 'grid-cols-[minmax(0,1fr)_290px]' : 'grid-cols-1'}`}>
          <div className="flex flex-col min-w-0 min-h-0">
            {/* Subject Tabs */}
            <div className="px-3 py-2 bg-white border-b border-[#DFE3EA] flex items-center gap-2 overflow-x-auto">
              {test.subjects.map((subj) => {
                const active = currentQ.subject === subj;
                return (
                  <button
                    key={subj}
                    type="button"
                    onClick={() => {
                      const idx = test.questions.findIndex((q) => q.subject === subj);
                      if (idx >= 0) navigate(idx);
                    }}
                    className={`px-3 py-1 rounded-md text-xs font-semibold whitespace-nowrap transition-colors ${
                      active ? 'bg-[#1D4ED8] text-white' : 'bg-[#EEF1F5] text-[#142033] hover:bg-[#E2E7EE]'
                    }`}
                  >
                    {subj}
                  </button>
                );
              })}
            </div>

            {/* Question Card */}
            <div className="p-4 flex-1 overflow-y-auto select-none" dir={isRtl ? 'rtl' : 'ltr'}>
              <div className="bg-white border border-[#DFE3EA] rounded-lg p-4">
                <div className="flex items-center justify-between gap-2 pb-3 mb-3 border-b border-[#DFE3EA]">
                  <div className="text-xs text-[#526075]">
                    <span className="font-bold text-[#142033] text-sm mr-2">Question {currentQ.number}</span>
                    {currentQ.subject} · {currentQ.type}
                  </div>
                  <div className="font-mono text-xs font-semibold text-[#047857] tabular-nums" dir="ltr">
                    +{currentQ.positiveMarks} / -{currentQ.negativeMarks}
                  </div>
                </div>

                <MathText
                  text={resolveLocalizedText(currentQ.text, lang)}
                  dir={isRtl ? 'rtl' : 'ltr'}
                  className="text-[15px] text-[#142033] mb-4"
                />

                {currentQ.diagram && <DiagramRenderer spec={currentQ.diagram} className="mb-4" />}

                {currentQ.type === 'MCQ' ? (
                  <div className="space-y-2.5">
                    {currentQ.options?.map((opt) => {
                      const selected = draft === opt.id;
                      return (
                        <button
                          key={opt.id}
                          type="button"
                          onClick={() => setDraft(opt.id)}
                          className={`w-full flex items-center gap-3 p-3 rounded-lg border text-left transition-colors ${
                            selected
                              ? 'bg-[#EFF6FF] border-[#1D4ED8]'
                              : 'bg-white border-[#DFE3EA] hover:bg-[#F6F7F9]'
                          }`}
                        >
                          <span
                            className={`w-7 h-7 rounded-full shrink-0 flex items-center justify-center font-mono text-xs font-bold ${
                              selected ? 'bg-[#1D4ED8] text-white' : 'bg-[#EEF1F5] text-[#142033]'
                            }`}
                          >
                            {opt.id}
                          </span>
                          <MathText
                            text={resolveLocalizedText(opt.text, lang)}
                            dir={isRtl ? 'rtl' : 'ltr'}
                            className="text-sm text-[#142033] flex-1"
                          />
                        </button>
                      );
                    })}
                  </div>
                ) : (
                  <div dir="ltr" className="max-w-[300px]">
                    <label htmlFor="sim-numeric" className="block text-xs font-semibold text-[#526075] mb-1.5">
                      Enter Numerical Value
                    </label>
                    <input
                      id="sim-numeric"
                      type="text"
                      inputMode="decimal"
                      value={draft}
                      onChange={(e) => {
                        if (NUM_RE.test(e.target.value)) setDraft(e.target.value);
                      }}
                      placeholder="e.g. 2"
                      className="w-full px-3 py-2 rounded-lg border border-[#DFE3EA] bg-[#F6F7F9] font-mono text-lg font-semibold text-[#142033] mb-3 focus:outline-none focus:border-[#1D4ED8]"
                    />
                    <div className="p-2.5 rounded-lg bg-[#EEF1F5] border border-[#DFE3EA]">
                      <div className="grid grid-cols-3 gap-1.5 mb-1.5">
                        {['7', '8', '9', '4', '5', '6', '1', '2', '3', '-', '0', '.'].map((k) => (
                          <button
                            key={k}
                            type="button"
                            onClick={() => appendKeypad(k)}
                            className="h-10 rounded-md bg-white border border-[#DFE3EA] font-mono font-semibold text-[#142033] hover:bg-[#F6F7F9] active:scale-95 transition-transform"
                          >
                            {k}
                          </button>
                        ))}
                      </div>
                      <div className="grid grid-cols-2 gap-1.5">
                        <button
                          type="button"
                          onClick={() => setDraft((d) => d.slice(0, -1))}
                          className="h-9 inline-flex items-center justify-center gap-1 rounded-md bg-white border border-[#DFE3EA] text-xs font-medium text-[#142033]"
                        >
                          <Delete className="w-3.5 h-3.5" />
                          Backspace
                        </button>
                        <button
                          type="button"
                          onClick={() => setDraft('')}
                          className="h-9 rounded-md bg-white border border-[#DFE3EA] text-xs font-medium text-[#B91C1C]"
                        >
                          Clear
                        </button>
                      </div>
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* Sticky Action Bar */}
            <div className="px-3 py-2.5 bg-white border-t border-[#DFE3EA] flex items-center gap-2 overflow-x-auto">
              <button
                type="button"
                onClick={() => saveAnswer(false)}
                className="px-3 py-2 rounded-md bg-[#047857] text-white text-xs font-semibold whitespace-nowrap hover:bg-[#065F46]"
              >
                Save &amp; Next
              </button>
              <button
                type="button"
                onClick={() => saveAnswer(true)}
                className="px-3 py-2 rounded-md border border-[#6D28D9] text-[#6D28D9] text-xs font-semibold whitespace-nowrap hover:bg-[#F5F3FF]"
              >
                Save &amp; Mark
              </button>
              <button
                type="button"
                onClick={markOnly}
                className="px-3 py-2 rounded-md border border-[#DFE3EA] text-[#142033] text-xs font-medium whitespace-nowrap hover:bg-[#EEF1F5]"
              >
                Mark
              </button>
              <button
                type="button"
                onClick={clearResponse}
                className="px-3 py-2 rounded-md border border-[#DFE3EA] text-[#B91C1C] text-xs font-medium whitespace-nowrap hover:bg-[#FEF2F2]"
              >
                Clear
              </button>
              <button
                type="button"
                disabled={currentIdx === 0}
                onClick={() => navigate(currentIdx - 1)}
                className="px-3 py-2 rounded-md border border-[#DFE3EA] text-[#142033] text-xs font-medium whitespace-nowrap disabled:opacity-40"
              >
                Prev
              </button>
              <button
                type="button"
                disabled={currentIdx >= test.questions.length - 1}
                onClick={() => navigate(currentIdx + 1)}
                className="px-3 py-2 rounded-md border border-[#DFE3EA] text-[#142033] text-xs font-medium whitespace-nowrap disabled:opacity-40"
              >
                Next
              </button>
            </div>
          </div>

          {/* Tablet Fixed 290dp Right Palette */}
          {viewport === 'tablet' && (
            <div className="border-l border-[#DFE3EA] h-full">{paletteContent}</div>
          )}
        </div>

        {/* Phone Modal Bottom-Sheet Palette */}
        {viewport === 'phone' && sheetOpen && (
          <div className="absolute inset-0 bg-black/40 flex items-end z-20">
            <div className="w-full h-[76%] rounded-t-xl overflow-hidden bg-white flex flex-col">
              <div className="px-4 py-2.5 border-b border-[#DFE3EA] flex items-center justify-between">
                <span className="text-xs font-bold text-[#142033]">Question Palette</span>
                <button
                  type="button"
                  onClick={() => setSheetOpen(false)}
                  aria-label="Close palette"
                  className="text-[#526075] hover:text-[#142033]"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>
              <div className="flex-1 overflow-hidden">{paletteContent}</div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
