import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/controller.dart';
import '../core/languages.dart';
import '../core/proctoring.dart';
import '../core/scoring.dart';
import '../models/analytics_models.dart';
import '../models/enums.dart';
import '../models/proctor_models.dart';
import '../models/test_models.dart';
import 'diagram_renderer.dart';
import 'math_text.dart';
import 'numeric_keypad.dart';
import 'platform_security.dart';
import 'question_palette.dart';
import 'theme_tokens.dart';

/// Public CBT exam engine widget matching React `ExamEngineView` props exactly.
///
/// Responsive breakpoints (Android & iOS):
/// - Phone (`< 900dp`): compact top bar, scrollable body, sticky bottom action bar,
///   question palette inside a modal bottom sheet.
/// - Tablet (`>= 900dp`): split pane with fixed `290dp` right-side palette.
class ExamEngineView extends StatefulWidget {
  const ExamEngineView({
    super.key,
    required this.test,
    required this.candidateName,
    this.initialLanguage = 'en',
    this.cameraEnabled = false,
    required this.userId,
    this.attemptId,
    this.controlledLanguage,
    this.onEvent,
    this.onProgress,
    required this.onFinish,
  });

  final MockTest test;
  final String candidateName;
  final String initialLanguage;
  final bool cameraEnabled;
  final String userId;
  final String? attemptId;
  final String? controlledLanguage;
  final ValueChanged<ProctorEventRecord>? onEvent;
  final ValueChanged<Map<String, dynamic>>? onProgress;
  final ValueChanged<EngineSubmitPayload> onFinish;

  @override
  State<ExamEngineView> createState() => _ExamEngineViewState();
}

class _ExamEngineViewState extends State<ExamEngineView>
    with WidgetsBindingObserver {
  late ExamController _controller;
  late TextEditingController _numericController;
  late PlatformSecurityGuard _securityGuard;
  late List<ExamLanguage> _availableLanguages;

  Timer? _examTimer;
  Timer? _idleTimer;
  DateTime? _pausedAt;
  bool _finishEmitted = false;
  bool _warningDialogOpen = false;
  String? _draftAnswer;
  CameraController? _cameraController;
  bool _cameraReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final startLang = widget.controlledLanguage ?? widget.initialLanguage;
    _availableLanguages = resolveAvailableLanguages(widget.test.languages);
    _controller = ExamController(
      test: widget.test,
      userId: widget.userId,
      candidateName: widget.candidateName,
      attemptId: widget.attemptId,
      initialLanguage: startLang,
    );
    _draftAnswer = _controller.state.answers[_controller.currentQuestion.id];
    _numericController = TextEditingController(text: _draftAnswer ?? '');

    _securityGuard = PlatformSecurityGuard(
      onScreenshotDetected: () => _handleViolation(
        ViolationType.copyAttempt,
        'Screenshot captured during exam session.',
        showModal: true,
      ),
      onScreenCaptureChanged: (active) {
        if (active) {
          _handleViolation(
            ViolationType.shortcutBlocked,
            'Screen recording or mirroring detected.',
            showModal: true,
          );
        }
      },
    );

    _enableAntiCheat();
    _startTimers();
    if (widget.cameraEnabled) _initCamera();
    widget.onProgress?.call(_controller.buildProgressSnapshot());
  }

  @override
  void didUpdateWidget(covariant ExamEngineView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controlledLanguage != null &&
        widget.controlledLanguage != oldWidget.controlledLanguage &&
        widget.controlledLanguage != _controller.state.language) {
      setState(() {
        _controller.setLanguage(widget.controlledLanguage!);
      });
    }
  }

  Future<void> _enableAntiCheat() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {
      // Ignore in test environments without platform channel.
    }
    await _securityGuard.enable();
  }

  Future<void> _disableAntiCheat() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {
      // Ignore in test environments.
    }
    await _securityGuard.disable();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _handleViolation(
          ViolationType.cameraLost,
          'No front camera available for proctoring.',
          showModal: false,
        );
        return;
      }
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final cam = CameraController(
        front,
        ResolutionPreset.low,
        enableAudio: false,
      );
      await cam.initialize();
      if (!mounted) {
        await cam.dispose();
        return;
      }
      setState(() {
        _cameraController = cam;
        _cameraReady = true;
      });
    } catch (_) {
      _handleViolation(
        ViolationType.cameraLost,
        'Camera permission denied or preview interrupted.',
        showModal: false,
      );
    }
  }

  void _startTimers() {
    _examTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _controller.state.isSubmitted) return;
      final autoDone = _controller.tickTimer();
      setState(() {});
      if (autoDone) {
        _finalizeSubmission(AttemptStatus.completed);
      }
    });
    _resetIdleTimer();
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    if (_controller.state.isSubmitted) return;
    _idleTimer = Timer(
      const Duration(seconds: kIdleAnomalyThresholdSec),
      () {
        if (!mounted || _controller.state.isSubmitted) return;
        _handleViolation(
          ViolationType.idleAnomaly,
          'No interaction detected for ${kIdleAnomalyThresholdSec}s.',
          showModal: false,
        );
        _resetIdleTimer();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller.state.isSubmitted) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _pausedAt ??= DateTime.now().toUtc();
      case AppLifecycleState.inactive:
        _handleViolation(
          ViolationType.windowBlur,
          'App temporarily inactive (notification shade or system overlay).',
          showModal: false,
        );
      case AppLifecycleState.resumed:
        if (_pausedAt != null) {
          final awaySec =
              DateTime.now().toUtc().difference(_pausedAt!).inSeconds;
          _pausedAt = null;
          _handleViolation(
            ViolationType.tabSwitch,
            'App returned from background after ${awaySec}s.',
            durationAwaySec: awaySec,
            showModal: true,
          );
        }
    }
  }

  void _handleViolation(
    ViolationType type,
    String detail, {
    int durationAwaySec = 0,
    bool showModal = true,
  }) {
    if (_controller.state.isSubmitted || _finishEmitted) return;
    final res = _controller.recordViolation(
      type: type,
      detail: detail,
      durationAwaySec: durationAwaySec,
    );
    widget.onEvent?.call(res.event);
    if (res.terminationEvent != null) {
      widget.onEvent?.call(res.terminationEvent!);
    }
    widget.onProgress?.call(_controller.buildProgressSnapshot());

    if (mounted) setState(() {});

    if (res.autoTerminated) {
      _finalizeSubmission(AttemptStatus.autoTerminated);
      return;
    }

    if (showModal && mounted && !_warningDialogOpen) {
      _showWarningModal(res.event);
    }
  }

  Future<void> _showWarningModal(ProctorEventRecord event) async {
    _warningDialogOpen = true;
    final strikes = countTotalStrikes(_controller.state.events);
    final maxStrikes = widget.test.maxViolationsBeforeAutoSubmit;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(LucideIcons.shieldAlert, color: ParikshaColors.danger, size: 20),
            SizedBox(width: 8),
            Text('Proctoring Warning'),
          ],
        ),
        content: Text(
          '${event.detail}\n\nStrikes: $strikes / $maxStrikes. Reaching the limit auto-submits your attempt.',
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: ParikshaColors.header,
              foregroundColor: Colors.white,
            ),
            child: const Text('Return to Exam'),
          ),
        ],
      ),
    );
    _warningDialogOpen = false;
  }

  void _syncDraftForCurrentQuestion() {
    final q = _controller.currentQuestion;
    final saved = _controller.state.answers[q.id];
    _draftAnswer = saved;
    if (_numericController.text != (saved ?? '')) {
      _numericController.text = saved ?? '';
    }
  }

  void _navigateTo(int idx) {
    _resetIdleTimer();
    setState(() {
      _controller.navigate(idx);
      _syncDraftForCurrentQuestion();
    });
    widget.onProgress?.call(_controller.buildProgressSnapshot());
  }

  void _saveAndAdvance({required bool markForReview}) {
    _resetIdleTimer();
    final q = _controller.currentQuestion;
    setState(() {
      _controller.saveAnswer(q.id, _draftAnswer, markForReview: markForReview);
      if (_controller.state.currentIdx < widget.test.questions.length - 1) {
        _controller.navigate(_controller.state.currentIdx + 1);
      }
      _syncDraftForCurrentQuestion();
    });
    widget.onProgress?.call(_controller.buildProgressSnapshot());
  }

  void _markOnly() {
    _resetIdleTimer();
    final q = _controller.currentQuestion;
    setState(() {
      _controller.saveAnswer(q.id, null, markForReview: true);
      if (_controller.state.currentIdx < widget.test.questions.length - 1) {
        _controller.navigate(_controller.state.currentIdx + 1);
      }
      _syncDraftForCurrentQuestion();
    });
    widget.onProgress?.call(_controller.buildProgressSnapshot());
  }

  void _clearResponse() {
    _resetIdleTimer();
    final q = _controller.currentQuestion;
    setState(() {
      _controller.clearAnswer(q.id);
      _draftAnswer = null;
      _numericController.clear();
    });
    widget.onProgress?.call(_controller.buildProgressSnapshot());
  }

  Future<void> _confirmManualSubmit() async {
    final st = _controller.state;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Exam?'),
        content: Text(
          'Answered: ${st.answeredCount}\n'
          'Marked for review: ${st.markedCount}\n'
          'Unanswered: ${st.notAnsweredCount + st.notVisitedCount}\n\n'
          'You cannot edit responses after submission.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: ParikshaColors.brand,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Submit'),
          ),
        ],
      ),
    );
    if (proceed == true) {
      _finalizeSubmission(AttemptStatus.completed);
    }
  }

  void _finalizeSubmission(AttemptStatus status) {
    if (_finishEmitted) return;
    _finishEmitted = true;
    _examTimer?.cancel();
    _idleTimer?.cancel();
    final payload = _controller.submit(status: status);
    widget.onFinish(payload);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _examTimer?.cancel();
    _idleTimer?.cancel();
    _numericController.dispose();
    _cameraController?.dispose();
    _disableAntiCheat();
    super.dispose();
  }

  Color _timerBgColor(int remainingSec) {
    if (remainingSec <= 120) return ParikshaColors.danger;
    if (remainingSec <= 300) return ParikshaColors.warn;
    return Colors.white.withValues(alpha: 0.14);
  }

  void _openPaletteBottomSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ParikshaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.72,
          child: QuestionPalette(
            questions: widget.test.questions,
            statuses: _controller.state.statuses,
            currentIdx: _controller.state.currentIdx,
            candidateName: widget.candidateName,
            isCompact: true,
            onSelect: (idx) {
              Navigator.of(ctx).pop();
              _navigateTo(idx);
            },
            onSubmitPressed: () {
              Navigator.of(ctx).pop();
              _confirmManualSubmit();
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _resetIdleTimer(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= 900;
          return Scaffold(
            backgroundColor: ParikshaColors.canvas,
            body: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(isTablet: isTablet),
                  Expanded(
                    child: isTablet
                        ? Row(
                            children: [
                              Expanded(child: _buildMainPane()),
                              Container(
                                width: 290,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    left: BorderSide(color: ParikshaColors.border),
                                  ),
                                ),
                                child: QuestionPalette(
                                  questions: widget.test.questions,
                                  statuses: _controller.state.statuses,
                                  currentIdx: _controller.state.currentIdx,
                                  candidateName: widget.candidateName,
                                  onSelect: _navigateTo,
                                  onSubmitPressed: _confirmManualSubmit,
                                ),
                              ),
                            ],
                          )
                        : _buildMainPane(),
                  ),
                  _buildBottomActionBar(isTablet: isTablet),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar({required bool isTablet}) {
    final st = _controller.state;
    final strikes = countTotalStrikes(st.events);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: ParikshaColors.header,
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.test.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (strikes > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ParikshaColors.danger.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$strikes/${widget.test.maxViolationsBeforeAutoSubmit}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (_availableLanguages.length > 1)
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _availableLanguages.any((l) => l.code == st.language)
                    ? st.language
                    : _availableLanguages.first.code,
                dropdownColor: ParikshaColors.header,
                iconEnabledColor: Colors.white,
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
                items: _availableLanguages
                    .map(
                      (lang) => DropdownMenuItem(
                        value: lang.code,
                        child: Text(lang.nativeLabel),
                      ),
                    )
                    .toList(),
                onChanged: (code) {
                  if (code == null) return;
                  _resetIdleTimer();
                  setState(() => _controller.setLanguage(code));
                  widget.onProgress?.call(_controller.buildProgressSnapshot());
                },
              ),
            ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _timerBgColor(st.remainingSec),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              formatDuration(st.remainingSec),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ),
          if (!isTablet) ...[
            const SizedBox(width: 6),
            IconButton(
              onPressed: _openPaletteBottomSheet,
              icon: const Icon(LucideIcons.layoutGrid, color: Colors.white, size: 20),
              tooltip: 'Question Palette',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMainPane() {
    final q = _controller.currentQuestion;
    final lang = _controller.state.language;
    final isRtl = isRtlLanguage(lang);
    final dir = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final stemText = resolveLocalizedText(q.text, lang);

    return Column(
      children: [
        _buildSubjectTabs(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Directionality(
              textDirection: dir,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ParikshaColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ParikshaColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Question ${q.number}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ParikshaColors.ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${q.subject.value} · ${q.type.value}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ParikshaColors.muted,
                            ),
                          ),
                        ),
                        Text(
                          '+${q.positiveMarks} / -${q.negativeMarks}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ParikshaColors.ok,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: ParikshaColors.border),
                    // Selection/copy intentionally disabled as anti-cheat control.
                    MathText(stemText, textDirection: dir),
                    if (q.diagram != null) ...[
                      const SizedBox(height: 16),
                      DiagramRenderer(spec: q.diagram!),
                    ],
                    const SizedBox(height: 18),
                    if (q.type == QuestionType.mcq)
                      _buildMcqOptions(q, lang, dir)
                    else
                      _buildNumericalInput(),
                    if (_cameraReady && _cameraController != null) ...[
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 112,
                            height: 84,
                            child: CameraPreview(_cameraController!),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectTabs() {
    final subjects = widget.test.subjects;
    final activeSubject = _controller.currentQuestion.subject;

    return Container(
      height: 44,
      decoration: const BoxDecoration(
        color: ParikshaColors.surface,
        border: Border(bottom: BorderSide(color: ParikshaColors.border)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: subjects.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final subj = subjects[idx];
          final active = subj == activeSubject;
          return Center(
            child: InkWell(
              onTap: () {
                final firstIdx =
                    widget.test.questions.indexWhere((q) => q.subject == subj);
                if (firstIdx >= 0) _navigateTo(firstIdx);
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: active ? ParikshaColors.brand : ParikshaColors.subtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  subj.value,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : ParikshaColors.ink,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMcqOptions(Question q, String lang, TextDirection dir) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final opt in q.options) ...[
          InkWell(
            onTap: () {
              _resetIdleTimer();
              setState(() => _draftAnswer = opt.id);
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _draftAnswer == opt.id
                    ? const Color(0xFFEFF6FF)
                    : ParikshaColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _draftAnswer == opt.id
                      ? ParikshaColors.brand
                      : ParikshaColors.border,
                  width: _draftAnswer == opt.id ? 1.8 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _draftAnswer == opt.id
                          ? ParikshaColors.brand
                          : ParikshaColors.subtle,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      opt.id,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _draftAnswer == opt.id
                            ? Colors.white
                            : ParikshaColors.ink,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MathText(
                      resolveLocalizedText(opt.text, lang),
                      textDirection: dir,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildNumericalInput() {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter Numerical Value',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ParikshaColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: TextField(
              controller: _numericController,
              enableInteractiveSelection: false,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(kNumericalInputRegex),
              ],
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
                color: ParikshaColors.ink,
              ),
              decoration: InputDecoration(
                hintText: 'e.g. 9.81',
                filled: true,
                fillColor: ParikshaColors.canvas,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: ParikshaColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: ParikshaColors.brand, width: 1.8),
                ),
              ),
              onChanged: (val) {
                _resetIdleTimer();
                setState(() => _draftAnswer = val.isEmpty ? null : val);
              },
            ),
          ),
          const SizedBox(height: 12),
          NumericKeypad(
            value: _numericController.text,
            onChanged: (next) {
              _resetIdleTimer();
              setState(() {
                _numericController.text = next;
                _numericController.selection = TextSelection.collapsed(
                  offset: next.length,
                );
                _draftAnswer = next.isEmpty ? null : next;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar({required bool isTablet}) {
    final st = _controller.state;
    final hasPrev = st.currentIdx > 0;
    final hasNext = st.currentIdx < widget.test.questions.length - 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: ParikshaColors.surface,
        border: Border(top: BorderSide(color: ParikshaColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ElevatedButton(
              onPressed: () => _saveAndAdvance(markForReview: false),
              style: ElevatedButton.styleFrom(
                backgroundColor: ParikshaColors.ok,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 42),
              ),
              child: const Text('Save & Next'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => _saveAndAdvance(markForReview: true),
              style: OutlinedButton.styleFrom(
                foregroundColor: ParikshaColors.marked,
                side: const BorderSide(color: ParikshaColors.marked),
                minimumSize: const Size(0, 42),
              ),
              child: const Text('Save & Mark'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _markOnly,
              style: OutlinedButton.styleFrom(
                foregroundColor: ParikshaColors.ink,
                side: const BorderSide(color: ParikshaColors.border),
                minimumSize: const Size(0, 42),
              ),
              child: const Text('Mark'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _clearResponse,
              style: OutlinedButton.styleFrom(
                foregroundColor: ParikshaColors.danger,
                side: const BorderSide(color: ParikshaColors.border),
                minimumSize: const Size(0, 42),
              ),
              child: const Text('Clear'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: hasPrev ? () => _navigateTo(st.currentIdx - 1) : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              child: const Text('Prev'),
            ),
            const SizedBox(width: 6),
            OutlinedButton(
              onPressed: hasNext ? () => _navigateTo(st.currentIdx + 1) : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              child: const Text('Next'),
            ),
          ],
        ),
      ),
    );
  }
}
