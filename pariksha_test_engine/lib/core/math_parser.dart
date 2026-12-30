/// Safe recursive-descent math expression evaluator & discontinuity sampler.
/// ZERO eval(). Pure Dart — zero Flutter UI imports.
library;

import 'dart:math' as math;

class PlotSamplePoint {
  const PlotSamplePoint(this.x, this.y);
  final double x;
  final double y;
}

class PlotSegment {
  const PlotSegment(this.points);
  final List<PlotSamplePoint> points;
}

enum _TokType { number, ident, op, lparen, rparen, comma, eof }

class _Token {
  const _Token(this.type, this.lexeme, [this.numValue = 0]);
  final _TokType type;
  final String lexeme;
  final double numValue;
}

const Map<String, double> _kConstants = {
  'pi': math.pi,
  'e': math.e,
  'tau': math.pi * 2,
};

const Set<String> _kFunctions = {
  'sin',
  'cos',
  'tan',
  'asin',
  'acos',
  'atan',
  'sinh',
  'cosh',
  'tanh',
  'exp',
  'ln',
  'log',
  'log2',
  'sqrt',
  'cbrt',
  'abs',
  'floor',
  'ceil',
  'round',
  'sign',
  'min',
  'max',
  'pow',
  'sec',
  'csc',
  'cot',
};

bool _isDigit(int code) => code >= 48 && code <= 57;
bool _isAlpha(int code) =>
    (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || code == 95;
bool _isSpace(int code) =>
    code == 32 || code == 9 || code == 10 || code == 13;

List<_Token> _tokenize(String raw) {
  final tokens = <_Token>[];
  var i = 0;
  final n = raw.length;

  while (i < n) {
    final c = raw.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }

    // Number literal (supports decimals & scientific notation like 1e-3)
    if (_isDigit(c) || (c == 46 && i + 1 < n && _isDigit(raw.codeUnitAt(i + 1)))) {
      final start = i;
      var hasDot = false;
      while (i < n) {
        final ch = raw.codeUnitAt(i);
        if (_isDigit(ch)) {
          i++;
        } else if (ch == 46 && !hasDot) {
          hasDot = true;
          i++;
        } else {
          break;
        }
      }
      // Scientific notation
      if (i < n && (raw.codeUnitAt(i) == 101 || raw.codeUnitAt(i) == 69)) {
        var j = i + 1;
        if (j < n && (raw.codeUnitAt(j) == 43 || raw.codeUnitAt(j) == 45)) j++;
        if (j < n && _isDigit(raw.codeUnitAt(j))) {
          i = j;
          while (i < n && _isDigit(raw.codeUnitAt(i))) {
            i++;
          }
        }
      }
      final val = double.tryParse(raw.substring(start, i)) ?? double.nan;
      tokens.add(_Token(_TokType.number, raw.substring(start, i), val));
      continue;
    }

    // Identifier (function, constant, or variable)
    if (_isAlpha(c)) {
      final start = i;
      while (i < n &&
          (_isAlpha(raw.codeUnitAt(i)) || _isDigit(raw.codeUnitAt(i)))) {
        i++;
      }
      tokens.add(_Token(_TokType.ident, raw.substring(start, i)));
      continue;
    }

    switch (c) {
      case 43: // +
      case 45: // -
      case 42: // *
      case 47: // /
      case 94: // ^
        tokens.add(_Token(_TokType.op, raw[i]));
        i++;
      case 40: // (
        tokens.add(const _Token(_TokType.lparen, '('));
        i++;
      case 41: // )
        tokens.add(const _Token(_TokType.rparen, ')'));
        i++;
      case 44: // ,
        tokens.add(const _Token(_TokType.comma, ','));
        i++;
      default:
        // Unknown character -> produce invalid token by throwing internally
        throw FormatException('Unexpected character: ${raw[i]}');
    }
  }

  return _insertImplicitMultiplication(tokens)..add(const _Token(_TokType.eof, ''));
}

/// Inserts `*` for `2x`, `2sin(x)`, `(x+1)(x-1)`, `x(x+1)` while NOT inserting
/// `*` between a known function name and `(`.
List<_Token> _insertImplicitMultiplication(List<_Token> raw) {
  if (raw.length < 2) return raw;
  final out = <_Token>[];

  for (var i = 0; i < raw.length; i++) {
    final cur = raw[i];
    out.add(cur);
    if (i + 1 >= raw.length) break;
    final next = raw[i + 1];

    final curEndsValue = cur.type == _TokType.number ||
        cur.type == _TokType.rparen ||
        cur.type == _TokType.ident;
    final nextStartsValue = next.type == _TokType.number ||
        next.type == _TokType.lparen ||
        next.type == _TokType.ident;

    if (!curEndsValue || !nextStartsValue) continue;

    // Never insert * between a function name and its opening paren.
    if (cur.type == _TokType.ident &&
        next.type == _TokType.lparen &&
        _kFunctions.contains(cur.lexeme.toLowerCase())) {
      continue;
    }

    out.add(const _Token(_TokType.op, '*'));
  }

  return out;
}

double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
double _tanh(double x) {
  final ePos = math.exp(x);
  final eNeg = math.exp(-x);
  return (ePos - eNeg) / (ePos + eNeg);
}

double _evalFunction(String name, List<double> args) {
  if (args.isEmpty) return double.nan;
  final a = args[0];
  final b = args.length > 1 ? args[1] : double.nan;

  return switch (name) {
    'sin' => math.sin(a),
    'cos' => math.cos(a),
    'tan' => math.tan(a),
    'asin' => math.asin(a),
    'acos' => math.acos(a),
    'atan' => math.atan(a),
    'sinh' => _sinh(a),
    'cosh' => _cosh(a),
    'tanh' => _tanh(a),
    'exp' => math.exp(a),
    'ln' => a > 0 ? math.log(a) : double.nan,
    'log' => a > 0 ? math.log(a) / math.ln10 : double.nan,
    'log2' => a > 0 ? math.log(a) / math.ln2 : double.nan,
    'sqrt' => a >= 0 ? math.sqrt(a) : double.nan,
    'cbrt' => a < 0 ? -math.pow(-a, 1 / 3).toDouble() : math.pow(a, 1 / 3).toDouble(),
    'abs' => a.abs(),
    'floor' => a.floorToDouble(),
    'ceil' => a.ceilToDouble(),
    'round' => a.roundToDouble(),
    'sign' => a.isNaN ? double.nan : (a > 0 ? 1.0 : (a < 0 ? -1.0 : 0.0)),
    'min' => args.reduce(math.min),
    'max' => args.reduce(math.max),
    'pow' => args.length >= 2 ? math.pow(a, b).toDouble() : double.nan,
    'sec' => () {
        final c = math.cos(a);
        return c.abs() < 1e-12 ? double.nan : 1.0 / c;
      }(),
    'csc' => () {
        final s = math.sin(a);
        return s.abs() < 1e-12 ? double.nan : 1.0 / s;
      }(),
    'cot' => () {
        final s = math.sin(a);
        return s.abs() < 1e-12 ? double.nan : math.cos(a) / s;
      }(),
    _ => double.nan,
  };
}

class _Parser {
  _Parser(this._tokens, this._x);

  final List<_Token> _tokens;
  final double _x;
  var _pos = 0;

  _Token get _peek => _tokens[_pos];
  _Token _consume() => _tokens[_pos++];

  double parseExpression() {
    var left = _parseTerm();
    while (_peek.type == _TokType.op &&
        (_peek.lexeme == '+' || _peek.lexeme == '-')) {
      final op = _consume().lexeme;
      final right = _parseTerm();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double _parseTerm() {
    var left = _parseUnary();
    while (_peek.type == _TokType.op &&
        (_peek.lexeme == '*' || _peek.lexeme == '/')) {
      final op = _consume().lexeme;
      final right = _parseUnary();
      if (op == '*') {
        left = left * right;
      } else {
        left = right == 0 ? double.nan : left / right;
      }
    }
    return left;
  }

  /// Unary +/- binds looser than `^`, so `-x^2 == -(x^2)`.
  double _parseUnary() {
    if (_peek.type == _TokType.op && _peek.lexeme == '+') {
      _consume();
      return _parseUnary();
    }
    if (_peek.type == _TokType.op && _peek.lexeme == '-') {
      _consume();
      return -_parseUnary();
    }
    return _parsePower();
  }

  /// Right-associative exponentiation: `2^3^2 == 2^(3^2) == 512`.
  double _parsePower() {
    final base = _parsePrimary();
    if (_peek.type == _TokType.op && _peek.lexeme == '^') {
      _consume();
      final exponent = _parseUnary();
      return math.pow(base, exponent).toDouble();
    }
    return base;
  }

  double _parsePrimary() {
    final tok = _peek;

    if (tok.type == _TokType.number) {
      _consume();
      return tok.numValue;
    }

    if (tok.type == _TokType.ident) {
      _consume();
      final lower = tok.lexeme.toLowerCase();

      if (lower == 'x') return _x;
      if (_kConstants.containsKey(lower)) return _kConstants[lower]!;

      if (_kFunctions.contains(lower) && _peek.type == _TokType.lparen) {
        _consume(); // (
        final args = <double>[];
        if (_peek.type != _TokType.rparen) {
          args.add(parseExpression());
          while (_peek.type == _TokType.comma) {
            _consume();
            args.add(parseExpression());
          }
        }
        if (_peek.type == _TokType.rparen) {
          _consume();
        } else {
          return double.nan;
        }
        return _evalFunction(lower, args);
      }

      return double.nan;
    }

    if (tok.type == _TokType.lparen) {
      _consume();
      final val = parseExpression();
      if (_peek.type == _TokType.rparen) {
        _consume();
        return val;
      }
      return double.nan;
    }

    return double.nan;
  }
}

/// Evaluates [expression] at [x]. Returns `double.nan` on syntax/domain errors; never throws.
double evaluateExpression(String expression, double x) {
  final trimmed = expression.trim();
  if (trimmed.isEmpty) return double.nan;
  try {
    final tokens = _tokenize(trimmed);
    final parser = _Parser(tokens, x);
    final result = parser.parseExpression();
    if (parser._peek.type != _TokType.eof) return double.nan;
    return result.isFinite ? result : double.nan;
  } catch (_) {
    return double.nan;
  }
}

/// Discontinuity-aware function sampler matching `sampleFunctionSegments` in web.
List<PlotSegment> sampleFunctionSegments(
  String expr,
  double xMin,
  double xMax,
  double yMin,
  double yMax, [
  int samples = 280,
]) {
  final count = math.max(10, samples);
  final ySpan = math.max(1.0, yMax - yMin);
  final segments = <PlotSegment>[];
  var current = <PlotSamplePoint>[];
  double? prevY;

  for (var i = 0; i <= count; i++) {
    final x = xMin + ((xMax - xMin) * i) / count;
    final y = evaluateExpression(expr, x);

    if (!y.isFinite || y.abs() > 1e6) {
      if (current.length > 1) segments.add(PlotSegment(current));
      current = <PlotSamplePoint>[];
      prevY = null;
      continue;
    }

    if (prevY != null) {
      final dy = (y - prevY).abs();
      final crossedSignRelativeToMin =
          (y - yMin) * (prevY - yMin) < 0 && dy > ySpan * 1.4;
      if (crossedSignRelativeToMin || dy > ySpan * 2.1) {
        if (current.length > 1) segments.add(PlotSegment(current));
        current = <PlotSamplePoint>[];
      }
    }

    current.add(PlotSamplePoint(x, y));
    prevY = y;
  }

  if (current.length > 1) segments.add(PlotSegment(current));
  return segments;
}
