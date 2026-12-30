import 'enums.dart';

class ProctorEventRecord {
  const ProctorEventRecord({
    required this.eventId,
    required this.attemptId,
    required this.userId,
    required this.type,
    required this.severity,
    required this.questionNumber,
    required this.elapsedSec,
    this.durationAwaySec = 0,
    required this.detail,
    required this.timestampIso,
  });

  final String eventId;
  final String attemptId;
  final String userId;
  final ViolationType type;
  final SeverityLevel severity;
  final int questionNumber;
  final int elapsedSec;
  final int durationAwaySec;
  final String detail;
  final String timestampIso;

  factory ProctorEventRecord.fromJson(Map<String, dynamic> json) =>
      ProctorEventRecord(
        eventId: json['eventId'] as String? ?? '',
        attemptId: json['attemptId'] as String? ?? '',
        userId: json['userId'] as String? ?? '',
        type: ViolationType.fromValue(json['type'] as String?),
        severity: SeverityLevel.fromValue(json['severity'] as String?),
        questionNumber: (json['questionNumber'] as num?)?.toInt() ?? 1,
        elapsedSec: (json['elapsedSec'] as num?)?.toInt() ?? 0,
        durationAwaySec: (json['durationAwaySec'] as num?)?.toInt() ?? 0,
        detail: json['detail'] as String? ?? '',
        timestampIso: json['timestampIso'] as String? ??
            DateTime.now().toUtc().toIso8601String(),
      );

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'attemptId': attemptId,
        'userId': userId,
        'type': type.value,
        'severity': severity.value,
        'questionNumber': questionNumber,
        'elapsedSec': elapsedSec,
        'durationAwaySec': durationAwaySec,
        'detail': detail,
        'timestampIso': timestampIso,
      };
}
