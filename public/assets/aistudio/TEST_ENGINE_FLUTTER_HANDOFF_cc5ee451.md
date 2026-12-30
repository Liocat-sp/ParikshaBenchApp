# ParikshaBench Test Engine — Flutter/Dart Handoff Spec (`v1.0.0`)

Single-file reference to port `src/test-engine/` into a standalone, reusable **Dart/Flutter** package (`pariksha_test_engine/`) for **Android & iOS**. Keep the **exact same data schemas, math/scoring/proctoring rules, and JSON output** so Web (React) and Mobile (Flutter) stay interchangeable with one backend.

---

## 1. Source Architecture (Current Web Project)

Everything for the web test engine lives in one isolated folder with zero external DB/Firebase imports:

```text
src/test-engine/
  index.ts                      # Single barrel export
  types.ts                      # All types & DiagramSpec union
  core/
    languages.ts                # 12 Indian exam languages, RTL flag, EN fallback
    mathParser.ts               # Safe recursive-descent evaluator & plot sampler
    richText.ts                 # Inline/block rich-text + LaTeX AST parser
    scoring.ts                  # Grading, percentile, rank range, time buckets
    proctoring.ts               # Violation weights, integrity score, strikes
    protocol.ts                 # postMessage protocol v1.0.0 & validators
    controller.ts               # Pure headless exam state transitions
  components/
    ExamEngineView.tsx          # CBT UI (header, tabs, body, palette, modals)
    DiagramRenderer.tsx         # Procedural SVG renderer for 7 diagram kinds
    MathText.tsx                # KaTeX + rich-text renderer
  embed/
    EmbedTestHost.tsx           # Standalone iframe runtime (/?embed=1, /embed.html)
    embedMain.tsx               # Standalone Vite entry point
  styles.css                    # Minimal scoped CSS
  __tests__/engine.test.ts      # node:test unit suite
```

Mirror this exact split in Dart/Flutter:
```text
pariksha_test_engine/
  lib/
    pariksha_test_engine.dart   # Barrel export
    models/                     # Mirror of types.ts (fromJson / toJson)
    core/                       # Pure Dart (ZERO Flutter UI imports)
      languages.dart
      math_parser.dart
      rich_text.dart
      scoring.dart
      proctoring.dart
      controller.dart
      protocol.dart
    widgets/                    # Responsive mobile/tablet Flutter UI
      exam_engine_view.dart
      math_text.dart
      diagram_renderer.dart
  test/                         # dart test mirroring engine.test.ts
```

Recommended Flutter packages:
- `flutter_math_fork` (native LaTeX rendering)
- `lucide_icons` (matches `lucide-react`)
- `wakelock_plus` (keep screen on during exam)
- `camera` (optional live webcam monitor)
- Platform channels / plugins for Android `FLAG_SECURE` & iOS screenshot/capture listeners

---

## 2. Core Data Models (`types.ts`)

### Enums / Literal Unions
- `ExamType`: `'JEE_MAIN' | 'JEE_ADV' | 'NEET_UG'`
- `SubjectName`: `'Physics' | 'Chemistry' | 'Mathematics' | 'Botany' | 'Zoology'`
- `Difficulty`: `'Easy' | 'Medium' | 'Hard'`
- `QuestionType`: `'MCQ' | 'NUMERICAL'`
- `QuestionStatus`: `'not_visited' | 'not_answered' | 'answered' | 'marked' | 'answered_marked'`
- `ViolationType`: `'FULLSCREEN_EXIT' | 'TAB_SWITCH' | 'WINDOW_BLUR' | 'COPY_ATTEMPT' | 'CONTEXT_MENU' | 'SHORTCUT_BLOCKED' | 'CAMERA_LOST' | 'IDLE_ANOMALY' | 'AUTO_TERMINATED'`
- `SeverityLevel`: `'low' | 'medium' | 'high' | 'critical'`
- `RiskLevel`: `'low' | 'moderate' | 'high'`
- `ReviewStatus`: `'pending' | 'approved' | 'flagged' | 'invalidated'`
- `LocalizedText`: `Map<String, String>` (keyed by ISO language code; `'en'` required)

### Input Schemas
```jsonc
// MockTest (required for init: id, title, durationSec, questions)
{
  "id": "string",
  "title": "string",
  "subtitle": "string?",               // default ""
  "examType": "JEE_MAIN|JEE_ADV|NEET_UG", // default "JEE_MAIN"
  "code": "string?",                   // default id
  "durationSec": 1500,                 // positive int
  "subjects": ["Physics"],             // default derived from questions
  "languages": ["en", "hi", "ta"],     // default ["en"]
  "markingSummary": "string?",
  "difficulty": "Easy|Medium|Hard",    // default "Medium"
  "maxViolationsBeforeAutoSubmit": 5,  // default 5
  "description": "string?",
  "syllabusTags": ["string"],
  "benchmarkMean": 18,                 // default round(maxMarks * 0.5)
  "benchmarkStdDev": 9,                // default max(1, round(maxMarks * 0.25))
  "questions": [Question]
}

// Question
{
  "id": "string",
  "number": 1,
  "subject": "Physics",
  "topic": "Laws of Motion",           // default "General"
  "difficulty": "Medium",
  "type": "MCQ|NUMERICAL",
  "positiveMarks": 4,                  // > 0
  "negativeMarks": 1,                  // >= 0 (penalty magnitude)
  "text": { "en": "...", "hi": "..." },
  "diagram": DiagramSpec?,             // optional
  "options": [{ "id": "A", "text": { "en": "..." } }], // >= 2 for MCQ
  "correctAnswer": "A",                // option id for MCQ, numeric string for NUMERICAL
  "numericTolerance": 0.01,            // optional, default 0.01
  "solution": { "en": "..." }          // default { en: "" }
}
```

### Output Schema (`EngineSubmitPayload` — must match Web exactly)
```jsonc
{
  "attemptId": "att_...",
  "testId": "string",
  "userId": "string",
  "candidateName": "string",
  "status": "completed|auto_terminated|force_submitted",
  "language": "en",
  "answers": { "q1": "A", "q2": null },
  "timings": { "q1": 42 },             // seconds spent per question
  "events": [                          // ProctorEventRecord[]
    {
      "eventId": "ev_...",
      "attemptId": "att_...",
      "userId": "string",
      "type": "TAB_SWITCH",
      "severity": "high",
      "questionNumber": 1,
      "elapsedSec": 65,
      "durationAwaySec": 12,
      "detail": "string",
      "timestampIso": "ISO-8601"
    }
  ],
  "timeTakenSec": 120,                 // max(1, durationSec - remainingSec)
  "analytics": {
    "score": 4,
    "maxScore": 8,
    "percentage": 50.0,
    "correctCount": 1,
    "incorrectCount": 0,
    "unattemptedCount": 1,
    "accuracy": 100,                   // integer % over attempted only
    "estimatedPercentile": 62.3,
    "estimatedRankRange": "AIR ...",
    "bySubject": [{ "subject", "score", "maxScore", "correct", "incorrect", "unattempted", "accuracy", "avgTimeSec", "totalTimeSec" }],
    "byTopic": [{ "subject", "topic", "correct", "incorrect", "unattempted", "accuracy" }],
    "byDifficulty": [{ "difficulty", "correct", "incorrect", "unattempted", "accuracy" }], // always Easy, Medium, Hard
    "timeOutcome": [{ "questionId", "number", "subject", "topic", "timeSec", "outcome", "bucket" }]
  },
  "integrityScore": 82,                // 0..100
  "riskLevel": "low",                  // low | moderate | high
  "submittedAtIso": "ISO-8601"
}
```

---

## 3. Exact Business Rules (Must Match Identically)

### 3.1 Languages (`core/languages.ts`)
Supported codes in canonical order (12 total):
`en` (English, required), `hi` (हिन्दी), `ta` (தமிழ்), `te` (తెలుగు), `mr` (मराठी), `bn` (বাংলা), `gu` (ગુજરાતી), `kn` (ಕನ್ನಡ), `ml` (മലയാളം), `pa` (ਪੰਜਾਬੀ), `or` (ଓଡ଼ିଆ), `ur` (اردو, **RTL: true**).
- Fallback rule: `direct = (map[lang] ?? '').trim(); return direct.isNotEmpty ? direct : (map['en'] ?? '').trim();`
- When `lang == 'ur'`, wrap question stem & options in `Directionality(textDirection: TextDirection.rtl)`.

### 3.2 Scoring & Analytics (`core/scoring.ts`)
- **Correctness**:
  - Empty/null/whitespace → unattempted.
  - `MCQ`: case-insensitive trimmed string equality.
  - `NUMERICAL`: `|parsed - expected| <= (numericTolerance ?? 0.01)` (both must be finite numbers).
- **Score**: correct adds `+positiveMarks`; incorrect subtracts `-negativeMarks`; unattempted adds `0`.
- **Accuracy**: `attempted > 0 ? round(correct / attempted * 100) : 0`.
- **Percentage**: `maxScore > 0 ? roundTo1Decimal(score / maxScore * 100) : 0`.
- **Estimated Percentile**:
  ```text
  safeStd = max(1, benchmarkStdDev)
  z = (score - benchmarkMean) / safeStd
  cdf = 1 / (1 + exp(-1.702 * z))
  percentile = clamp(cdf * 100, 1.2, 99.9)  // rounded to 1 decimal
  ```
- **Rank Range** (Indian locale comma formatting):
  - Pool sizes: `NEET_UG = 2_200_000`, `JEE_MAIN = 1_250_000`, `JEE_ADV = 190_000`.
  - `est = max(1, round(((100 - percentile) / 100) * poolSize))`
  - If `est <= 1000` → `"AIR ~$est"`; else → `"AIR ${max(1, round(est*0.9))} – ${round(est*1.12)}"`.
- **Time Buckets**:
  - `unattempted` → `'Skipped'`
  - `correct` → `timeSec > 150 ? 'Slow Correct' : 'Ideal Solve'`
  - `incorrect` → `timeSec <= 25 ? 'Rushed Mistake' : 'Slow Trap'`
- **Duration format**: `HH:MM:SS` if `>= 3600s`, else `MM:SS`.

### 3.3 Proctoring (`core/proctoring.ts`)
| ViolationType | Severity | Base Penalty | Strike |
|---|---|---|---|
| `FULLSCREEN_EXIT` | `high` | 16 | 1 |
| `TAB_SWITCH` | `high` | 18 | 1 |
| `WINDOW_BLUR` | `medium` | 8 | 0 |
| `COPY_ATTEMPT` | `medium` | 10 | 1 |
| `CONTEXT_MENU` | `low` | 4 | 0 |
| `SHORTCUT_BLOCKED` | `medium` | 10 | 1 |
| `CAMERA_LOST` | `high` | 14 | 1 |
| `IDLE_ANOMALY` | `low` | 5 | 0 |
| `AUTO_TERMINATED` | `critical` | 25 | 0 |

- Extra absence scaling: for `TAB_SWITCH` or `FULLSCREEN_EXIT`, if `durationAwaySec > 10`, add `min(12, floor(durationAwaySec / 10) * 3)` to penalty.
- `integrityScore = clamp(round(100 - sum(penalties)), 0, 100)`.
- `riskLevel`: `>= 80` `'low'`, `>= 50` `'moderate'`, `< 50` `'high'`.
- `shouldAutoTerminate`: `sum(strikes) >= max(1, maxViolationsBeforeAutoSubmit)`.
- On auto-terminate, append an `AUTO_TERMINATED` event and finalize with `status: 'auto_terminated'`.
- **Inactivity timer**: log `IDLE_ANOMALY` (90s, no modal) after 90s with no pointer/keyboard activity.

### 3.4 Mobile Mapping for Anti-Cheat
- App backgrounded (`AppLifecycleState.paused`) → track timestamp, on resume log `TAB_SWITCH` with `durationAwaySec`.
- App inactive (`AppLifecycleState.inactive`, brief notification shade / call) → `WINDOW_BLUR`.
- Android `FLAG_SECURE` enabled; iOS screenshot / screen-recording detected → log `COPY_ATTEMPT` / `SHORTCUT_BLOCKED` (or show warning modal).
- Disable text selection / copy on question & option text.
- Keep screen awake via `wakelock_plus`.

### 3.5 Headless State Controller (`core/controller.ts`)
- Initial state: `currentIdx = 0`, `remainingSec = max(1, floor(durationSec))`, `statuses[q0] = 'not_answered'`, all others `'not_visited'`, all `answers[q] = null`.
- `navigate(idx)`: transitions target from `'not_visited'` → `'not_answered'`.
- `saveAnswer(qId, value, markForReview)`:
  - trimmed non-empty + `!mark` → `'answered'`
  - trimmed non-empty + `mark` → `'answered_marked'`
  - empty + `!mark` → `'not_answered'`
  - empty + `mark` → `'marked'`
- `clearAnswer(qId)`: sets answer `null`, status `'not_answered'`.
- `tickTimer()`: decrements `remainingSec` (floor 0), increments `timings[currentQuestionId] += 1`. At `0`, auto-submit with `'completed'`.

---

## 4. Safe Math Expression Parser (`core/mathParser.ts`)
Recursive-descent parser (no `eval()`). Must support:
- **Operators**: `+`, `-`, `*`, `/`, right-associative `^` (so `2^3^2 = 512`, `-x^2 = -(x^2)`), unary `+`/`-`, parens `()`, commas `,`.
- **Implicit multiplication**: `2x`, `2sin(x)`, `(x+1)(x-1)`, `x(x+1)` (do NOT insert `*` between a function name and `(`).
- **Constants**: `pi`, `e`, `tau`.
- **Functions** (case-insensitive): `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `sinh`, `cosh`, `tanh`, `exp`, `ln` (`x>0`), `log` (base 10, `x>0`), `log2` (`x>0`), `sqrt` (`x>=0`), `cbrt`, `abs`, `floor`, `ceil`, `round`, `sign`, `min`, `max`, `pow`, `sec`, `csc`, `cot`.
- **Discontinuity sampler** (`sampleFunctionSegments`, default `280` samples):
  - Division by 0 or invalid domain yields `NaN` (never throws).
  - Ignore non-finite or `|y| > 1e6` points (break segment).
  - Break segment if `|y - prevY| > ySpan * 1.4` across sign change relative to `yMin`, or `|y - prevY| > ySpan * 2.1` (`ySpan = max(1, yMax - yMin)`).

---

## 5. Rich-Text + LaTeX Parser (`core/richText.ts`)
Tokenize LaTeX **before** formatting so `x^2`, `a_i`, `2 * 3` are never corrupted:
- **Inline**: escaped `\$`, `$$...$$` (displayMath), `$...$` (inlineMath), `\n` (break), `` `code` ``, `**bold**`, `__underline__`, `*italic*` (no leading/trailing space inside), `^sup^` (no spaces, <=24 chars), `~sub~` (no spaces, <=24 chars).
- **Block**: standalone `$$...$$` or multi-line `$$` blocks, Markdown pipe tables (`| h1 | h2 |` + `| --- | --- |`, ignoring `|` inside `$...$`), `> ` blockquote callouts, `- ` / `* ` bullet lists, `1. ` numbered lists, paragraphs.
- **Render**: pass `inlineMath`/`displayMath` directly to `flutter_math_fork` (`Math.tex`).

---

## 6. Vector Diagram DSL (`DiagramSpec` — 7 Kinds for `CustomPainter`)
All diagrams are pure JSON (no image files). Implement one `DiagramRenderer` widget switching on `spec.kind`:
1. **`functionPlot`**: `xRange`, `yRange`, `xLabel?`, `yLabel?`, `gridStep? {x,y}`, `curves[] {expr, color?, label?, strokeWidth?, dashed?, fillArea? {from,to,color?,opacity?}}`, `points[] {x,y,label?,color?}`, `asymptotes[] {x?,y?,label?}`, `title?`, `caption?`.
2. **`circuit`**: `width?`, `height?`, `elements[] {id, type: resistor|capacitor|inductor|battery|ammeter|voltmeter|switch|diode|wire, from:[x,y], to:[x,y], label?, value?, currentArrow?, reversePolarity?}`, `nodes[] {pos,label?,dot?}`, `grounds[]`, `title?`, `caption?`.
3. **`mechanics`**: `scene: incline|atwood|spring_block|projectile|pendulum`, `params {angleDeg?, massA?, massB?, frictionLabel?, velocityLabel?, springK?, gravityLabel?, lengthLabel?, forces[] {label, dir: up|down|left|right|up_slope|down_slope|normal, color?}}`, `title?`, `caption?`.
4. **`optics`**: `element: convex_lens|concave_lens|concave_mirror|convex_mirror|prism`, `focalLengthPx?`, `objectDistPx?`, `objectHeightPx?`, `objectLabel?`, `imageLabel?`, `prismAngleDeg?`, `incidentAngleLabel?`, `title?`, `caption?`.
5. **`geometry`**: `xRange`, `yRange`, `showAxes?`, `shapes[] {type: polygon|circle|line|dashed|point|arc|rightAngle, points?, center?, radius?, color?, fill?, label?, labelOffset?}`, `title?`, `caption?`.
6. **`chemistry`**: `atoms[] {id, x, y, symbol, charge?, color?, lonePairs?}`, `bonds[] {from, to, order?: 1|2|3, stereo?: wedge|dash}`, `ringCenter? {x,y,r,aromatic?}`, `annotations[] {x,y,text,color?}`, `title?`, `caption?`.
7. **`biology`**: `mode: pathway|punnett|pedigree`, `nodes[] {id,x,y,w?,h?,label,sublabel?,tone?: neutral|accent|warn|ok}`, `edges[] {from,to,label?,dashed?}`, `punnett? {parent1[], parent2[], cells[][], highlights?}`, `title?`, `caption?`.

---

## 7. Mobile UI & Design Tokens (Keep Visual Parity)
- Colors: Canvas `#F6F7F9`, Surface `#FFFFFF`, Subtle `#EEF1F5`, Header `#142033`, Ink `#142033`, Muted `#526075`, Border `#DFE3EA`, Brand `#1D4ED8`, OK `#047857`, Warn `#B45309`, Danger `#B91C1C`, Marked `#6D28D9`.
- Timer urgency: `<= 120s` danger (`#B91C1C`), `<= 300s` warn (`#B45309`), else translucent white on `#142033` bar.
- 5-state palette shapes: Answered (green top-rounded), Not Answered (red bottom-rounded), Not Visited (slate box), Marked (purple circle), Answered & Marked (solid purple circle with green border).
- Numerical input: decimal keyboard + built-in 3x4 keypad (`7 8 9 / 4 5 6 / 1 2 3 / - 0 .`), regex `^-?[0-9]*\.?[0-9]*$`.
- Responsiveness (Android/iOS):
  - **Phone (< 900dp)**: compact top bar (title, warnings badge, language selector, timer, palette button), scrollable question body, sticky bottom action bar (`Save & Next`, `Save & Mark`, `Mark`, `Clear`, `Prev/Next`), palette in modal bottom sheet/drawer.
  - **Tablet (>= 900dp)**: split pane with fixed `290dp` right-side palette.
- Public widget API (matches React `ExamEngineView`):
  `ExamEngineView({ test, candidateName, initialLanguage, cameraEnabled, userId, attemptId?, controlledLanguage?, onEvent?, onProgress?, onFinish })`.

---

## 8. Protocol Version & Sync Workflow (`v1.0.0`)
- Web iframe channel: `parikshabench:test-engine` (`ENGINE_READY`, `ENGINE_STARTED`, `ENGINE_PROGRESS`, `ENGINE_VIOLATION`, `ENGINE_SUBMIT`, `ENGINE_ERROR`, `ENGINE_PING`/`ENGINE_PONG`, `ENGINE_INIT`, `ENGINE_SET_LANGUAGE`, `ENGINE_FORCE_SUBMIT`).
- Web embed URLs: `/embed.html` or `/?embed=1` (pass `?parentOrigin=https://your-site.com`).
- **Sync Rule**: Keep `ENGINE_PROTOCOL_VERSION` matched between React & Flutter. For every new feature: bump version here, update this spec + shared golden JSON test fixtures, then apply the diff to `pariksha_test_engine/`.

---

## 9. Starter Prompt for the New AI Studio Chat
```text
Build a reusable Dart/Flutter package `pariksha_test_engine/` (Android & iOS only) following the attached TEST_ENGINE_FLUTTER_HANDOFF.md spec (v1.0.0) exactly.
Step 1: Build models/, pure Dart core/ (languages, math_parser, rich_text, scoring, proctoring, controller, protocol), and unit tests in test/.
Step 2 (after Step 1 is clean): Build responsive mobile/tablet widgets/ (math_text with flutter_math_fork, diagram_renderer with CustomPainter for all 7 DiagramSpec kinds, exam_engine_view with mobile bottom-sheet palette + Android/iOS anti-cheat hooks).
Keep the exact EngineSubmitPayload JSON output and all constants/formulas identical to the spec.
```
