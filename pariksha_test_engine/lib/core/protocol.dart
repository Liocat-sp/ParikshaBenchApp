/// Protocol v1.0.0 constants, validators, and message envelopes.
/// Kept synchronized with `src/test-engine/core/protocol.ts`.
/// Pure Dart — zero Flutter UI imports.
library;

import '../models/enums.dart';
import '../models/test_models.dart';

const String kEngineProtocolVersion = '1.0.0';
const String kEngineChannel = 'parikshabench:test-engine';

enum EngineMessageType {
  engineReady('ENGINE_READY'),
  engineStarted('ENGINE_STARTED'),
  engineProgress('ENGINE_PROGRESS'),
  engineViolation('ENGINE_VIOLATION'),
  engineSubmit('ENGINE_SUBMIT'),
  engineError('ENGINE_ERROR'),
  enginePing('ENGINE_PING'),
  enginePong('ENGINE_PONG'),
  engineInit('ENGINE_INIT'),
  engineSetLanguage('ENGINE_SET_LANGUAGE'),
  engineForceSubmit('ENGINE_FORCE_SUBMIT');

  const EngineMessageType(this.value);
  final String value;

  static EngineMessageType? fromValue(String? raw) {
    for (final t in EngineMessageType.values) {
      if (t.value == raw) return t;
    }
    return null;
  }
}

class EngineEnvelope {
  const EngineEnvelope({
    required this.type,
    required this.payload,
    this.channel = kEngineChannel,
    this.version = kEngineProtocolVersion,
    this.timestampIso,
  });

  final String channel;
  final String version;
  final EngineMessageType type;
  final Map<String, dynamic> payload;
  final String? timestampIso;

  Map<String, dynamic> toJson() => {
        'channel': channel,
        'version': version,
        'type': type.value,
        'payload': payload,
        'timestampIso': timestampIso ?? DateTime.now().toUtc().toIso8601String(),
      };

  static EngineEnvelope? tryParse(Map<String, dynamic> json) {
    if (json['channel'] != kEngineChannel) return null;
    final type = EngineMessageType.fromValue(json['type'] as String?);
    if (type == null) return null;
    final rawPayload = json['payload'];
    return EngineEnvelope(
      channel: kEngineChannel,
      version: json['version'] as String? ?? kEngineProtocolVersion,
      type: type,
      payload: rawPayload is Map<String, dynamic>
          ? rawPayload
          : <String, dynamic>{},
      timestampIso: json['timestampIso'] as String?,
    );
  }
}

class ValidationResult {
  const ValidationResult({required this.valid, this.errors = const []});
  final bool valid;
  final List<String> errors;
}

/// Validates a `MockTest` instance against required init rules from spec v1.0.0.
ValidationResult validateMockTest(MockTest test) {
  final errors = <String>[];
  if (test.id.trim().isEmpty) errors.add('Test id is required.');
  if (test.title.trim().isEmpty) errors.add('Test title is required.');
  if (test.durationSec <= 0) errors.add('durationSec must be a positive integer.');
  if (test.questions.isEmpty) {
    errors.add('At least one question is required.');
  }

  for (final q in test.questions) {
    if (q.id.trim().isEmpty) errors.add('Question #${q.number} missing id.');
    if (q.positiveMarks <= 0) {
      errors.add('Question ${q.id} positiveMarks must be > 0.');
    }
    if (q.negativeMarks < 0) {
      errors.add('Question ${q.id} negativeMarks must be >= 0.');
    }
    if ((q.text['en'] ?? '').trim().isEmpty) {
      errors.add('Question ${q.id} requires non-empty text.en.');
    }
    if (q.type == QuestionType.mcq && q.options.length < 2) {
      errors.add('MCQ question ${q.id} requires at least 2 options.');
    }
  }

  return ValidationResult(valid: errors.isEmpty, errors: errors);
}
