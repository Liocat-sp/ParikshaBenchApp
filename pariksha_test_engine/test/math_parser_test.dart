import 'dart:math' as math;

import 'package:pariksha_test_engine/core/math_parser.dart';
import 'package:test/test.dart';

void main() {
  group('evaluateExpression', () {
    test('respects precedence, right-associative ^, and unary minus', () {
      expect(evaluateExpression('2 + 3 * 4', 0), 14);
      expect(evaluateExpression('2^3^2', 0), 512);
      expect(evaluateExpression('-x^2', 3), -9);
      expect(evaluateExpression('(-x)^2', 3), 9);
    });

    test('handles implicit multiplication without breaking function calls', () {
      expect(evaluateExpression('2x', 5), 10);
      expect(evaluateExpression('(x+1)(x-1)', 4), 15);
      expect(evaluateExpression('x(x+1)', 3), 12);
      expect(
        evaluateExpression('2sin(x)', math.pi / 6),
        closeTo(1.0, 1e-9),
      );
    });

    test('evaluates constants and domain-checked functions', () {
      expect(evaluateExpression('pi', 0), closeTo(math.pi, 1e-12));
      expect(evaluateExpression('tau', 0), closeTo(math.pi * 2, 1e-12));
      expect(evaluateExpression('ln(e)', 0), closeTo(1.0, 1e-12));
      expect(evaluateExpression('log(100)', 0), closeTo(2.0, 1e-12));
      expect(evaluateExpression('log2(8)', 0), closeTo(3.0, 1e-12));
      expect(evaluateExpression('cbrt(-27)', 0), closeTo(-3.0, 1e-9));
      expect(evaluateExpression('min(4, 2, 9)', 0), 2);
      expect(evaluateExpression('max(4, 2, 9)', 0), 9);
      expect(evaluateExpression('pow(2, 5)', 0), 32);
      expect(evaluateExpression('sec(0)', 0), closeTo(1.0, 1e-9));
      expect(evaluateExpression('cot(pi/4)', 0), closeTo(1.0, 1e-9));
    });

    test('returns NaN instead of throwing on domain/syntax errors', () {
      expect(evaluateExpression('1/0', 0).isNaN, isTrue);
      expect(evaluateExpression('ln(-1)', 0).isNaN, isTrue);
      expect(evaluateExpression('sqrt(-4)', 0).isNaN, isTrue);
      expect(evaluateExpression('2 + * 3', 0).isNaN, isTrue);
      expect(evaluateExpression('', 0).isNaN, isTrue);
    });
  });

  test('sampleFunctionSegments splits curve cleanly across discontinuity', () {
    final segments = sampleFunctionSegments('1/x', -4, 4, -5, 5, 280);
    expect(segments.length, greaterThanOrEqualTo(2));
  });
}
