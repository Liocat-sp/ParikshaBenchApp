# pariksha_test_engine (`v1.0.0`)

Standalone, reusable **Dart/Flutter** CBT exam engine package for **Android & iOS**, matching the `TEST_ENGINE_FLUTTER_HANDOFF.md` (`v1.0.0`) specification identically.

## Features
- **Pure Dart core (`lib/core/`)** — Zero Flutter UI imports:
  - `languages.dart`: 12 Indian exam languages (`en` fallback, `ur` RTL)
  - `math_parser.dart`: Safe recursive-descent expression evaluator & discontinuity-aware curve sampler (zero `eval()`)
  - `rich_text.dart`: LaTeX-first inline & block AST parser (`$...$`, `$$...$$`, tables, blockquotes, lists, formatting)
  - `scoring.dart`: MCQ/Numerical grading, accuracy, percentage, estimated percentile, Indian-locale AIR rank range, time buckets, duration formatter
  - `proctoring.dart`: Violation weights, absence scaling, integrity score, risk tier, strike-based auto-termination, 90s idle detector
  - `controller.dart`: Headless immutable exam state controller
  - `protocol.dart`: Protocol `v1.0.0` constants, channel name, validators, and message envelopes
- **Exact JSON Models (`lib/models/`)**: Full `fromJson` / `toJson` parity with `MockTest`, `Question`, `DiagramSpec` (7 kinds), `ProctorEventRecord`, `DetailedResultAnalytics`, and `EngineSubmitPayload`.
- **Responsive Mobile/Tablet UI (`lib/widgets/`)**:
  - `ExamEngineView`: Phone (`< 900dp`) modal bottom-sheet palette + sticky bottom bar; Tablet (`>= 900dp`) fixed `290dp` right-side palette
  - `MathText`: Rich-text + LaTeX rendering via `flutter_math_fork`
  - `DiagramRenderer`: Procedural `CustomPainter` for all 7 `DiagramSpec` kinds (`functionPlot`, `circuit`, `mechanics`, `optics`, `geometry`, `chemistry`, `biology`) matching `DiagramRenderer.tsx`
  - Anti-cheat hooks: `WidgetsBindingObserver` lifecycle tracking, `wakelock_plus`, disabled selection/copy, Android `FLAG_SECURE` & iOS screenshot/screen-capture method-channel hooks

## Quick Usage

```dart
import 'package:pariksha_test_engine/pariksha_test_engine.dart';

ExamEngineView(
  test: mockTest,
  candidateName: 'Aarav Sharma',
  userId: 'usr_101',
  initialLanguage: 'en',
  cameraEnabled: false,
  onEvent: (event) => debugPrint(event.toJson().toString()),
  onProgress: (progress) => debugPrint('Answered: ${progress['answeredCount']}'),
  onFinish: (EngineSubmitPayload payload) {
    // Submit payload.toJson() directly to the shared ParikshaBench backend
  },
)
```

## Platform Security Channels

Wire the optional native MethodChannel `pariksha_test_engine/security` in your host app for full hardware-level enforcement:
- **Android**: handle `enableFlagSecure` / `disableFlagSecure` with `window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)`.
- **iOS**: emit `onScreenshot` (via `UIApplication.userDidTakeScreenshotNotification`) and `onScreenCaptureChanged` (via `UIScreen.capturedDidChangeNotification`) on EventChannel `pariksha_test_engine/security_events`.

## Running Tests

```bash
dart test
```
