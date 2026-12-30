import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pariksha_test_engine/pariksha_test_engine.dart';

import 'sample_test.dart';

void main() {
  runApp(const ParikshaExampleApp());
}

class ParikshaExampleApp extends StatelessWidget {
  const ParikshaExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pariksha Test Engine Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: ParikshaColors.canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: ParikshaColors.brand),
      ),
      home: const _ExampleHome(),
    );
  }
}

class _ExampleHome extends StatefulWidget {
  const _ExampleHome();

  @override
  State<_ExampleHome> createState() => _ExampleHomeState();
}

class _ExampleHomeState extends State<_ExampleHome> {
  EngineSubmitPayload? _payload;

  @override
  Widget build(BuildContext context) {
    if (_payload != null) {
      final p = _payload!;
      final pretty = const JsonEncoder.withIndent('  ').convert(p.toJson());
      return Scaffold(
        appBar: AppBar(
          backgroundColor: ParikshaColors.header,
          foregroundColor: Colors.white,
          title: const Text('Submission Result'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Score: ${p.analytics.score} / ${p.analytics.maxScore}  '
                '·  Integrity: ${p.integrityScore}/100 (${p.riskLevel.value})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ParikshaColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ParikshaColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ParikshaColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      pretty,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: ParikshaColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => setState(() => _payload = null),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ParikshaColors.brand,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Restart Demo Exam'),
              ),
            ],
          ),
        ),
      );
    }

    return ExamEngineView(
      test: buildSampleExam(),
      candidateName: 'Aarav Sharma',
      userId: 'usr_demo_01',
      initialLanguage: 'en',
      cameraEnabled: false,
      onEvent: (event) => debugPrint('PROCTOR: ${event.toJson()}'),
      onProgress: (snap) => debugPrint('PROGRESS: $snap'),
      onFinish: (payload) => setState(() => _payload = payload),
    );
  }
}
