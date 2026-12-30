/// Vector Diagram DSL models for all 7 diagram kinds (no image assets).
library;

sealed class DiagramSpec {
  const DiagramSpec({this.title, this.caption});

  final String? title;
  final String? caption;

  String get kind;

  Map<String, dynamic> toJson();

  factory DiagramSpec.fromJson(Map<String, dynamic> json) {
    final kind = json['kind'] as String?;
    return switch (kind) {
      'functionPlot' => FunctionPlotDiagram.fromJson(json),
      'circuit' => CircuitDiagram.fromJson(json),
      'mechanics' => MechanicsDiagram.fromJson(json),
      'optics' => OpticsDiagram.fromJson(json),
      'geometry' => GeometryDiagram.fromJson(json),
      'chemistry' => ChemistryDiagram.fromJson(json),
      'biology' => BiologyDiagram.fromJson(json),
      _ => throw FormatException('Unknown DiagramSpec kind: $kind'),
    };
  }
}

List<double> _parseDoublePair(dynamic raw, List<double> fallback) {
  if (raw is List && raw.length >= 2) {
    return [
      (raw[0] as num?)?.toDouble() ?? fallback[0],
      (raw[1] as num?)?.toDouble() ?? fallback[1],
    ];
  }
  return fallback;
}

// ---------------------------------------------------------------------------
// 1. Function Plot
// ---------------------------------------------------------------------------

class GridStep {
  const GridStep({required this.x, required this.y});
  final double x;
  final double y;

  factory GridStep.fromJson(Map<String, dynamic> json) => GridStep(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {'x': x, 'y': y};
}

class CurveFillArea {
  const CurveFillArea({
    required this.from,
    required this.to,
    this.color,
    this.opacity,
  });

  final double from;
  final double to;
  final String? color;
  final double? opacity;

  factory CurveFillArea.fromJson(Map<String, dynamic> json) => CurveFillArea(
        from: (json['from'] as num).toDouble(),
        to: (json['to'] as num).toDouble(),
        color: json['color'] as String?,
        opacity: (json['opacity'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        if (color != null) 'color': color,
        if (opacity != null) 'opacity': opacity,
      };
}

class PlotCurve {
  const PlotCurve({
    required this.expr,
    this.color,
    this.label,
    this.strokeWidth,
    this.dashed = false,
    this.fillArea,
  });

  final String expr;
  final String? color;
  final String? label;
  final double? strokeWidth;
  final bool dashed;
  final CurveFillArea? fillArea;

  factory PlotCurve.fromJson(Map<String, dynamic> json) => PlotCurve(
        expr: json['expr'] as String,
        color: json['color'] as String?,
        label: json['label'] as String?,
        strokeWidth: (json['strokeWidth'] as num?)?.toDouble(),
        dashed: json['dashed'] as bool? ?? false,
        fillArea: json['fillArea'] is Map<String, dynamic>
            ? CurveFillArea.fromJson(json['fillArea'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'expr': expr,
        if (color != null) 'color': color,
        if (label != null) 'label': label,
        if (strokeWidth != null) 'strokeWidth': strokeWidth,
        if (dashed) 'dashed': dashed,
        if (fillArea != null) 'fillArea': fillArea!.toJson(),
      };
}

class PlotPoint {
  const PlotPoint({
    required this.x,
    required this.y,
    this.label,
    this.color,
  });

  final double x;
  final double y;
  final String? label;
  final String? color;

  factory PlotPoint.fromJson(Map<String, dynamic> json) => PlotPoint(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        label: json['label'] as String?,
        color: json['color'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        if (label != null) 'label': label,
        if (color != null) 'color': color,
      };
}

class PlotAsymptote {
  const PlotAsymptote({this.x, this.y, this.label});

  final double? x;
  final double? y;
  final String? label;

  factory PlotAsymptote.fromJson(Map<String, dynamic> json) => PlotAsymptote(
        x: (json['x'] as num?)?.toDouble(),
        y: (json['y'] as num?)?.toDouble(),
        label: json['label'] as String?,
      );

  Map<String, dynamic> toJson() => {
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        if (label != null) 'label': label,
      };
}

class FunctionPlotDiagram extends DiagramSpec {
  const FunctionPlotDiagram({
    required this.xRange,
    required this.yRange,
    this.xLabel,
    this.yLabel,
    this.gridStep,
    required this.curves,
    this.points,
    this.asymptotes,
    super.title,
    super.caption,
  });

  final List<double> xRange;
  final List<double> yRange;
  final String? xLabel;
  final String? yLabel;
  final GridStep? gridStep;
  final List<PlotCurve> curves;
  final List<PlotPoint>? points;
  final List<PlotAsymptote>? asymptotes;

  @override
  String get kind => 'functionPlot';

  factory FunctionPlotDiagram.fromJson(Map<String, dynamic> json) =>
      FunctionPlotDiagram(
        xRange: _parseDoublePair(json['xRange'], [-5, 5]),
        yRange: _parseDoublePair(json['yRange'], [-5, 5]),
        xLabel: json['xLabel'] as String?,
        yLabel: json['yLabel'] as String?,
        gridStep: json['gridStep'] is Map<String, dynamic>
            ? GridStep.fromJson(json['gridStep'] as Map<String, dynamic>)
            : null,
        curves: (json['curves'] as List<dynamic>? ?? [])
            .map((e) => PlotCurve.fromJson(e as Map<String, dynamic>))
            .toList(),
        points: (json['points'] as List<dynamic>?)
            ?.map((e) => PlotPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        asymptotes: (json['asymptotes'] as List<dynamic>?)
            ?.map((e) => PlotAsymptote.fromJson(e as Map<String, dynamic>))
            .toList(),
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'xRange': xRange,
        'yRange': yRange,
        if (xLabel != null) 'xLabel': xLabel,
        if (yLabel != null) 'yLabel': yLabel,
        if (gridStep != null) 'gridStep': gridStep!.toJson(),
        'curves': curves.map((c) => c.toJson()).toList(),
        if (points != null) 'points': points!.map((p) => p.toJson()).toList(),
        if (asymptotes != null)
          'asymptotes': asymptotes!.map((a) => a.toJson()).toList(),
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}

// ---------------------------------------------------------------------------
// 2. Circuit
// ---------------------------------------------------------------------------

enum CircuitElementType {
  resistor('resistor'),
  capacitor('capacitor'),
  inductor('inductor'),
  battery('battery'),
  ammeter('ammeter'),
  voltmeter('voltmeter'),
  circuitSwitch('switch'),
  diode('diode'),
  wire('wire');

  const CircuitElementType(this.value);
  final String value;

  static CircuitElementType fromValue(String? raw) {
    return CircuitElementType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => CircuitElementType.wire,
    );
  }
}

class CircuitElement {
  const CircuitElement({
    required this.id,
    required this.type,
    required this.from,
    required this.to,
    this.label,
    this.value,
    this.currentArrow = false,
    this.reversePolarity = false,
  });

  final String id;
  final CircuitElementType type;
  final List<double> from;
  final List<double> to;
  final String? label;
  final String? value;
  final bool currentArrow;
  final bool reversePolarity;

  factory CircuitElement.fromJson(Map<String, dynamic> json) => CircuitElement(
        id: json['id'] as String? ?? '',
        type: CircuitElementType.fromValue(json['type'] as String?),
        from: _parseDoublePair(json['from'], [0, 0]),
        to: _parseDoublePair(json['to'], [0, 0]),
        label: json['label'] as String?,
        value: json['value'] as String?,
        currentArrow: json['currentArrow'] as bool? ?? false,
        reversePolarity: json['reversePolarity'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.value,
        'from': from,
        'to': to,
        if (label != null) 'label': label,
        if (value != null) 'value': value,
        if (currentArrow) 'currentArrow': currentArrow,
        if (reversePolarity) 'reversePolarity': reversePolarity,
      };
}

class CircuitNode {
  const CircuitNode({required this.pos, this.label, this.dot});

  final List<double> pos;
  final String? label;
  final bool? dot;

  factory CircuitNode.fromJson(Map<String, dynamic> json) => CircuitNode(
        pos: _parseDoublePair(json['pos'], [0, 0]),
        label: json['label'] as String?,
        dot: json['dot'] as bool?,
      );

  Map<String, dynamic> toJson() => {
        'pos': pos,
        if (label != null) 'label': label,
        if (dot != null) 'dot': dot,
      };
}

class CircuitDiagram extends DiagramSpec {
  const CircuitDiagram({
    this.width,
    this.height,
    required this.elements,
    this.nodes,
    this.grounds,
    super.title,
    super.caption,
  });

  final double? width;
  final double? height;
  final List<CircuitElement> elements;
  final List<CircuitNode>? nodes;
  final List<List<double>>? grounds;

  @override
  String get kind => 'circuit';

  factory CircuitDiagram.fromJson(Map<String, dynamic> json) => CircuitDiagram(
        width: (json['width'] as num?)?.toDouble(),
        height: (json['height'] as num?)?.toDouble(),
        elements: (json['elements'] as List<dynamic>? ?? [])
            .map((e) => CircuitElement.fromJson(e as Map<String, dynamic>))
            .toList(),
        nodes: (json['nodes'] as List<dynamic>?)
            ?.map((e) => CircuitNode.fromJson(e as Map<String, dynamic>))
            .toList(),
        grounds: (json['grounds'] as List<dynamic>?)
            ?.map((e) => _parseDoublePair(e, [0, 0]))
            .toList(),
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
        'elements': elements.map((e) => e.toJson()).toList(),
        if (nodes != null) 'nodes': nodes!.map((n) => n.toJson()).toList(),
        if (grounds != null) 'grounds': grounds,
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}

// ---------------------------------------------------------------------------
// 3. Mechanics
// ---------------------------------------------------------------------------

enum MechanicsScene {
  incline('incline'),
  atwood('atwood'),
  springBlock('spring_block'),
  projectile('projectile'),
  pendulum('pendulum');

  const MechanicsScene(this.value);
  final String value;

  static MechanicsScene fromValue(String? raw) {
    return MechanicsScene.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => MechanicsScene.springBlock,
    );
  }
}

class MechanicsForce {
  const MechanicsForce({required this.label, required this.dir, this.color});

  final String label;
  final String dir; // up|down|left|right|up_slope|down_slope|normal
  final String? color;

  factory MechanicsForce.fromJson(Map<String, dynamic> json) => MechanicsForce(
        label: json['label'] as String? ?? '',
        dir: json['dir'] as String? ?? 'up_slope',
        color: json['color'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'label': label,
        'dir': dir,
        if (color != null) 'color': color,
      };
}

class MechanicsParams {
  const MechanicsParams({
    this.angleDeg,
    this.massA,
    this.massB,
    this.frictionLabel,
    this.velocityLabel,
    this.springK,
    this.gravityLabel,
    this.lengthLabel,
    this.forces,
  });

  final double? angleDeg;
  final String? massA;
  final String? massB;
  final String? frictionLabel;
  final String? velocityLabel;
  final String? springK;
  final String? gravityLabel;
  final String? lengthLabel;
  final List<MechanicsForce>? forces;

  factory MechanicsParams.fromJson(Map<String, dynamic> json) =>
      MechanicsParams(
        angleDeg: (json['angleDeg'] as num?)?.toDouble(),
        massA: json['massA'] as String?,
        massB: json['massB'] as String?,
        frictionLabel: json['frictionLabel'] as String?,
        velocityLabel: json['velocityLabel'] as String?,
        springK: json['springK'] as String?,
        gravityLabel: json['gravityLabel'] as String?,
        lengthLabel: json['lengthLabel'] as String?,
        forces: (json['forces'] as List<dynamic>?)
            ?.map((e) => MechanicsForce.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        if (angleDeg != null) 'angleDeg': angleDeg,
        if (massA != null) 'massA': massA,
        if (massB != null) 'massB': massB,
        if (frictionLabel != null) 'frictionLabel': frictionLabel,
        if (velocityLabel != null) 'velocityLabel': velocityLabel,
        if (springK != null) 'springK': springK,
        if (gravityLabel != null) 'gravityLabel': gravityLabel,
        if (lengthLabel != null) 'lengthLabel': lengthLabel,
        if (forces != null) 'forces': forces!.map((f) => f.toJson()).toList(),
      };
}

class MechanicsDiagram extends DiagramSpec {
  const MechanicsDiagram({
    required this.scene,
    required this.params,
    super.title,
    super.caption,
  });

  final MechanicsScene scene;
  final MechanicsParams params;

  @override
  String get kind => 'mechanics';

  factory MechanicsDiagram.fromJson(Map<String, dynamic> json) =>
      MechanicsDiagram(
        scene: MechanicsScene.fromValue(json['scene'] as String?),
        params: json['params'] is Map<String, dynamic>
            ? MechanicsParams.fromJson(json['params'] as Map<String, dynamic>)
            : const MechanicsParams(),
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'scene': scene.value,
        'params': params.toJson(),
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}

// ---------------------------------------------------------------------------
// 4. Optics
// ---------------------------------------------------------------------------

enum OpticsElement {
  convexLens('convex_lens'),
  concaveLens('concave_lens'),
  concaveMirror('concave_mirror'),
  convexMirror('convex_mirror'),
  prism('prism');

  const OpticsElement(this.value);
  final String value;

  static OpticsElement fromValue(String? raw) {
    return OpticsElement.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => OpticsElement.convexLens,
    );
  }
}

class OpticsDiagram extends DiagramSpec {
  const OpticsDiagram({
    required this.element,
    this.focalLengthPx,
    this.objectDistPx,
    this.objectHeightPx,
    this.objectLabel,
    this.imageLabel,
    this.prismAngleDeg,
    this.incidentAngleLabel,
    super.title,
    super.caption,
  });

  final OpticsElement element;
  final double? focalLengthPx;
  final double? objectDistPx;
  final double? objectHeightPx;
  final String? objectLabel;
  final String? imageLabel;
  final double? prismAngleDeg;
  final String? incidentAngleLabel;

  @override
  String get kind => 'optics';

  factory OpticsDiagram.fromJson(Map<String, dynamic> json) => OpticsDiagram(
        element: OpticsElement.fromValue(json['element'] as String?),
        focalLengthPx: (json['focalLengthPx'] as num?)?.toDouble(),
        objectDistPx: (json['objectDistPx'] as num?)?.toDouble(),
        objectHeightPx: (json['objectHeightPx'] as num?)?.toDouble(),
        objectLabel: json['objectLabel'] as String?,
        imageLabel: json['imageLabel'] as String?,
        prismAngleDeg: (json['prismAngleDeg'] as num?)?.toDouble(),
        incidentAngleLabel: json['incidentAngleLabel'] as String?,
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'element': element.value,
        if (focalLengthPx != null) 'focalLengthPx': focalLengthPx,
        if (objectDistPx != null) 'objectDistPx': objectDistPx,
        if (objectHeightPx != null) 'objectHeightPx': objectHeightPx,
        if (objectLabel != null) 'objectLabel': objectLabel,
        if (imageLabel != null) 'imageLabel': imageLabel,
        if (prismAngleDeg != null) 'prismAngleDeg': prismAngleDeg,
        if (incidentAngleLabel != null)
          'incidentAngleLabel': incidentAngleLabel,
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}

// ---------------------------------------------------------------------------
// 5. Geometry
// ---------------------------------------------------------------------------

class GeometryShape {
  const GeometryShape({
    required this.type,
    this.points,
    this.center,
    this.radius,
    this.color,
    this.fill,
    this.label,
    this.labelOffset,
  });

  /// polygon | circle | line | dashed | point | arc | rightAngle
  final String type;
  final List<List<double>>? points;
  final List<double>? center;
  final double? radius;
  final String? color;
  final String? fill;
  final String? label;
  final List<double>? labelOffset;

  factory GeometryShape.fromJson(Map<String, dynamic> json) => GeometryShape(
        type: json['type'] as String? ?? 'line',
        points: (json['points'] as List<dynamic>?)
            ?.map((e) => _parseDoublePair(e, [0, 0]))
            .toList(),
        center: json['center'] is List
            ? _parseDoublePair(json['center'], [0, 0])
            : null,
        radius: (json['radius'] as num?)?.toDouble(),
        color: json['color'] as String?,
        fill: json['fill'] as String?,
        label: json['label'] as String?,
        labelOffset: json['labelOffset'] is List
            ? _parseDoublePair(json['labelOffset'], [0, 0])
            : null,
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        if (points != null) 'points': points,
        if (center != null) 'center': center,
        if (radius != null) 'radius': radius,
        if (color != null) 'color': color,
        if (fill != null) 'fill': fill,
        if (label != null) 'label': label,
        if (labelOffset != null) 'labelOffset': labelOffset,
      };
}

class GeometryDiagram extends DiagramSpec {
  const GeometryDiagram({
    required this.xRange,
    required this.yRange,
    this.showAxes = false,
    required this.shapes,
    super.title,
    super.caption,
  });

  final List<double> xRange;
  final List<double> yRange;
  final bool showAxes;
  final List<GeometryShape> shapes;

  @override
  String get kind => 'geometry';

  factory GeometryDiagram.fromJson(Map<String, dynamic> json) =>
      GeometryDiagram(
        xRange: _parseDoublePair(json['xRange'], [0, 10]),
        yRange: _parseDoublePair(json['yRange'], [0, 10]),
        showAxes: json['showAxes'] as bool? ?? false,
        shapes: (json['shapes'] as List<dynamic>? ?? [])
            .map((e) => GeometryShape.fromJson(e as Map<String, dynamic>))
            .toList(),
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'xRange': xRange,
        'yRange': yRange,
        if (showAxes) 'showAxes': showAxes,
        'shapes': shapes.map((s) => s.toJson()).toList(),
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}

// ---------------------------------------------------------------------------
// 6. Chemistry
// ---------------------------------------------------------------------------

class ChemistryAtom {
  const ChemistryAtom({
    required this.id,
    required this.x,
    required this.y,
    required this.symbol,
    this.charge,
    this.color,
    this.lonePairs,
  });

  final String id;
  final double x;
  final double y;
  final String symbol;
  final String? charge;
  final String? color;
  final int? lonePairs;

  factory ChemistryAtom.fromJson(Map<String, dynamic> json) => ChemistryAtom(
        id: json['id'] as String? ?? '',
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        symbol: json['symbol'] as String? ?? '',
        charge: json['charge'] as String?,
        color: json['color'] as String?,
        lonePairs: (json['lonePairs'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        'symbol': symbol,
        if (charge != null) 'charge': charge,
        if (color != null) 'color': color,
        if (lonePairs != null) 'lonePairs': lonePairs,
      };
}

class ChemistryBond {
  const ChemistryBond({
    required this.from,
    required this.to,
    this.order = 1,
    this.stereo,
  });

  final String from;
  final String to;
  final int order; // 1 | 2 | 3
  final String? stereo; // wedge | dash

  factory ChemistryBond.fromJson(Map<String, dynamic> json) => ChemistryBond(
        from: json['from'] as String? ?? '',
        to: json['to'] as String? ?? '',
        order: (json['order'] as num?)?.toInt() ?? 1,
        stereo: json['stereo'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        if (order != 1) 'order': order,
        if (stereo != null) 'stereo': stereo,
      };
}

class ChemistryRingCenter {
  const ChemistryRingCenter({
    required this.x,
    required this.y,
    required this.r,
    this.aromatic = false,
  });

  final double x;
  final double y;
  final double r;
  final bool aromatic;

  factory ChemistryRingCenter.fromJson(Map<String, dynamic> json) =>
      ChemistryRingCenter(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        r: (json['r'] as num).toDouble(),
        aromatic: json['aromatic'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'r': r,
        'aromatic': aromatic,
      };
}

class ChemistryAnnotation {
  const ChemistryAnnotation({
    required this.x,
    required this.y,
    required this.text,
    this.color,
  });

  final double x;
  final double y;
  final String text;
  final String? color;

  factory ChemistryAnnotation.fromJson(Map<String, dynamic> json) =>
      ChemistryAnnotation(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        text: json['text'] as String? ?? '',
        color: json['color'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'text': text,
        if (color != null) 'color': color,
      };
}

class ChemistryDiagram extends DiagramSpec {
  const ChemistryDiagram({
    required this.atoms,
    required this.bonds,
    this.ringCenter,
    this.annotations,
    super.title,
    super.caption,
  });

  final List<ChemistryAtom> atoms;
  final List<ChemistryBond> bonds;
  final ChemistryRingCenter? ringCenter;
  final List<ChemistryAnnotation>? annotations;

  @override
  String get kind => 'chemistry';

  factory ChemistryDiagram.fromJson(Map<String, dynamic> json) =>
      ChemistryDiagram(
        atoms: (json['atoms'] as List<dynamic>? ?? [])
            .map((e) => ChemistryAtom.fromJson(e as Map<String, dynamic>))
            .toList(),
        bonds: (json['bonds'] as List<dynamic>? ?? [])
            .map((e) => ChemistryBond.fromJson(e as Map<String, dynamic>))
            .toList(),
        ringCenter: json['ringCenter'] is Map<String, dynamic>
            ? ChemistryRingCenter.fromJson(
                json['ringCenter'] as Map<String, dynamic>)
            : null,
        annotations: (json['annotations'] as List<dynamic>?)
            ?.map(
                (e) => ChemistryAnnotation.fromJson(e as Map<String, dynamic>))
            .toList(),
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'atoms': atoms.map((a) => a.toJson()).toList(),
        'bonds': bonds.map((b) => b.toJson()).toList(),
        if (ringCenter != null) 'ringCenter': ringCenter!.toJson(),
        if (annotations != null)
          'annotations': annotations!.map((a) => a.toJson()).toList(),
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}

// ---------------------------------------------------------------------------
// 7. Biology
// ---------------------------------------------------------------------------

enum BiologyMode {
  pathway('pathway'),
  punnett('punnett'),
  pedigree('pedigree');

  const BiologyMode(this.value);
  final String value;

  static BiologyMode fromValue(String? raw) {
    return BiologyMode.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => BiologyMode.pathway,
    );
  }
}

class BiologyNode {
  const BiologyNode({
    required this.id,
    required this.x,
    required this.y,
    this.w,
    this.h,
    required this.label,
    this.sublabel,
    this.tone = 'neutral',
  });

  final String id;
  final double x;
  final double y;
  final double? w;
  final double? h;
  final String label;
  final String? sublabel;
  final String tone; // neutral | accent | warn | ok

  factory BiologyNode.fromJson(Map<String, dynamic> json) => BiologyNode(
        id: json['id'] as String? ?? '',
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        w: (json['w'] as num?)?.toDouble(),
        h: (json['h'] as num?)?.toDouble(),
        label: json['label'] as String? ?? '',
        sublabel: json['sublabel'] as String?,
        tone: json['tone'] as String? ?? 'neutral',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        if (w != null) 'w': w,
        if (h != null) 'h': h,
        'label': label,
        if (sublabel != null) 'sublabel': sublabel,
        'tone': tone,
      };
}

class BiologyEdge {
  const BiologyEdge({
    required this.from,
    required this.to,
    this.label,
    this.dashed = false,
  });

  final String from;
  final String to;
  final String? label;
  final bool dashed;

  factory BiologyEdge.fromJson(Map<String, dynamic> json) => BiologyEdge(
        from: json['from'] as String? ?? '',
        to: json['to'] as String? ?? '',
        label: json['label'] as String?,
        dashed: json['dashed'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        if (label != null) 'label': label,
        if (dashed) 'dashed': dashed,
      };
}

class PunnettSquareData {
  const PunnettSquareData({
    required this.parent1,
    required this.parent2,
    required this.cells,
    this.highlights,
  });

  final List<String> parent1;
  final List<String> parent2;
  final List<List<String>> cells;
  final List<List<int>>? highlights;

  factory PunnettSquareData.fromJson(Map<String, dynamic> json) =>
      PunnettSquareData(
        parent1: (json['parent1'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        parent2: (json['parent2'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        cells: (json['cells'] as List<dynamic>? ?? [])
            .map((row) =>
                (row as List<dynamic>).map((c) => c.toString()).toList())
            .toList(),
        highlights: (json['highlights'] as List<dynamic>?)
            ?.map((h) => (h as List<dynamic>)
                .map((v) => (v as num).toInt())
                .toList())
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'parent1': parent1,
        'parent2': parent2,
        'cells': cells,
        if (highlights != null) 'highlights': highlights,
      };
}

class BiologyDiagram extends DiagramSpec {
  const BiologyDiagram({
    required this.mode,
    this.nodes,
    this.edges,
    this.punnett,
    super.title,
    super.caption,
  });

  final BiologyMode mode;
  final List<BiologyNode>? nodes;
  final List<BiologyEdge>? edges;
  final PunnettSquareData? punnett;

  @override
  String get kind => 'biology';

  factory BiologyDiagram.fromJson(Map<String, dynamic> json) => BiologyDiagram(
        mode: BiologyMode.fromValue(json['mode'] as String?),
        nodes: (json['nodes'] as List<dynamic>?)
            ?.map((e) => BiologyNode.fromJson(e as Map<String, dynamic>))
            .toList(),
        edges: (json['edges'] as List<dynamic>?)
            ?.map((e) => BiologyEdge.fromJson(e as Map<String, dynamic>))
            .toList(),
        punnett: json['punnett'] is Map<String, dynamic>
            ? PunnettSquareData.fromJson(
                json['punnett'] as Map<String, dynamic>)
            : null,
        title: json['title'] as String?,
        caption: json['caption'] as String?,
      );

  @override
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'mode': mode.value,
        if (nodes != null) 'nodes': nodes!.map((n) => n.toJson()).toList(),
        if (edges != null) 'edges': edges!.map((e) => e.toJson()).toList(),
        if (punnett != null) 'punnett': punnett!.toJson(),
        if (title != null) 'title': title,
        if (caption != null) 'caption': caption,
      };
}
