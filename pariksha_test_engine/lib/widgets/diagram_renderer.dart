import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/math_parser.dart';
import '../models/diagram_spec.dart';
import 'theme_tokens.dart';

Color _parseHexColor(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceFirst('#', '');
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  if (clean.length == 8) {
    final val = int.tryParse(clean, radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

void _drawText(
  Canvas canvas,
  String text,
  Offset offset, {
  Color color = ParikshaColors.ink,
  double fontSize = 11.5,
  FontWeight fontWeight = FontWeight.w600,
  String? fontFamily,
  TextAlign align = TextAlign.left,
  Color? haloColor,
}) {
  final style = TextStyle(
    color: color,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontFamily: fontFamily,
  );

  if (haloColor != null) {
    final haloPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..color = haloColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final dx = switch (align) {
      TextAlign.center => offset.dx - haloPainter.width / 2,
      TextAlign.right || TextAlign.end => offset.dx - haloPainter.width,
      _ => offset.dx,
    };
    haloPainter.paint(canvas, Offset(dx, offset.dy - haloPainter.height / 2));
  }

  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout();
  final dx = switch (align) {
    TextAlign.center => offset.dx - tp.width / 2,
    TextAlign.right || TextAlign.end => offset.dx - tp.width,
    _ => offset.dx,
  };
  tp.paint(canvas, Offset(dx, offset.dy - tp.height / 2));
}

void _drawDashedLine(
  Canvas canvas,
  Offset p1,
  Offset p2,
  Paint paint, {
  double dash = 5,
  double gap = 4,
}) {
  final dx = p2.dx - p1.dx;
  final dy = p2.dy - p1.dy;
  final dist = math.sqrt(dx * dx + dy * dy);
  if (dist == 0) return;
  final ux = dx / dist;
  final uy = dy / dist;
  var traveled = 0.0;
  while (traveled < dist) {
    final end = math.min(traveled + dash, dist);
    canvas.drawLine(
      Offset(p1.dx + ux * traveled, p1.dy + uy * traveled),
      Offset(p1.dx + ux * end, p1.dy + uy * end),
      paint,
    );
    traveled += dash + gap;
  }
}

void _drawArrowHead(
  Canvas canvas,
  Offset from,
  Offset tip,
  Color color, {
  double size = 8,
}) {
  final angle = math.atan2(tip.dy - from.dy, tip.dx - from.dx);
  final path = Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(
      tip.dx - size * math.cos(angle - math.pi / 6),
      tip.dy - size * math.sin(angle - math.pi / 6),
    )
    ..lineTo(
      tip.dx - size * math.cos(angle + math.pi / 6),
      tip.dy - size * math.sin(angle + math.pi / 6),
    )
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

void _drawArrowLine(
  Canvas canvas,
  Offset from,
  Offset to,
  Paint paint, {
  double headSize = 8,
}) {
  canvas.drawLine(from, to, paint);
  _drawArrowHead(canvas, from, to, paint.color, size: headSize);
}

/// Procedural vector diagram widget supporting all 7 `DiagramSpec` kinds.
/// Matches `DiagramRenderer.tsx` layout geometry closely without image files.
class DiagramRenderer extends StatelessWidget {
  const DiagramRenderer({
    super.key,
    required this.spec,
    this.maxHeight = 305,
  });

  final DiagramSpec spec;
  final double maxHeight;

  (double, double) _viewBoxSize() {
    return switch (spec) {
      FunctionPlotDiagram() => (540, 315),
      CircuitDiagram(:final width, :final height) => (width ?? 520, height ?? 260),
      MechanicsDiagram() => (520, 280),
      OpticsDiagram() => (540, 260),
      GeometryDiagram() => (500, 280),
      ChemistryDiagram() => (500, 250),
      BiologyDiagram(:final mode) =>
        mode == BiologyMode.punnett ? (420, 250) : (540, 240),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (vw, vh) = _viewBoxSize();
    final aspect = vw / vh;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ParikshaColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ParikshaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (spec.title != null && spec.title!.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      spec.title!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ParikshaColors.muted,
                      ),
                    ),
                  ),
                  const Text(
                    'Vector schematic',
                    style: TextStyle(
                      fontSize: 11,
                      color: ParikshaColors.muted,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: AspectRatio(
                  aspectRatio: aspect,
                  child: CustomPaint(
                    painter: _buildPainter(vw, vh),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
            if (spec.caption != null && spec.caption!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                spec.caption!,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: ParikshaColors.muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  CustomPainter _buildPainter(double vw, double vh) {
    return switch (spec) {
      FunctionPlotDiagram s => _FunctionPlotPainter(s, vw, vh),
      CircuitDiagram s => _CircuitPainter(s, vw, vh),
      MechanicsDiagram s => _MechanicsPainter(s, vw, vh),
      OpticsDiagram s => _OpticsPainter(s, vw, vh),
      GeometryDiagram s => _GeometryPainter(s, vw, vh),
      ChemistryDiagram s => _ChemistryPainter(s, vw, vh),
      BiologyDiagram s => _BiologyPainter(s, vw, vh),
    };
  }
}

abstract class _ScaledDiagramPainter extends CustomPainter {
  const _ScaledDiagramPainter(this.vw, this.vh);
  final double vw;
  final double vh;

  void paintLogical(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / vw;
    final scaleY = size.height / vh;
    final scale = math.min(scaleX, scaleY);
    final dx = (size.width - vw * scale) / 2;
    final dy = (size.height - vh * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);
    paintLogical(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScaledDiagramPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 1. Function Plot (540 x 315)
// ---------------------------------------------------------------------------

class _FunctionPlotPainter extends _ScaledDiagramPainter {
  const _FunctionPlotPainter(this.spec, double vw, double vh) : super(vw, vh);
  final FunctionPlotDiagram spec;

  double _niceStep(double span, double divisor) {
    final raw = span / divisor;
    if (raw <= 0) return 1;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final norm = (raw / mag).round();
    return math.max(0.5, norm * mag);
  }

  @override
  void paintLogical(Canvas canvas) {
    const padLeft = 56.0;
    const padTop = 38.0;
    const padRight = 28.0;
    const padBottom = 42.0;
    final plotW = vw - padLeft - padRight;
    final plotH = vh - padTop - padBottom;

    final xMin = spec.xRange[0];
    final xMax = spec.xRange[1];
    final yMin = spec.yRange[0];
    final yMax = spec.yRange[1];
    final xSpan = (xMax - xMin).abs() < 1e-9 ? 1.0 : xMax - xMin;
    final ySpan = (yMax - yMin).abs() < 1e-9 ? 1.0 : yMax - yMin;

    double sx(double x) => padLeft + ((x - xMin) / xSpan) * plotW;
    double sy(double y) => padTop + plotH - ((y - yMin) / ySpan) * plotH;

    final stepX = spec.gridStep?.x ?? _niceStep(xSpan, 6);
    final stepY = spec.gridStep?.y ?? _niceStep(ySpan, 5);

    final plotRect = Rect.fromLTWH(padLeft, padTop, plotW, plotH);
    canvas.drawRect(plotRect, Paint()..color = const Color(0xFFFAFBFC));
    canvas.drawRect(
      plotRect,
      Paint()
        ..color = ParikshaColors.grid
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final gridPaint = Paint()
      ..color = ParikshaColors.grid
      ..strokeWidth = 1;

    for (var x = (xMin / stepX).ceil() * stepX; x <= xMax + 1e-9; x += stepX) {
      final px = sx(x);
      canvas.drawLine(Offset(px, padTop), Offset(px, padTop + plotH), gridPaint);
      final label = (x - x.round()).abs() < 1e-4 ? '${x.round()}' : x.toStringAsFixed(1);
      _drawText(
        canvas,
        label,
        Offset(px, padTop + plotH + 13),
        color: ParikshaColors.muted,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        fontFamily: 'monospace',
        align: TextAlign.center,
      );
    }
    for (var y = (yMin / stepY).ceil() * stepY; y <= yMax + 1e-9; y += stepY) {
      final py = sy(y);
      canvas.drawLine(Offset(padLeft, py), Offset(padLeft + plotW, py), gridPaint);
      final label = (y - y.round()).abs() < 1e-4 ? '${y.round()}' : y.toStringAsFixed(1);
      _drawText(
        canvas,
        label,
        Offset(padLeft - 10, py),
        color: ParikshaColors.muted,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        fontFamily: 'monospace',
        align: TextAlign.right,
      );
    }

    final axisXPos = (yMin <= 0 && yMax >= 0) ? sy(0) : padTop + plotH;
    final axisYPos = (xMin <= 0 && xMax >= 0) ? sx(0) : padLeft;

    final axisPaint = Paint()
      ..color = ParikshaColors.ink
      ..strokeWidth = 1.4;
    _drawArrowLine(canvas, Offset(padLeft, axisXPos), Offset(padLeft + plotW + 10, axisXPos), axisPaint, headSize: 7);
    _drawArrowLine(canvas, Offset(axisYPos, padTop + plotH), Offset(axisYPos, padTop - 10), axisPaint, headSize: 7);

    _drawText(
      canvas,
      spec.xLabel ?? 'x',
      Offset(padLeft + plotW, vh - 10),
      fontSize: 12,
      fontWeight: FontWeight.w600,
      align: TextAlign.right,
    );
    _drawText(
      canvas,
      spec.yLabel ?? 'y',
      Offset(padLeft - 10, padTop - 16),
      fontSize: 12,
      fontWeight: FontWeight.w600,
      align: TextAlign.right,
    );

    const palette = [
      ParikshaColors.brand,
      ParikshaColors.danger,
      ParikshaColors.ok,
      ParikshaColors.warn,
    ];

    // Clipped plot region
    canvas.save();
    canvas.clipRect(plotRect);

    // Asymptotes
    final asymPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2;
    for (final a in spec.asymptotes ?? const <PlotAsymptote>[]) {
      if (a.x != null) {
        _drawDashedLine(canvas, Offset(sx(a.x!), padTop), Offset(sx(a.x!), padTop + plotH), asymPaint);
      } else if (a.y != null) {
        _drawDashedLine(canvas, Offset(padLeft, sy(a.y!)), Offset(padLeft + plotW, sy(a.y!)), asymPaint);
      }
    }

    // Shaded areas under curves
    for (var i = 0; i < spec.curves.length; i++) {
      final curve = spec.curves[i];
      final fill = curve.fillArea;
      if (fill == null) continue;
      final fillColor = _parseHexColor(fill.color, palette[i % palette.length]);
      final path = Path()..moveTo(sx(fill.from), sy(0));
      const steps = 80;
      for (var s = 0; s <= steps; s++) {
        final x = fill.from + ((fill.to - fill.from) * s) / steps;
        final y = evaluateExpression(curve.expr, x);
        if (y.isFinite) path.lineTo(sx(x), sy(y));
      }
      path
        ..lineTo(sx(fill.to), sy(0))
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = fillColor.withValues(alpha: fill.opacity ?? 0.14),
      );
    }

    // Curves (discontinuity-aware)
    for (var i = 0; i < spec.curves.length; i++) {
      final curve = spec.curves[i];
      final color = _parseHexColor(curve.color, palette[i % palette.length]);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = curve.strokeWidth ?? 2.2
        ..strokeJoin = StrokeJoin.round;

      final segments = sampleFunctionSegments(curve.expr, xMin, xMax, yMin, yMax, 280);
      for (final seg in segments) {
        if (curve.dashed) {
          for (var j = 1; j < seg.points.length; j += 2) {
            final p0 = seg.points[j - 1];
            final p1 = seg.points[j];
            canvas.drawLine(Offset(sx(p0.x), sy(p0.y)), Offset(sx(p1.x), sy(p1.y)), paint);
          }
        } else {
          final path = Path();
          for (var j = 0; j < seg.points.length; j++) {
            final pt = seg.points[j];
            if (j == 0) {
              path.moveTo(sx(pt.x), sy(pt.y));
            } else {
              path.lineTo(sx(pt.x), sy(pt.y));
            }
          }
          canvas.drawPath(path, paint);
        }
      }
    }

    canvas.restore();

    // Marked points
    for (final pt in spec.points ?? const <PlotPoint>[]) {
      final px = sx(pt.x);
      final py = sy(pt.y);
      _drawDashedLine(
        canvas,
        Offset(px, axisXPos),
        Offset(px, py),
        Paint()
          ..color = const Color(0xFF94A3B8)
          ..strokeWidth = 1,
        dash: 3,
        gap: 3,
      );
      canvas.drawCircle(
        Offset(px, py),
        4.2,
        Paint()..color = _parseHexColor(pt.color, ParikshaColors.danger),
      );
      canvas.drawCircle(
        Offset(px, py),
        4.2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      if (pt.label != null && pt.label!.isNotEmpty) {
        _drawText(
          canvas,
          pt.label!,
          Offset(px + 8, py + 12),
          fontSize: 11,
          fontFamily: 'monospace',
          haloColor: Colors.white,
        );
      }
    }

    // Horizontal legend strip above grid
    final labeled = <({PlotCurve curve, Color color})>[];
    for (var i = 0; i < spec.curves.length; i++) {
      final c = spec.curves[i];
      if (c.label != null && c.label!.isNotEmpty) {
        labeled.add((
          curve: c,
          color: _parseHexColor(c.color, palette[i % palette.length]),
        ));
      }
    }
    for (var i = 0; i < labeled.length; i++) {
      final item = labeled[i];
      final baseX = padLeft + plotW - (labeled.length - 1 - i) * 145;
      final lp = Paint()
        ..color = item.color
        ..strokeWidth = 2.2;
      if (item.curve.dashed) {
        _drawDashedLine(canvas, Offset(baseX - 124, 15), Offset(baseX - 108, 15), lp, dash: 4, gap: 2);
      } else {
        canvas.drawLine(Offset(baseX - 124, 15), Offset(baseX - 108, 15), lp);
      }
      _drawText(
        canvas,
        item.curve.label!,
        Offset(baseX - 102, 15),
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        fontFamily: 'monospace',
      );
    }
  }
}

// ---------------------------------------------------------------------------
// 2. Circuit (default 520 x 260)
// ---------------------------------------------------------------------------

class _CircuitPainter extends _ScaledDiagramPainter {
  const _CircuitPainter(this.spec, double vw, double vh) : super(vw, vh);
  final CircuitDiagram spec;

  @override
  void paintLogical(Canvas canvas) {
    final wirePaint = Paint()
      ..color = ParikshaColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;

    for (final el in spec.elements) {
      final x1 = el.from[0];
      final y1 = el.from[1];
      final x2 = el.to[0];
      final y2 = el.to[1];
      final dx = x2 - x1;
      final dy = y2 - y1;
      final len = math.sqrt(dx * dx + dy * dy);
      final angle = math.atan2(dy, dx);
      final mid = len / 2;
      final bodyLen = math.min(len * 0.56, 56.0);

      canvas.save();
      canvas.translate(x1, y1);
      canvas.rotate(angle);

      switch (el.type) {
        case CircuitElementType.wire:
          canvas.drawLine(Offset.zero, Offset(len, 0), wirePaint);
        case CircuitElementType.resistor:
          final start = (len - bodyLen) / 2;
          final step = bodyLen / 6;
          final zig = Path()
            ..moveTo(0, 0)
            ..lineTo(start, 0)
            ..lineTo(start + step * 0.5, -8)
            ..lineTo(start + step * 1.5, 8)
            ..lineTo(start + step * 2.5, -8)
            ..lineTo(start + step * 3.5, 8)
            ..lineTo(start + step * 4.5, -8)
            ..lineTo(start + step * 5.5, 8)
            ..lineTo(start + bodyLen, 0)
            ..lineTo(len, 0);
          canvas.drawPath(zig, wirePaint);
        case CircuitElementType.capacitor:
          final capPaint = Paint()
            ..color = ParikshaColors.brand
            ..strokeWidth = 2.4;
          canvas.drawLine(Offset.zero, Offset(mid - 6, 0), wirePaint);
          canvas.drawLine(Offset(mid - 6, -15), Offset(mid - 6, 15), capPaint);
          canvas.drawLine(Offset(mid + 6, -15), Offset(mid + 6, 15), capPaint);
          canvas.drawLine(Offset(mid + 6, 0), Offset(len, 0), wirePaint);
        case CircuitElementType.inductor:
          final start = (len - bodyLen) / 2;
          final r = bodyLen / 8;
          canvas.drawLine(Offset.zero, Offset(start, 0), wirePaint);
          for (var i = 0; i < 4; i++) {
            final cx = start + r + i * 2 * r;
            canvas.drawArc(
              Rect.fromCircle(center: Offset(cx, 0), radius: r),
              math.pi,
              math.pi,
              false,
              wirePaint,
            );
          }
          canvas.drawLine(Offset(start + bodyLen, 0), Offset(len, 0), wirePaint);
        case CircuitElementType.battery:
          final longX = el.reversePolarity ? mid + 5 : mid - 5;
          final shortX = el.reversePolarity ? mid - 5 : mid + 5;
          canvas.drawLine(Offset.zero, Offset(mid - 5, 0), wirePaint);
          canvas.drawLine(Offset(longX, -17), Offset(longX, 17), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
          canvas.drawLine(Offset(shortX, -9), Offset(shortX, 9), Paint()..color = ParikshaColors.danger..strokeWidth = 3.2);
          _drawText(canvas, '+', Offset(longX + (el.reversePolarity ? 9 : -9), -12), fontSize: 12, fontWeight: FontWeight.w700, align: TextAlign.center);
          canvas.drawLine(Offset(mid + 5, 0), Offset(len, 0), wirePaint);
        case CircuitElementType.ammeter:
        case CircuitElementType.voltmeter:
          final letter = el.type == CircuitElementType.ammeter ? 'A' : 'V';
          canvas.drawLine(Offset.zero, Offset(mid - 15, 0), wirePaint);
          canvas.drawCircle(Offset(mid, 0), 15, Paint()..color = Colors.white);
          canvas.drawCircle(Offset(mid, 0), 15, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 1.8);
          canvas.save();
          canvas.translate(mid, 0);
          canvas.rotate(-angle);
          _drawText(canvas, letter, Offset.zero, color: ParikshaColors.brand, fontSize: 12, fontWeight: FontWeight.w700, align: TextAlign.center);
          canvas.restore();
          canvas.drawLine(Offset(mid + 15, 0), Offset(len, 0), wirePaint);
        case CircuitElementType.circuitSwitch:
          canvas.drawLine(Offset.zero, Offset(mid - 14, 0), wirePaint);
          canvas.drawCircle(Offset(mid - 14, 0), 3, Paint()..color = Colors.white);
          canvas.drawCircle(Offset(mid - 14, 0), 3, Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 1.5);
          canvas.drawLine(Offset(mid - 12, -1), Offset(mid + 12, -12), Paint()..color = ParikshaColors.warn..strokeWidth = 2);
          canvas.drawCircle(Offset(mid + 14, 0), 3, Paint()..color = Colors.white);
          canvas.drawCircle(Offset(mid + 14, 0), 3, Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 1.5);
          canvas.drawLine(Offset(mid + 14, 0), Offset(len, 0), wirePaint);
        case CircuitElementType.diode:
          canvas.drawLine(Offset.zero, Offset(mid - 10, 0), wirePaint);
          final tri = Path()
            ..moveTo(mid - 10, -10)
            ..lineTo(mid - 10, 10)
            ..lineTo(mid + 10, 0)
            ..close();
          canvas.drawPath(tri, Paint()..color = Colors.white);
          canvas.drawPath(tri, wirePaint);
          canvas.drawLine(Offset(mid + 10, -10), Offset(mid + 10, 10), Paint()..color = ParikshaColors.ink..strokeWidth = 2.2);
          canvas.drawLine(Offset(mid + 10, 0), Offset(len, 0), wirePaint);
      }

      if (el.currentArrow) {
        final ax = len * 0.24;
        final ap = Path()
          ..moveTo(ax - 4, -4)
          ..lineTo(ax + 4, 0)
          ..lineTo(ax - 4, 4);
        canvas.drawPath(ap, Paint()..color = ParikshaColors.danger..style = PaintingStyle.stroke..strokeWidth = 1.6);
      }

      canvas.restore();

      if ((el.label ?? '').isNotEmpty || (el.value ?? '').isNotEmpty) {
        final isHoriz = dy.abs() < dx.abs();
        final lx = isHoriz ? (x1 + x2) / 2 : (x1 + x2) / 2 + 22;
        final ly = isHoriz ? (y1 + y2) / 2 - 18 : (y1 + y2) / 2;
        final txt = '${el.label ?? ''}${(el.label != null && el.value != null) ? ' = ' : ''}${el.value ?? ''}';
        _drawText(
          canvas,
          txt,
          Offset(lx, ly),
          fontSize: 11.5,
          fontFamily: 'monospace',
          align: isHoriz ? TextAlign.center : TextAlign.left,
        );
      }
    }

    for (final g in spec.grounds ?? const <List<double>>[]) {
      final x = g[0];
      final y = g[1];
      canvas.drawLine(Offset(x, y), Offset(x, y + 12), wirePaint);
      canvas.drawLine(Offset(x - 12, y + 12), Offset(x + 12, y + 12), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
      canvas.drawLine(Offset(x - 8, y + 17), Offset(x + 8, y + 17), Paint()..color = ParikshaColors.ink..strokeWidth = 1.6);
      canvas.drawLine(Offset(x - 4, y + 22), Offset(x + 4, y + 22), Paint()..color = ParikshaColors.ink..strokeWidth = 1.4);
    }

    for (final n in spec.nodes ?? const <CircuitNode>[]) {
      final x = n.pos[0];
      final y = n.pos[1];
      if (n.dot != false) {
        canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = ParikshaColors.ink);
      }
      if (n.label != null && n.label!.isNotEmpty) {
        _drawText(canvas, n.label!, Offset(x + 6, y - 9), color: ParikshaColors.brand, fontSize: 11.5, fontWeight: FontWeight.w700, fontFamily: 'monospace');
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 3. Mechanics (520 x 280)
// ---------------------------------------------------------------------------

class _MechanicsPainter extends _ScaledDiagramPainter {
  const _MechanicsPainter(this.spec, double vw, double vh) : super(vw, vh);
  final MechanicsDiagram spec;

  @override
  void paintLogical(Canvas canvas) {
    final p = spec.params;
    switch (spec.scene) {
      case MechanicsScene.incline:
        _paintIncline(canvas, p);
      case MechanicsScene.atwood:
        _paintAtwood(canvas, p);
      case MechanicsScene.pendulum:
        _paintPendulum(canvas, p);
      case MechanicsScene.projectile:
        _paintProjectile(canvas, p);
      case MechanicsScene.springBlock:
        _paintSpringBlock(canvas, p);
    }
  }

  void _paintIncline(Canvas canvas, MechanicsParams p) {
    final deg = p.angleDeg ?? 30;
    final theta = deg * math.pi / 180;
    const bx = 90.0;
    const by = 235.0;
    const baseLen = 300.0;
    final h = math.min(180.0, math.tan(theta) * baseLen);
    final topX = bx + h / math.tan(theta);
    final topY = by - h;
    final midX = (bx + topX) / 2;
    final midY = (by + topY) / 2;

    canvas.drawLine(const Offset(40, by), const Offset(470, by), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
    for (var i = 0; i < 14; i++) {
      canvas.drawLine(Offset(55 + i * 30, by), Offset(45 + i * 30, by + 9), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1.2);
    }

    final wedge = Path()
      ..moveTo(bx, by)
      ..lineTo(topX, by)
      ..lineTo(topX, topY)
      ..close();
    canvas.drawPath(wedge, Paint()..color = ParikshaColors.subtle);
    canvas.drawPath(wedge, Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 2);

    canvas.drawArc(
      Rect.fromCircle(center: const Offset(bx, by), radius: 42),
      -theta,
      theta,
      false,
      Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 1.5,
    );
    _drawText(canvas, '${deg.round()}°', const Offset(bx + 50, by - 12), color: ParikshaColors.brand, fontFamily: 'monospace');

    canvas.save();
    canvas.translate(midX, midY);
    canvas.rotate(-theta);
    final blockRect = Rect.fromLTWH(-32, -42, 64, 42);
    canvas.drawRRect(RRect.fromRectAndRadius(blockRect, const Radius.circular(2)), Paint()..color = Colors.white);
    canvas.drawRRect(RRect.fromRectAndRadius(blockRect, const Radius.circular(2)), Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 2);
    _drawText(canvas, p.massA ?? 'm', const Offset(0, -21), fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center, haloColor: Colors.white);

    _drawArrowLine(canvas, const Offset(0, -42), const Offset(0, -92), Paint()..color = ParikshaColors.ok..strokeWidth = 2);
    _drawText(canvas, 'N', const Offset(8, -78), color: ParikshaColors.ok, fontSize: 12, fontWeight: FontWeight.w700);

    for (final f in p.forces ?? const <MechanicsForce>[]) {
      final col = _parseHexColor(f.color, f.dir == 'up_slope' ? ParikshaColors.brand : ParikshaColors.danger);
      if (f.dir == 'up_slope') {
        _drawArrowLine(canvas, const Offset(32, -21), const Offset(86, -21), Paint()..color = col..strokeWidth = 2);
        _drawText(canvas, f.label, const Offset(60, -32), color: col, fontSize: 11.5, align: TextAlign.center);
      } else if (f.dir == 'down_slope') {
        _drawArrowLine(canvas, const Offset(-32, -21), const Offset(-86, -21), Paint()..color = col..strokeWidth = 2);
        _drawText(canvas, f.label, const Offset(-62, -32), color: col, fontSize: 11.5, align: TextAlign.center);
      }
    }
    canvas.restore();

    final mgX = midX - 21 * math.sin(theta);
    final mgYStart = midY + (21 * math.sin(theta) * math.sin(theta)) / math.max(0.25, math.cos(theta));
    final mgYEnd = math.min(by - 10, mgYStart + 58);
    _drawArrowLine(canvas, Offset(mgX, mgYStart), Offset(mgX, mgYEnd), Paint()..color = ParikshaColors.danger..strokeWidth = 2);
    _drawText(canvas, 'mg', Offset(mgX + 9, mgYEnd - 8), color: ParikshaColors.danger, fontSize: 12, fontWeight: FontWeight.w700, haloColor: ParikshaColors.subtle);

    if (p.frictionLabel != null && p.frictionLabel!.isNotEmpty) {
      _drawText(canvas, p.frictionLabel!, const Offset(445, 40), color: ParikshaColors.muted, fontSize: 12, fontFamily: 'monospace', align: TextAlign.right);
    }
  }

  void _paintAtwood(Canvas canvas, MechanicsParams p) {
    const cx = 260.0;
    const py = 74.0;
    const r = 28.0;
    canvas.drawRect(const Rect.fromLTWH(cx - 80, 24, 160, 10), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(const Rect.fromLTWH(cx - 80, 24, 160, 10), Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawLine(const Offset(cx, 34), const Offset(cx, py), Paint()..color = ParikshaColors.ink..strokeWidth = 3);
    canvas.drawCircle(const Offset(cx, py), r, Paint()..color = ParikshaColors.subtle);
    canvas.drawCircle(const Offset(cx, py), r, Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 2.2);
    canvas.drawCircle(const Offset(cx, py), 4, Paint()..color = ParikshaColors.ink);

    final ropePaint = Paint()..color = ParikshaColors.ink..strokeWidth = 1.8;
    canvas.drawLine(const Offset(cx - r, py), const Offset(cx - r, 152), ropePaint);
    canvas.drawLine(const Offset(cx + r, py), const Offset(cx + r, 192), ropePaint);

    final boxA = RRect.fromRectAndRadius(const Rect.fromLTWH(cx - r - 24, 152, 48, 42), const Radius.circular(2));
    canvas.drawRRect(boxA, Paint()..color = Colors.white);
    canvas.drawRRect(boxA, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 2);
    _drawText(canvas, p.massA ?? 'm₁', const Offset(cx - r, 173), fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center);

    final boxB = RRect.fromRectAndRadius(const Rect.fromLTWH(cx + r - 24, 192, 48, 48), const Radius.circular(2));
    canvas.drawRRect(boxB, Paint()..color = Colors.white);
    canvas.drawRRect(boxB, Paint()..color = ParikshaColors.danger..style = PaintingStyle.stroke..strokeWidth = 2);
    _drawText(canvas, p.massB ?? 'm₂', const Offset(cx + r, 216), fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center);

    _drawText(canvas, 'T ↑', const Offset(cx - r - 38, 120), color: ParikshaColors.ok, fontSize: 11.5, align: TextAlign.right);
    _drawText(canvas, '↑ T', const Offset(cx + r + 38, 136), color: ParikshaColors.ok, fontSize: 11.5);
    _drawText(canvas, 'a ↑', const Offset(cx - r - 38, 176), color: ParikshaColors.brand, fontSize: 11.5, align: TextAlign.right);
    _drawText(canvas, '↓ a', const Offset(cx + r + 38, 216), color: ParikshaColors.danger, fontSize: 11.5);
    if (p.gravityLabel != null) {
      _drawText(canvas, p.gravityLabel!, const Offset(450, 56), color: ParikshaColors.muted, fontSize: 12, fontFamily: 'monospace', align: TextAlign.right);
    }
  }

  void _paintSpringBlock(Canvas canvas, MechanicsParams p) {
    canvas.drawRect(const Rect.fromLTWH(60, 70, 14, 130), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(const Rect.fromLTWH(60, 70, 14, 130), Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 1.6);
    canvas.drawLine(const Offset(60, 200), const Offset(460, 200), Paint()..color = ParikshaColors.ink..strokeWidth = 2);

    final spring = Path()
      ..moveTo(74, 162)
      ..lineTo(104, 162)
      ..lineTo(116, 144)
      ..lineTo(136, 180)
      ..lineTo(156, 144)
      ..lineTo(176, 180)
      ..lineTo(196, 144)
      ..lineTo(216, 180)
      ..lineTo(228, 162)
      ..lineTo(260, 162);
    canvas.drawPath(spring, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 2.2..strokeJoin = StrokeJoin.round);
    _drawText(canvas, p.springK ?? 'k', const Offset(166, 128), color: ParikshaColors.brand, fontSize: 12.5, fontFamily: 'monospace', align: TextAlign.center);

    final block = RRect.fromRectAndRadius(const Rect.fromLTWH(260, 124, 84, 76), const Radius.circular(2));
    canvas.drawRRect(block, Paint()..color = Colors.white);
    canvas.drawRRect(block, Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 2);
    _drawText(canvas, p.massA ?? 'm', const Offset(302, 162), fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center);

    _drawArrowLine(canvas, const Offset(344, 162), const Offset(428, 162), Paint()..color = ParikshaColors.danger..strokeWidth = 2);
    _drawText(canvas, p.velocityLabel ?? 'x', const Offset(385, 148), color: ParikshaColors.danger, fontSize: 12, fontFamily: 'monospace', align: TextAlign.center);

    _drawDashedLine(canvas, const Offset(302, 204), const Offset(302, 230), Paint()..color = ParikshaColors.muted..strokeWidth = 1.2, dash: 3, gap: 3);
    _drawText(canvas, 'Equilibrium (x = 0)', const Offset(302, 244), color: ParikshaColors.muted, fontSize: 11, fontWeight: FontWeight.w500, fontFamily: 'monospace', align: TextAlign.center);
  }

  void _paintPendulum(Canvas canvas, MechanicsParams p) {
    const px = 260.0;
    const py = 46.0;
    final theta = (p.angleDeg ?? 25) * math.pi / 180;
    const len = 160.0;
    final bx = px + len * math.sin(theta);
    final by = py + len * math.cos(theta);

    canvas.drawRect(const Rect.fromLTWH(180, 34, 160, 12), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawLine(const Offset(180, 46), const Offset(340, 46), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
    _drawDashedLine(canvas, const Offset(px, py), const Offset(px, py + len + 18), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1.2);
    canvas.drawLine(const Offset(px, py), Offset(bx, by), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
    canvas.drawCircle(Offset(bx, by), 18, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(bx, by), 18, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 2.2);
    _drawText(canvas, p.massA ?? 'm', Offset(bx, by), fontFamily: 'monospace', align: TextAlign.center);
    _drawText(canvas, p.lengthLabel ?? 'L', Offset((px + bx) / 2 - 14, (py + by) / 2), color: ParikshaColors.brand, fontFamily: 'monospace');
    _drawText(canvas, '${(p.angleDeg ?? 25).round()}°', const Offset(px + 22, py + 48), color: ParikshaColors.muted, fontFamily: 'monospace');
  }

  void _paintProjectile(Canvas canvas, MechanicsParams p) {
    const x0 = 60.0;
    const y0 = 230.0;
    const range = 380.0;
    const maxH = 140.0;
    canvas.drawLine(const Offset(36, y0), const Offset(480, y0), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
    final traj = Path();
    for (var i = 0; i <= 60; i++) {
      final t = i / 60;
      final x = x0 + t * range;
      final y = y0 - 4 * maxH * t * (1 - t);
      if (i == 0) {
        traj.moveTo(x, y);
      } else {
        traj.lineTo(x, y);
      }
    }
    canvas.drawPath(traj, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 2.2);
    _drawArrowLine(canvas, const Offset(x0, y0), const Offset(x0 + 62, y0 - 78), Paint()..color = ParikshaColors.danger..strokeWidth = 2.2);
    _drawText(canvas, p.velocityLabel ?? 'u', const Offset(x0 + 70, y0 - 80), color: ParikshaColors.danger, fontFamily: 'monospace');
    _drawText(canvas, '${(p.angleDeg ?? 45).round()}°', const Offset(x0 + 42, y0 - 16), color: ParikshaColors.brand, fontFamily: 'monospace');
    _drawText(canvas, 'R', const Offset(x0 + range / 2, y0 + 18), color: ParikshaColors.muted, fontFamily: 'monospace', align: TextAlign.center);
  }
}

// ---------------------------------------------------------------------------
// 4. Optics (540 x 260)
// ---------------------------------------------------------------------------

class _OpticsPainter extends _ScaledDiagramPainter {
  const _OpticsPainter(this.spec, double vw, double vh) : super(vw, vh);
  final OpticsDiagram spec;

  @override
  void paintLogical(Canvas canvas) {
    const axisY = 138.0;
    const cx = 290.0;
    final f = spec.focalLengthPx ?? 90;
    final u = spec.objectDistPx ?? 160;
    final hObj = spec.objectHeightPx ?? 56;

    if (spec.element == OpticsElement.prism) {
      const apex = Offset(270, 48);
      const left = Offset(165, 224);
      const right = Offset(375, 224);
      final tri = Path()
        ..moveTo(apex.dx, apex.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
      canvas.drawPath(tri, Paint()..color = const Color(0xFFEFF6FF));
      canvas.drawPath(tri, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 2.2);
      _drawText(canvas, 'A = ${(spec.prismAngleDeg ?? 60).round()}°', Offset(apex.dx, apex.dy + 34), color: ParikshaColors.brand, fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center);

      canvas.drawLine(const Offset(70, 178), const Offset(212, 144), Paint()..color = ParikshaColors.danger..strokeWidth = 2.2);
      canvas.drawLine(const Offset(212, 144), const Offset(328, 144), Paint()..color = ParikshaColors.ok..strokeWidth = 2.2);
      canvas.drawLine(const Offset(328, 144), const Offset(470, 178), Paint()..color = ParikshaColors.danger..strokeWidth = 2.2);

      final nPaint = Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1.2;
      _drawDashedLine(canvas, const Offset(176, 122), const Offset(248, 166), nPaint, dash: 4, gap: 4);
      _drawDashedLine(canvas, const Offset(292, 166), const Offset(364, 122), nPaint, dash: 4, gap: 4);
      _drawText(canvas, spec.incidentAngleLabel ?? 'i = 45°', const Offset(145, 142), color: ParikshaColors.danger, fontFamily: 'monospace');
      _drawText(canvas, 'r₁ + r₂ = A', const Offset(270, 132), color: ParikshaColors.ok, fontSize: 11, align: TextAlign.center);
      return;
    }

    final isConvex = spec.element == OpticsElement.convexLens || spec.element == OpticsElement.concaveMirror;
    final objX = cx - u;
    final imgX = (isConvex && u > f) ? cx + (u * f) / (u - f) : cx - (u * f) / (u + f);
    final imgH = (isConvex && u > f) ? -hObj * ((imgX - cx) / u) : hObj * ((imgX - cx).abs() / u);

    _drawDashedLine(canvas, const Offset(24, axisY), Offset(vw - 24, axisY), Paint()..color = ParikshaColors.ink..strokeWidth = 1.2, dash: 6, gap: 4);

    final lensPath = Path();
    if (isConvex) {
      lensPath
        ..moveTo(cx, axisY - 96)
        ..quadraticBezierTo(cx + 22, axisY, cx, axisY + 96)
        ..quadraticBezierTo(cx - 22, axisY, cx, axisY - 96)
        ..close();
    } else {
      lensPath
        ..moveTo(cx - 14, axisY - 92)
        ..lineTo(cx + 14, axisY - 92)
        ..quadraticBezierTo(cx + 2, axisY, cx + 14, axisY + 92)
        ..lineTo(cx - 14, axisY + 92)
        ..quadraticBezierTo(cx - 2, axisY, cx - 14, axisY - 92)
        ..close();
    }
    canvas.drawPath(lensPath, Paint()..color = const Color(0xFFEFF6FF));
    canvas.drawPath(lensPath, Paint()..color = ParikshaColors.brand..style = PaintingStyle.stroke..strokeWidth = 2);

    final focals = [cx - f, cx + f, cx - 2 * f, cx + 2 * f];
    const fLabels = ['F₁', 'F₂', '2F₁', '2F₂'];
    for (var i = 0; i < focals.length; i++) {
      final fx = focals[i];
      if (fx > 24 && fx < vw - 24) {
        canvas.drawCircle(Offset(fx, axisY), 3, Paint()..color = ParikshaColors.ink);
        _drawText(canvas, fLabels[i], Offset(fx, axisY + 18), color: ParikshaColors.muted, fontSize: 11, fontFamily: 'monospace', align: TextAlign.center);
      }
    }

    _drawArrowLine(canvas, Offset(objX, axisY), Offset(objX, axisY - hObj), Paint()..color = ParikshaColors.ink..strokeWidth = 2.6, headSize: 9);
    _drawText(canvas, spec.objectLabel ?? 'Object', Offset(objX, axisY - hObj - 12), fontSize: 11.5, align: TextAlign.center);

    final targetY = axisY + ((isConvex && u > f) ? imgH : -imgH);
    final clampedImgX = math.min(vw - 20, imgX);
    canvas.drawLine(Offset(objX, axisY - hObj), Offset(cx, axisY - hObj), Paint()..color = ParikshaColors.danger..strokeWidth = 1.6);
    canvas.drawLine(Offset(cx, axisY - hObj), Offset(clampedImgX, targetY), Paint()..color = ParikshaColors.danger..strokeWidth = 1.6);
    canvas.drawLine(Offset(objX, axisY - hObj), Offset(clampedImgX, targetY), Paint()..color = ParikshaColors.ok..strokeWidth = 1.6);

    if (imgX > 30 && imgX < vw - 24) {
      final imgPaint = Paint()
        ..color = ParikshaColors.brand
        ..strokeWidth = 2.2;
      if (isConvex && u > f) {
        canvas.drawLine(Offset(imgX, axisY), Offset(imgX, targetY), imgPaint);
      } else {
        _drawDashedLine(canvas, Offset(imgX, axisY), Offset(imgX, targetY), imgPaint, dash: 4, gap: 3);
      }
      _drawText(
        canvas,
        spec.imageLabel ?? 'Image',
        Offset(imgX, (isConvex && u > f) ? axisY + imgH + 16 : axisY - imgH - 12),
        color: ParikshaColors.brand,
        fontSize: 11.5,
        align: TextAlign.center,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// 5. Geometry (500 x 280)
// ---------------------------------------------------------------------------

class _GeometryPainter extends _ScaledDiagramPainter {
  const _GeometryPainter(this.spec, double vw, double vh) : super(vw, vh);
  final GeometryDiagram spec;

  @override
  void paintLogical(Canvas canvas) {
    const pad = 32.0;
    final xMin = spec.xRange[0];
    final xMax = spec.xRange[1];
    final yMin = spec.yRange[0];
    final yMax = spec.yRange[1];
    final xSpan = (xMax - xMin).abs() < 1e-9 ? 1.0 : xMax - xMin;
    final ySpan = (yMax - yMin).abs() < 1e-9 ? 1.0 : yMax - yMin;

    double sx(double x) => pad + ((x - xMin) / xSpan) * (vw - 2 * pad);
    double sy(double y) => vh - pad - ((y - yMin) / ySpan) * (vh - 2 * pad);
    double rx(double r) => (r / xSpan) * (vw - 2 * pad);

    if (spec.showAxes) {
      final ap = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1.2;
      canvas.drawLine(Offset(pad, sy(0)), Offset(vw - pad, sy(0)), ap);
      canvas.drawLine(Offset(sx(0), pad), Offset(sx(0), vh - pad), ap);
    }

    for (final s in spec.shapes) {
      final col = _parseHexColor(s.color, ParikshaColors.ink);
      switch (s.type) {
        case 'polygon':
          if (s.points != null && s.points!.length >= 3) {
            final path = Path();
            for (var i = 0; i < s.points!.length; i++) {
              final pt = Offset(sx(s.points![i][0]), sy(s.points![i][1]));
              if (i == 0) {
                path.moveTo(pt.dx, pt.dy);
              } else {
                path.lineTo(pt.dx, pt.dy);
              }
            }
            path.close();
            final fillCol = _parseHexColor(s.fill, const Color(0xFFEFF6FF));
            canvas.drawPath(path, Paint()..color = fillCol.withValues(alpha: 0.5));
            canvas.drawPath(path, Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.9);
          }
        case 'circle':
          if (s.center != null && s.radius != null) {
            final c = Offset(sx(s.center![0]), sy(s.center![1]));
            final r = rx(s.radius!);
            if (s.fill != null && s.fill != 'none') {
              canvas.drawCircle(c, r, Paint()..color = _parseHexColor(s.fill, Colors.transparent));
            }
            canvas.drawCircle(c, r, Paint()..color = _parseHexColor(s.color, ParikshaColors.brand)..style = PaintingStyle.stroke..strokeWidth = 1.9);
          }
        case 'line':
        case 'dashed':
          if (s.points != null && s.points!.length >= 2) {
            final p1 = Offset(sx(s.points![0][0]), sy(s.points![0][1]));
            final p2 = Offset(sx(s.points![1][0]), sy(s.points![1][1]));
            final lp = Paint()..color = col..strokeWidth = s.type == 'dashed' ? 1.4 : 1.9;
            if (s.type == 'dashed') {
              _drawDashedLine(canvas, p1, p2, lp, dash: 5, gap: 4);
            } else {
              canvas.drawLine(p1, p2, lp);
            }
            if (s.label != null && s.label!.isNotEmpty) {
              final ox = s.labelOffset != null ? s.labelOffset![0] : 0.0;
              final oy = s.labelOffset != null ? s.labelOffset![1] : -10.0;
              _drawText(canvas, s.label!, Offset((p1.dx + p2.dx) / 2 + ox, (p1.dy + p2.dy) / 2 + oy), color: col, fontFamily: 'monospace', align: TextAlign.center);
            }
          }
        case 'point':
          if (s.center != null) {
            final c = Offset(sx(s.center![0]), sy(s.center![1]));
            canvas.drawCircle(c, 4, Paint()..color = _parseHexColor(s.color, ParikshaColors.danger));
            canvas.drawCircle(c, 4, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.3);
            if (s.label != null && s.label!.isNotEmpty) {
              final ox = s.labelOffset != null ? s.labelOffset![0] : 8.0;
              final oy = s.labelOffset != null ? s.labelOffset![1] : -10.0;
              _drawText(canvas, s.label!, Offset(c.dx + ox, c.dy + oy), fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'monospace');
            }
          }
        case 'rightAngle':
          if (s.center != null) {
            final c = Offset(sx(s.center![0]), sy(s.center![1]));
            canvas.drawRect(Rect.fromLTWH(c.dx, c.dy - 12, 12, 12), Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.4);
          }
        case 'arc':
          if (s.center != null && s.radius != null) {
            final c = Offset(sx(s.center![0]), sy(s.center![1]));
            canvas.drawArc(Rect.fromCircle(center: c, radius: rx(s.radius!)), -math.pi / 3, math.pi / 3, false, Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.5);
          }
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 6. Chemistry (500 x 250)
// ---------------------------------------------------------------------------

class _ChemistryPainter extends _ScaledDiagramPainter {
  const _ChemistryPainter(this.spec, double vw, double vh) : super(vw, vh);
  final ChemistryDiagram spec;

  @override
  void paintLogical(Canvas canvas) {
    final atomMap = {for (final a in spec.atoms) a.id: a};

    if (spec.ringCenter != null && spec.ringCenter!.aromatic) {
      final rc = spec.ringCenter!;
      final paint = Paint()
        ..color = ParikshaColors.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      canvas.drawCircle(Offset(rc.x, rc.y), rc.r, paint);
    }

    for (final bond in spec.bonds) {
      final a = atomMap[bond.from];
      final b = atomMap[bond.to];
      if (a == null || b == null) continue;
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final len = math.max(1.0, math.sqrt(dx * dx + dy * dy));
      final nx = (-dy / len) * 4;
      final ny = (dx / len) * 4;

      if (bond.order == 2) {
        final p = Paint()..color = ParikshaColors.ink..strokeWidth = 2;
        canvas.drawLine(Offset(a.x + nx, a.y + ny), Offset(b.x + nx, b.y + ny), p);
        canvas.drawLine(Offset(a.x - nx, a.y - ny), Offset(b.x - nx, b.y - ny), p);
      } else if (bond.order == 3) {
        canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), Paint()..color = ParikshaColors.ink..strokeWidth = 2);
        final p = Paint()..color = ParikshaColors.ink..strokeWidth = 1.7;
        canvas.drawLine(Offset(a.x + nx * 1.4, a.y + ny * 1.4), Offset(b.x + nx * 1.4, b.y + ny * 1.4), p);
        canvas.drawLine(Offset(a.x - nx * 1.4, a.y - ny * 1.4), Offset(b.x - nx * 1.4, b.y - ny * 1.4), p);
      } else if (bond.stereo == 'dash') {
        _drawDashedLine(canvas, Offset(a.x, a.y), Offset(b.x, b.y), Paint()..color = ParikshaColors.ink..strokeWidth = 2, dash: 4, gap: 4);
      } else {
        canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), Paint()..color = ParikshaColors.ink..strokeWidth = bond.stereo == 'wedge' ? 5 : 2);
      }
    }

    for (final atom in spec.atoms) {
      if (atom.symbol.isEmpty) continue;
      canvas.drawCircle(Offset(atom.x, atom.y), 14, Paint()..color = Colors.white);
      final fallback = switch (atom.symbol) {
        'O' => ParikshaColors.danger,
        'N' => ParikshaColors.brand,
        'Cl' => ParikshaColors.ok,
        _ => ParikshaColors.ink,
      };
      _drawText(
        canvas,
        atom.symbol,
        Offset(atom.x, atom.y),
        color: _parseHexColor(atom.color, fallback),
        fontSize: 14,
        fontWeight: FontWeight.w700,
        fontFamily: 'monospace',
        align: TextAlign.center,
      );
      if (atom.charge != null && atom.charge!.isNotEmpty) {
        _drawText(canvas, atom.charge!, Offset(atom.x + 12, atom.y - 8), color: ParikshaColors.danger, fontSize: 11, fontWeight: FontWeight.w700);
      }
    }

    for (final ann in spec.annotations ?? const <ChemistryAnnotation>[]) {
      _drawText(
        canvas,
        ann.text,
        Offset(ann.x, ann.y),
        color: _parseHexColor(ann.color, ParikshaColors.muted),
        fontSize: 12,
        fontFamily: 'monospace',
        align: TextAlign.center,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// 7. Biology (Punnett 420x250 | Pathway 540x240)
// ---------------------------------------------------------------------------

class _BiologyPainter extends _ScaledDiagramPainter {
  const _BiologyPainter(this.spec, double vw, double vh) : super(vw, vh);
  final BiologyDiagram spec;

  @override
  void paintLogical(Canvas canvas) {
    if (spec.mode == BiologyMode.punnett && spec.punnett != null) {
      final p = spec.punnett!;
      final hl = p.highlights ?? const <List<int>>[];
      bool isHl(int r, int c) => hl.any((pair) => pair.length >= 2 && pair[0] == r && pair[1] == c);

      _drawText(canvas, 'Gametes (Parent 1)', const Offset(225, 24), color: ParikshaColors.muted, fontSize: 12, fontWeight: FontWeight.w700, align: TextAlign.center);
      for (var c = 0; c < p.parent1.length; c++) {
        _drawText(canvas, p.parent1[c], Offset(170 + c * 110, 52), color: ParikshaColors.brand, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center);
      }
      for (var r = 0; r < p.parent2.length; r++) {
        _drawText(canvas, p.parent2[r], Offset(82, 108 + r * 76), color: ParikshaColors.danger, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'monospace', align: TextAlign.center);
      }
      for (var r = 0; r < p.cells.length; r++) {
        for (var c = 0; c < p.cells[r].length; c++) {
          final rect = Rect.fromLTWH(115 + c * 110, 70 + r * 76, 110, 76);
          final highlighted = isHl(r, c);
          canvas.drawRect(rect, Paint()..color = highlighted ? const Color(0xFFEFF6FF) : Colors.white);
          canvas.drawRect(rect, Paint()..color = ParikshaColors.ink..style = PaintingStyle.stroke..strokeWidth = 1.6);
          _drawText(
            canvas,
            p.cells[r][c],
            Offset(rect.center.dx, rect.center.dy),
            color: highlighted ? ParikshaColors.brand : ParikshaColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
            align: TextAlign.center,
          );
        }
      }
      return;
    }

    // Pathway / pedigree node-edge renderer
    final nodes = spec.nodes ?? const <BiologyNode>[];
    final nodeMap = {for (final n in nodes) n.id: n};

    for (final e in spec.edges ?? const <BiologyEdge>[]) {
      final a = nodeMap[e.from];
      final b = nodeMap[e.to];
      if (a == null || b == null) continue;
      final aw = (a.w ?? 120) / 2;
      final bw = (b.w ?? 120) / 2;
      final p1 = Offset(
        a.x + (b.x > a.x ? aw : (b.x < a.x ? -aw : 0)),
        a.y + (b.x == a.x ? (b.y > a.y ? 26 : -26) : 0),
      );
      final p2 = Offset(
        b.x + (b.x > a.x ? -bw : (b.x < a.x ? bw : 0)),
        b.y + (b.x == a.x ? (b.y > a.y ? -26 : 26) : 0),
      );
      final ep = Paint()..color = ParikshaColors.ink..strokeWidth = 1.6;
      if (e.dashed) {
        _drawDashedLine(canvas, p1, p2, ep, dash: 4, gap: 3);
        _drawArrowHead(canvas, p1, p2, ParikshaColors.ink, size: 7);
      } else {
        _drawArrowLine(canvas, p1, p2, ep, headSize: 7);
      }
      if (e.label != null && e.label!.isNotEmpty) {
        _drawText(canvas, e.label!, Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2 - 10), color: ParikshaColors.muted, fontSize: 10.5, fontFamily: 'monospace', align: TextAlign.center);
      }
    }

    for (final n in nodes) {
      final w = n.w ?? 126;
      final h = n.h ?? 52;
      final (fill, stroke, textCol) = switch (n.tone) {
        'accent' => (const Color(0xFFEFF6FF), ParikshaColors.brand, const Color(0xFF1E3A8A)),
        'ok' => (const Color(0xFFECFDF5), ParikshaColors.ok, const Color(0xFF065F46)),
        'warn' => (const Color(0xFFFFFBEB), ParikshaColors.warn, const Color(0xFF92400E)),
        _ => (Colors.white, const Color(0xFFCBD5E1), ParikshaColors.ink),
      };
      final rrect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(n.x, n.y), width: w, height: h), const Radius.circular(6));
      canvas.drawRRect(rrect, Paint()..color = fill);
      canvas.drawRRect(rrect, Paint()..color = stroke..style = PaintingStyle.stroke..strokeWidth = 1.8);
      _drawText(
        canvas,
        n.label,
        Offset(n.x, n.sublabel != null ? n.y - 7 : n.y),
        color: textCol,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        align: TextAlign.center,
      );
      if (n.sublabel != null && n.sublabel!.isNotEmpty) {
        _drawText(
          canvas,
          n.sublabel!,
          Offset(n.x, n.y + 10),
          color: ParikshaColors.muted,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          fontFamily: 'monospace',
          align: TextAlign.center,
        );
      }
    }
  }
}
