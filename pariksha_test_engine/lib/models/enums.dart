/// Canonical enums mirroring `src/test-engine/types.ts` (v1.0.0).
library;

typedef LocalizedText = Map<String, String>;

enum ExamType {
  jeeMain('JEE_MAIN'),
  jeeAdv('JEE_ADV'),
  neetUg('NEET_UG');

  const ExamType(this.value);
  final String value;

  static ExamType fromValue(String? raw) {
    return switch (raw) {
      'JEE_ADV' => ExamType.jeeAdv,
      'NEET_UG' => ExamType.neetUg,
      _ => ExamType.jeeMain,
    };
  }
}

enum SubjectName {
  physics('Physics'),
  chemistry('Chemistry'),
  mathematics('Mathematics'),
  botany('Botany'),
  zoology('Zoology');

  const SubjectName(this.value);
  final String value;

  static SubjectName fromValue(String? raw) {
    return switch (raw) {
      'Chemistry' => SubjectName.chemistry,
      'Mathematics' => SubjectName.mathematics,
      'Botany' => SubjectName.botany,
      'Zoology' => SubjectName.zoology,
      _ => SubjectName.physics,
    };
  }
}

enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const Difficulty(this.value);
  final String value;

  static Difficulty fromValue(String? raw) {
    return switch (raw) {
      'Easy' => Difficulty.easy,
      'Hard' => Difficulty.hard,
      _ => Difficulty.medium,
    };
  }
}

enum QuestionType {
  mcq('MCQ'),
  numerical('NUMERICAL');

  const QuestionType(this.value);
  final String value;

  static QuestionType fromValue(String? raw) {
    return raw == 'NUMERICAL' ? QuestionType.numerical : QuestionType.mcq;
  }
}

enum QuestionStatus {
  notVisited('not_visited'),
  notAnswered('not_answered'),
  answered('answered'),
  marked('marked'),
  answeredMarked('answered_marked');

  const QuestionStatus(this.value);
  final String value;

  static QuestionStatus fromValue(String? raw) {
    return QuestionStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => QuestionStatus.notVisited,
    );
  }
}

enum ViolationType {
  fullscreenExit('FULLSCREEN_EXIT'),
  tabSwitch('TAB_SWITCH'),
  windowBlur('WINDOW_BLUR'),
  copyAttempt('COPY_ATTEMPT'),
  contextMenu('CONTEXT_MENU'),
  shortcutBlocked('SHORTCUT_BLOCKED'),
  cameraLost('CAMERA_LOST'),
  idleAnomaly('IDLE_ANOMALY'),
  autoTerminated('AUTO_TERMINATED');

  const ViolationType(this.value);
  final String value;

  static ViolationType fromValue(String? raw) {
    return ViolationType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ViolationType.windowBlur,
    );
  }
}

enum SeverityLevel {
  low('low'),
  medium('medium'),
  high('high'),
  critical('critical');

  const SeverityLevel(this.value);
  final String value;

  static SeverityLevel fromValue(String? raw) {
    return SeverityLevel.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SeverityLevel.low,
    );
  }
}

enum RiskLevel {
  low('low'),
  moderate('moderate'),
  high('high');

  const RiskLevel(this.value);
  final String value;

  static RiskLevel fromValue(String? raw) {
    return RiskLevel.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => RiskLevel.low,
    );
  }
}

enum ReviewStatus {
  pending('pending'),
  approved('approved'),
  flagged('flagged'),
  invalidated('invalidated');

  const ReviewStatus(this.value);
  final String value;

  static ReviewStatus fromValue(String? raw) {
    return ReviewStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ReviewStatus.pending,
    );
  }
}

enum AttemptStatus {
  completed('completed'),
  autoTerminated('auto_terminated'),
  forceSubmitted('force_submitted');

  const AttemptStatus(this.value);
  final String value;

  static AttemptStatus fromValue(String? raw) {
    return AttemptStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => AttemptStatus.completed,
    );
  }
}

enum QuestionOutcome {
  correct('correct'),
  incorrect('incorrect'),
  unattempted('unattempted');

  const QuestionOutcome(this.value);
  final String value;

  static QuestionOutcome fromValue(String? raw) {
    return QuestionOutcome.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => QuestionOutcome.unattempted,
    );
  }
}

enum TimeBucket {
  skipped('Skipped'),
  idealSolve('Ideal Solve'),
  slowCorrect('Slow Correct'),
  rushedMistake('Rushed Mistake'),
  slowTrap('Slow Trap');

  const TimeBucket(this.value);
  final String value;

  static TimeBucket fromValue(String? raw) {
    return TimeBucket.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => TimeBucket.skipped,
    );
  }
}
