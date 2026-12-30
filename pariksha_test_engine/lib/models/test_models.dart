import 'diagram_spec.dart';
import 'enums.dart';

LocalizedText _parseLocalizedText(dynamic raw) {
  if (raw is Map) {
    return raw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
  }
  return {'en': ''};
}

class QuestionOption {
  const QuestionOption({
    required this.id,
    required this.text,
  });

  final String id;
  final LocalizedText text;

  factory QuestionOption.fromJson(Map<String, dynamic> json) => QuestionOption(
        id: json['id'] as String,
        text: _parseLocalizedText(json['text']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
      };
}

class Question {
  const Question({
    required this.id,
    required this.number,
    required this.subject,
    this.topic = 'General',
    this.difficulty = Difficulty.medium,
    required this.type,
    required this.positiveMarks,
    required this.negativeMarks,
    required this.text,
    this.diagram,
    this.options = const [],
    required this.correctAnswer,
    this.numericTolerance = 0.01,
    this.solution = const {'en': ''},
  });

  final String id;
  final int number;
  final SubjectName subject;
  final String topic;
  final Difficulty difficulty;
  final QuestionType type;
  final num positiveMarks;
  final num negativeMarks;
  final LocalizedText text;
  final DiagramSpec? diagram;
  final List<QuestionOption> options;
  final String correctAnswer;
  final double numericTolerance;
  final LocalizedText solution;

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      number: (json['number'] as num).toInt(),
      subject: SubjectName.fromValue(json['subject'] as String?),
      topic: (json['topic'] as String?)?.trim().isNotEmpty == true
          ? (json['topic'] as String).trim()
          : 'General',
      difficulty: Difficulty.fromValue(json['difficulty'] as String?),
      type: QuestionType.fromValue(json['type'] as String?),
      positiveMarks: json['positiveMarks'] as num,
      negativeMarks: (json['negativeMarks'] as num?) ?? 0,
      text: _parseLocalizedText(json['text']),
      diagram: json['diagram'] is Map<String, dynamic>
          ? DiagramSpec.fromJson(json['diagram'] as Map<String, dynamic>)
          : null,
      options: (json['options'] as List<dynamic>? ?? [])
          .map((o) => QuestionOption.fromJson(o as Map<String, dynamic>))
          .toList(),
      correctAnswer: (json['correctAnswer'] ?? '').toString(),
      numericTolerance: (json['numericTolerance'] as num?)?.toDouble() ?? 0.01,
      solution: json['solution'] != null
          ? _parseLocalizedText(json['solution'])
          : const {'en': ''},
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'subject': subject.value,
        'topic': topic,
        'difficulty': difficulty.value,
        'type': type.value,
        'positiveMarks': positiveMarks,
        'negativeMarks': negativeMarks,
        'text': text,
        if (diagram != null) 'diagram': diagram!.toJson(),
        if (options.isNotEmpty)
          'options': options.map((o) => o.toJson()).toList(),
        'correctAnswer': correctAnswer,
        'numericTolerance': numericTolerance,
        'solution': solution,
      };
}

class MockTest {
  MockTest({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.examType = ExamType.jeeMain,
    String? code,
    required this.durationSec,
    List<SubjectName>? subjects,
    this.languages = const ['en'],
    this.markingSummary,
    this.difficulty = Difficulty.medium,
    this.maxViolationsBeforeAutoSubmit = 5,
    this.description,
    this.syllabusTags = const [],
    num? benchmarkMean,
    num? benchmarkStdDev,
    required this.questions,
  })  : code = (code != null && code.isNotEmpty) ? code : id,
        subjects = (subjects != null && subjects.isNotEmpty)
            ? subjects
            : _deriveSubjects(questions),
        benchmarkMean = benchmarkMean ??
            (_computeMaxMarks(questions) * 0.5).round(),
        benchmarkStdDev = benchmarkStdDev ??
            ((_computeMaxMarks(questions) * 0.25).round() < 1
                ? 1
                : (_computeMaxMarks(questions) * 0.25).round());

  final String id;
  final String title;
  final String subtitle;
  final ExamType examType;
  final String code;
  final int durationSec;
  final List<SubjectName> subjects;
  final List<String> languages;
  final String? markingSummary;
  final Difficulty difficulty;
  final int maxViolationsBeforeAutoSubmit;
  final String? description;
  final List<String> syllabusTags;
  final num benchmarkMean;
  final num benchmarkStdDev;
  final List<Question> questions;

  static num _computeMaxMarks(List<Question> qs) {
    num total = 0;
    for (final q in qs) {
      total += q.positiveMarks;
    }
    return total;
  }

  static List<SubjectName> _deriveSubjects(List<Question> qs) {
    final seen = <SubjectName>{};
    final out = <SubjectName>[];
    for (final q in qs) {
      if (seen.add(q.subject)) out.add(q.subject);
    }
    return out;
  }

  factory MockTest.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final questions = (json['questions'] as List<dynamic>? ?? [])
        .map((q) => Question.fromJson(q as Map<String, dynamic>))
        .toList();
    final maxMarks = _computeMaxMarks(questions);

    final rawSubjects = (json['subjects'] as List<dynamic>?)
        ?.map((s) => SubjectName.fromValue(s.toString()))
        .toList();
    final rawLanguages = (json['languages'] as List<dynamic>?)
        ?.map((l) => l.toString())
        .toList();

    return MockTest(
      id: id,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      examType: ExamType.fromValue(json['examType'] as String?),
      code: json['code'] as String? ?? id,
      durationSec: (json['durationSec'] as num).toInt(),
      subjects: rawSubjects,
      languages: (rawLanguages != null && rawLanguages.isNotEmpty)
          ? rawLanguages
          : const ['en'],
      markingSummary: json['markingSummary'] as String?,
      difficulty: Difficulty.fromValue(json['difficulty'] as String?),
      maxViolationsBeforeAutoSubmit:
          (json['maxViolationsBeforeAutoSubmit'] as num?)?.toInt() ?? 5,
      description: json['description'] as String?,
      syllabusTags: (json['syllabusTags'] as List<dynamic>? ?? [])
          .map((t) => t.toString())
          .toList(),
      benchmarkMean:
          (json['benchmarkMean'] as num?) ?? (maxMarks * 0.5).round(),
      benchmarkStdDev: (json['benchmarkStdDev'] as num?) ??
          ((maxMarks * 0.25).round() < 1 ? 1 : (maxMarks * 0.25).round()),
      questions: questions,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'examType': examType.value,
        'code': code,
        'durationSec': durationSec,
        'subjects': subjects.map((s) => s.value).toList(),
        'languages': languages,
        if (markingSummary != null) 'markingSummary': markingSummary,
        'difficulty': difficulty.value,
        'maxViolationsBeforeAutoSubmit': maxViolationsBeforeAutoSubmit,
        if (description != null) 'description': description,
        'syllabusTags': syllabusTags,
        'benchmarkMean': benchmarkMean,
        'benchmarkStdDev': benchmarkStdDev,
        'questions': questions.map((q) => q.toJson()).toList(),
      };
}
