import 'package:pariksha_test_engine/pariksha_test_engine.dart';

/// Deterministic sample test showcasing MCQ, Numerical, Hindi/Urdu RTL, LaTeX,
/// and procedural DiagramSpec rendering.
MockTest buildSampleExam() {
  return MockTest(
    id: 'demo_jee_v1',
    title: 'Pariksha Demo · JEE Main',
    subtitle: 'MCQ, Numerical, Hindi/Urdu RTL, LaTeX & Diagrams',
    examType: ExamType.jeeMain,
    code: 'PB-DEMO-01',
    durationSec: 900,
    languages: const ['en', 'hi', 'ur'],
    maxViolationsBeforeAutoSubmit: 5,
    markingSummary: '+4 / -1 (MCQ), +4 / 0 (Numerical)',
    difficulty: Difficulty.medium,
    benchmarkMean: 10,
    benchmarkStdDev: 6,
    questions: const [
      Question(
        id: 'q1',
        number: 1,
        subject: SubjectName.physics,
        topic: 'Laws of Motion',
        difficulty: Difficulty.medium,
        type: QuestionType.mcq,
        positiveMarks: 4,
        negativeMarks: 1,
        text: {
          'en': r'A block of mass $m = 2\text{ kg}$ rests on a smooth inclined plane at $\theta = 30^\circ$. What is the acceleration down the slope? (Take $g = 10\text{ m/s}^2$)',
          'hi': r'$m = 2\text{ kg}$ द्रव्यमान का एक गुटका $\theta = 30^\circ$ वाले चिकने आनत तल पर स्थित है। ढलान के अनुदिश त्वरण ज्ञात कीजिए। ($g = 10\text{ m/s}^2$ लें)',
          'ur': r'$m = 2\text{ kg}$ کمیت کا ایک بلاک $\theta = 30^\circ$ ہموار ڈھلوان پر رکھا ہے۔ ڈھلوان کے نیچے اسراع معلوم کریں۔ ($g = 10\text{ m/s}^2$ لیں)',
        },
        diagram: MechanicsDiagram(
          scene: MechanicsScene.incline,
          title: 'Free-Body Diagram on Incline',
          params: MechanicsParams(
            angleDeg: 30,
            massA: '2 kg',
            frictionLabel: 'μ = 0 (smooth)',
            forces: [
              MechanicsForce(label: 'mg sin 30°', dir: 'down_slope'),
            ],
          ),
        ),
        options: [
          QuestionOption(
            id: 'A',
            text: {
              'en': r'$5\text{ m/s}^2$',
              'hi': r'$5\text{ m/s}^2$',
              'ur': r'$5\text{ m/s}^2$',
            },
          ),
          QuestionOption(
            id: 'B',
            text: {
              'en': r'$5\sqrt{3}\text{ m/s}^2$',
              'hi': r'$5\sqrt{3}\text{ m/s}^2$',
              'ur': r'$5\sqrt{3}\text{ m/s}^2$',
            },
          ),
          QuestionOption(
            id: 'C',
            text: {
              'en': r'$10\text{ m/s}^2$',
              'hi': r'$10\text{ m/s}^2$',
              'ur': r'$10\text{ m/s}^2$',
            },
          ),
          QuestionOption(
            id: 'D',
            text: {
              'en': r'$2.5\text{ m/s}^2$',
              'hi': r'$2.5\text{ m/s}^2$',
              'ur': r'$2.5\text{ m/s}^2$',
            },
          ),
        ],
        correctAnswer: 'A',
        solution: {
          'en': r'$a = g \sin 30^\circ = 10 \times 0.5 = 5\text{ m/s}^2$.',
        },
      ),
      Question(
        id: 'q2',
        number: 2,
        subject: SubjectName.physics,
        topic: 'Current Electricity',
        difficulty: Difficulty.easy,
        type: QuestionType.numerical,
        positiveMarks: 4,
        negativeMarks: 0,
        text: {
          'en': r'In the series circuit shown below, a $12\text{ V}$ battery drives current through $R_1 = 2\,\Omega$ and $R_2 = 4\,\Omega$. Enter the current $I$ in **amperes**.',
          'hi': r'नीचे दिए गए श्रेणी परिपथ में $12\text{ V}$ की बैटरी $R_1 = 2\,\Omega$ और $R_2 = 4\,\Omega$ से जुड़ी है। धारा $I$ का मान **एम्पियर** में लिखें।',
          'ur': r'نیچے دکھائے گئے سلسلہ وار سرکٹ میں $12\text{ V}$ بیٹری $R_1 = 2\,\Omega$ اور $R_2 = 4\,\Omega$ سے جڑی ہے۔ کرنٹ $I$ کی قدر **ایمپیئر** میں درج کریں۔',
        },
        diagram: CircuitDiagram(
          title: 'Series Resistor Loop',
          elements: [
            CircuitElement(
              id: 'b1',
              type: CircuitElementType.battery,
              from: [80, 200],
              to: [80, 60],
              label: 'V',
              value: '12V',
              currentArrow: true,
            ),
            CircuitElement(
              id: 'r1',
              type: CircuitElementType.resistor,
              from: [80, 60],
              to: [300, 60],
              label: 'R₁',
              value: '2Ω',
            ),
            CircuitElement(
              id: 'r2',
              type: CircuitElementType.resistor,
              from: [300, 60],
              to: [440, 60],
              label: 'R₂',
              value: '4Ω',
            ),
            CircuitElement(
              id: 'w1',
              type: CircuitElementType.wire,
              from: [440, 60],
              to: [440, 200],
            ),
            CircuitElement(
              id: 'a1',
              type: CircuitElementType.ammeter,
              from: [440, 200],
              to: [80, 200],
              label: 'I',
            ),
          ],
          grounds: [
            [260, 200],
          ],
        ),
        correctAnswer: '2',
        numericTolerance: 0.01,
        solution: {
          'en': r'$I = \frac{V}{R_1 + R_2} = \frac{12}{2 + 4} = 2\text{ A}$.',
        },
      ),
      Question(
        id: 'q3',
        number: 3,
        subject: SubjectName.mathematics,
        topic: 'Definite Integration',
        difficulty: Difficulty.medium,
        type: QuestionType.mcq,
        positiveMarks: 4,
        negativeMarks: 1,
        text: {
          'en': r'Evaluate the shaded area under the curve $y = x^2$ from $x = 0$ to $x = 3$: $$\int_0^3 x^2 \, dx$$',
          'hi': r'वक्र $y = x^2$ के नीचे $x = 0$ से $x = 3$ तक छायांकित क्षेत्रफल का मान ज्ञात करें: $$\int_0^3 x^2 \, dx$$',
          'ur': r'منحنی $y = x^2$ کے نیچے $x = 0$ سے $x = 3$ تک سایہ دار رقبہ معلوم کریں: $$\int_0^3 x^2 \, dx$$',
        },
        diagram: FunctionPlotDiagram(
          title: 'Area Under y = x²',
          xRange: [-1, 4],
          yRange: [-1, 10],
          xLabel: 'x',
          yLabel: 'y',
          gridStep: GridStep(x: 1, y: 2),
          curves: [
            PlotCurve(
              expr: 'x^2',
              label: 'y = x^2',
              fillArea: CurveFillArea(from: 0, to: 3, opacity: 0.16),
            ),
          ],
          points: [
            PlotPoint(x: 3, y: 9, label: '(3, 9)'),
          ],
        ),
        options: [
          QuestionOption(id: 'A', text: {'en': r'$6$'}),
          QuestionOption(id: 'B', text: {'en': r'$9$'}),
          QuestionOption(id: 'C', text: {'en': r'$12$'}),
          QuestionOption(id: 'D', text: {'en': r'$27$'}),
        ],
        correctAnswer: 'B',
        solution: {
          'en': r'$\left[\frac{x^3}{3}\right]_0^3 = \frac{27}{3} = 9$.',
        },
      ),
      Question(
        id: 'q4',
        number: 4,
        subject: SubjectName.chemistry,
        topic: 'Aromatic Compounds',
        difficulty: Difficulty.easy,
        type: QuestionType.mcq,
        positiveMarks: 4,
        negativeMarks: 1,
        text: {
          'en': r'Identify the hybridization of every carbon atom in the aromatic ring shown below.',
          'hi': r'नीचे दिखाए गए ऐरोमैटिक वलय में प्रत्येक कार्बन परमाणु का संकरण पहचानिए।',
          'ur': r'نیچے دکھائی گئی ایرومیٹک رنگ میں ہر کاربن ایٹم کی ہائبرڈائزیشن پہچانیں۔',
        },
        diagram: ChemistryDiagram(
          title: 'Chlorobenzene Schematic',
          ringCenter: ChemistryRingCenter(x: 250, y: 125, r: 34, aromatic: true),
          atoms: [
            ChemistryAtom(id: 'c1', x: 250, y: 65, symbol: ''),
            ChemistryAtom(id: 'c2', x: 302, y: 95, symbol: ''),
            ChemistryAtom(id: 'c3', x: 302, y: 155, symbol: ''),
            ChemistryAtom(id: 'c4', x: 250, y: 185, symbol: ''),
            ChemistryAtom(id: 'c5', x: 198, y: 155, symbol: ''),
            ChemistryAtom(id: 'c6', x: 198, y: 95, symbol: ''),
            ChemistryAtom(id: 'cl', x: 250, y: 24, symbol: 'Cl'),
          ],
          bonds: [
            ChemistryBond(from: 'c1', to: 'c2'),
            ChemistryBond(from: 'c2', to: 'c3'),
            ChemistryBond(from: 'c3', to: 'c4'),
            ChemistryBond(from: 'c4', to: 'c5'),
            ChemistryBond(from: 'c5', to: 'c6'),
            ChemistryBond(from: 'c6', to: 'c1'),
            ChemistryBond(from: 'c1', to: 'cl'),
          ],
        ),
        options: [
          QuestionOption(id: 'A', text: {'en': r'$sp$'}),
          QuestionOption(id: 'B', text: {'en': r'$sp^2$'}),
          QuestionOption(id: 'C', text: {'en': r'$sp^3$'}),
          QuestionOption(id: 'D', text: {'en': r'$sp^3d$'}),
        ],
        correctAnswer: 'B',
      ),
    ],
  );
}
