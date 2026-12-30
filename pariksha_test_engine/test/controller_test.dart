import 'package:pariksha_test_engine/core/controller.dart';
import 'package:pariksha_test_engine/models/enums.dart';
import 'package:pariksha_test_engine/models/test_models.dart';
import 'package:test/test.dart';

void main() {
  MockTest buildTest({int durationSec = 5, int maxViolations = 2}) => MockTest(
        id: 't_ctrl',
        title: 'Controller Test',
        durationSec: durationSec,
        maxViolationsBeforeAutoSubmit: maxViolations,
        questions: const [
          Question(
            id: 'q1',
            number: 1,
            subject: SubjectName.physics,
            type: QuestionType.mcq,
            positiveMarks: 4,
            negativeMarks: 1,
            text: {'en': 'First'},
            options: [
              QuestionOption(id: 'A', text: {'en': 'Opt A'}),
              QuestionOption(id: 'B', text: {'en': 'Opt B'}),
            ],
            correctAnswer: 'A',
          ),
          Question(
            id: 'q2',
            number: 2,
            subject: SubjectName.chemistry,
            type: QuestionType.numerical,
            positiveMarks: 4,
            negativeMarks: 0,
            text: {'en': 'Second'},
            correctAnswer: '42',
          ),
        ],
      );

  test('initializes q0 not_answered and others not_visited', () {
    final c = ExamController(
      test: buildTest(),
      userId: 'u1',
      candidateName: 'Candidate',
      attemptId: 'att_1',
    );
    expect(c.state.currentIdx, 0);
    expect(c.state.statuses['q1'], QuestionStatus.notAnswered);
    expect(c.state.statuses['q2'], QuestionStatus.notVisited);
    expect(c.state.answers['q1'], isNull);
  });

  test('navigation, 4-way saveAnswer transitions, and clearAnswer', () {
    final c = ExamController(
      test: buildTest(),
      userId: 'u1',
      candidateName: 'Candidate',
    );

    c.saveAnswer('q1', 'A');
    expect(c.state.statuses['q1'], QuestionStatus.answered);

    c.saveAnswer('q1', 'A', markForReview: true);
    expect(c.state.statuses['q1'], QuestionStatus.answeredMarked);

    c.saveAnswer('q1', '   ', markForReview: true);
    expect(c.state.statuses['q1'], QuestionStatus.marked);
    expect(c.state.answers['q1'], isNull);

    c.saveAnswer('q1', '  ');
    expect(c.state.statuses['q1'], QuestionStatus.notAnswered);

    c.saveAnswer('q1', 'B');
    c.clearAnswer('q1');
    expect(c.state.answers['q1'], isNull);
    expect(c.state.statuses['q1'], QuestionStatus.notAnswered);

    c.navigate(1);
    expect(c.state.currentIdx, 1);
    expect(c.state.statuses['q2'], QuestionStatus.notAnswered);
  });

  test('tickTimer increments active question timing and auto-submits at 0', () {
    final c = ExamController(
      test: buildTest(durationSec: 2),
      userId: 'u1',
      candidateName: 'Candidate',
    );

    expect(c.tickTimer(), isFalse);
    expect(c.state.remainingSec, 1);
    expect(c.state.timings['q1'], 1);

    expect(c.tickTimer(), isTrue);
    expect(c.state.remainingSec, 0);
    expect(c.state.isSubmitted, isTrue);
    expect(c.state.submitStatus, AttemptStatus.completed);
  });

  test('auto-terminates when strikes reach maxViolationsBeforeAutoSubmit', () {
    final c = ExamController(
      test: buildTest(durationSec: 60, maxViolations: 2),
      userId: 'u1',
      candidateName: 'Candidate',
    );

    final r1 = c.recordViolation(
      type: ViolationType.tabSwitch,
      detail: 'Left app',
      durationAwaySec: 5,
    );
    expect(r1.autoTerminated, isFalse);

    final r2 = c.recordViolation(
      type: ViolationType.copyAttempt,
      detail: 'Copy attempted',
    );
    expect(r2.autoTerminated, isTrue);
    expect(r2.terminationEvent?.type, ViolationType.autoTerminated);

    final payload = c.submit();
    expect(payload.status, AttemptStatus.autoTerminated);
    expect(payload.events.length, 3);
  });
}
