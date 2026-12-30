import 'package:pariksha_test_engine/core/controller.dart';
import 'package:pariksha_test_engine/core/protocol.dart';
import 'package:pariksha_test_engine/models/diagram_spec.dart';
import 'package:pariksha_test_engine/models/enums.dart';
import 'package:pariksha_test_engine/models/test_models.dart';
import 'package:test/test.dart';

void main() {
  test('protocol version and channel match spec v1.0.0', () {
    expect(kEngineProtocolVersion, '1.0.0');
    expect(kEngineChannel, 'parikshabench:test-engine');
  });

  test('MockTest and DiagramSpec round-trip JSON cleanly', () {
    final json = <String, dynamic>{
      'id': 'mock_01',
      'title': 'JEE Mini Mock',
      'durationSec': 900,
      'questions': [
        {
          'id': 'q1',
          'number': 1,
          'subject': 'Physics',
          'type': 'MCQ',
          'positiveMarks': 4,
          'negativeMarks': 1,
          'text': {'en': 'Find acceleration.'},
          'diagram': {
            'kind': 'mechanics',
            'scene': 'incline',
            'params': {
              'angleDeg': 30,
              'massA': 'm',
              'forces': [
                {'label': 'f', 'dir': 'up_slope'}
              ],
            },
          },
          'options': [
            {'id': 'A', 'text': {'en': 'g/2'}},
            {'id': 'B', 'text': {'en': 'g'}},
          ],
          'correctAnswer': 'A',
        },
      ],
    };

    final testModel = MockTest.fromJson(json);
    expect(validateMockTest(testModel).valid, isTrue);
    expect(testModel.diagramCount, 1);
    expect(testModel.questions.first.diagram, isA<MechanicsDiagram>());

    final ctrl = ExamController(
      test: testModel,
      userId: 'u_9',
      candidateName: 'Riya',
      attemptId: 'att_fixed',
    );
    ctrl.saveAnswer('q1', 'A');
    final payload = ctrl.submit();
    final out = payload.toJson();

    expect(out.containsKey('attemptId'), isTrue);
    expect(out.containsKey('testId'), isTrue);
    expect(out.containsKey('userId'), isTrue);
    expect(out.containsKey('candidateName'), isTrue);
    expect(out.containsKey('status'), isTrue);
    expect(out.containsKey('language'), isTrue);
    expect(out.containsKey('answers'), isTrue);
    expect(out.containsKey('timings'), isTrue);
    expect(out.containsKey('events'), isTrue);
    expect(out.containsKey('timeTakenSec'), isTrue);
    expect(out.containsKey('analytics'), isTrue);
    expect(out.containsKey('integrityScore'), isTrue);
    expect(out.containsKey('riskLevel'), isTrue);
    expect(out.containsKey('submittedAtIso'), isTrue);
  });
}

extension on MockTest {
  int get diagramCount => questions.where((q) => q.diagram != null).length;
}
