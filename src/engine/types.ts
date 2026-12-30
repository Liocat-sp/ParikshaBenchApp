export type ExamType = 'JEE_MAIN' | 'JEE_ADV' | 'NEET_UG';
export type SubjectName = 'Physics' | 'Chemistry' | 'Mathematics' | 'Botany' | 'Zoology';
export type Difficulty = 'Easy' | 'Medium' | 'Hard';
export type QuestionType = 'MCQ' | 'NUMERICAL';
export type QuestionStatus = 'not_visited' | 'not_answered' | 'answered' | 'marked' | 'answered_marked';
export type ViolationType =
  | 'FULLSCREEN_EXIT'
  | 'TAB_SWITCH'
  | 'WINDOW_BLUR'
  | 'COPY_ATTEMPT'
  | 'CONTEXT_MENU'
  | 'SHORTCUT_BLOCKED'
  | 'CAMERA_LOST'
  | 'IDLE_ANOMALY'
  | 'AUTO_TERMINATED';
export type SeverityLevel = 'low' | 'medium' | 'high' | 'critical';
export type RiskLevel = 'low' | 'moderate' | 'high';
export type AttemptStatus = 'completed' | 'auto_terminated' | 'force_submitted';
export type LocalizedText = Record<string, string>;

export interface FunctionPlotDiagram {
  kind: 'functionPlot';
  xRange: [number, number];
  yRange: [number, number];
  xLabel?: string;
  yLabel?: string;
  gridStep?: { x: number; y: number };
  curves: Array<{
    expr: string;
    color?: string;
    label?: string;
    strokeWidth?: number;
    dashed?: boolean;
    fillArea?: { from: number; to: number; color?: string; opacity?: number };
  }>;
  points?: Array<{ x: number; y: number; label?: string; color?: string }>;
  asymptotes?: Array<{ x?: number; y?: number; label?: string }>;
  title?: string;
  caption?: string;
}

export interface CircuitElement {
  id: string;
  type: 'resistor' | 'capacitor' | 'inductor' | 'battery' | 'ammeter' | 'voltmeter' | 'switch' | 'diode' | 'wire';
  from: [number, number];
  to: [number, number];
  label?: string;
  value?: string;
  currentArrow?: boolean;
  reversePolarity?: boolean;
}

export interface CircuitDiagram {
  kind: 'circuit';
  width?: number;
  height?: number;
  elements: CircuitElement[];
  nodes?: Array<{ pos: [number, number]; label?: string; dot?: boolean }>;
  grounds?: Array<[number, number]>;
  title?: string;
  caption?: string;
}

export interface MechanicsDiagram {
  kind: 'mechanics';
  scene: 'incline' | 'atwood' | 'spring_block' | 'projectile' | 'pendulum';
  params: {
    angleDeg?: number;
    massA?: string;
    massB?: string;
    frictionLabel?: string;
    velocityLabel?: string;
    springK?: string;
    gravityLabel?: string;
    lengthLabel?: string;
    forces?: Array<{
      label: string;
      dir: 'up' | 'down' | 'left' | 'right' | 'up_slope' | 'down_slope' | 'normal';
      color?: string;
    }>;
  };
  title?: string;
  caption?: string;
}

export interface OpticsDiagram {
  kind: 'optics';
  element: 'convex_lens' | 'concave_lens' | 'concave_mirror' | 'convex_mirror' | 'prism';
  focalLengthPx?: number;
  objectDistPx?: number;
  objectHeightPx?: number;
  objectLabel?: string;
  imageLabel?: string;
  prismAngleDeg?: number;
  incidentAngleLabel?: string;
  title?: string;
  caption?: string;
}

export interface GeometryDiagram {
  kind: 'geometry';
  xRange: [number, number];
  yRange: [number, number];
  showAxes?: boolean;
  shapes: Array<{
    type: 'polygon' | 'circle' | 'line' | 'dashed' | 'point' | 'arc' | 'rightAngle';
    points?: Array<[number, number]>;
    center?: [number, number];
    radius?: number;
    color?: string;
    fill?: string;
    label?: string;
    labelOffset?: [number, number];
  }>;
  title?: string;
  caption?: string;
}

export interface ChemistryDiagram {
  kind: 'chemistry';
  atoms: Array<{
    id: string;
    x: number;
    y: number;
    symbol: string;
    charge?: string;
    color?: string;
    lonePairs?: number;
  }>;
  bonds: Array<{
    from: string;
    to: string;
    order?: 1 | 2 | 3;
    stereo?: 'wedge' | 'dash';
  }>;
  ringCenter?: { x: number; y: number; r: number; aromatic?: boolean };
  annotations?: Array<{ x: number; y: number; text: string; color?: string }>;
  title?: string;
  caption?: string;
}

export interface BiologyDiagram {
  kind: 'biology';
  mode: 'pathway' | 'punnett' | 'pedigree';
  nodes?: Array<{
    id: string;
    x: number;
    y: number;
    w?: number;
    h?: number;
    label: string;
    sublabel?: string;
    tone?: 'neutral' | 'accent' | 'warn' | 'ok';
  }>;
  edges?: Array<{ from: string; to: string; label?: string; dashed?: boolean }>;
  punnett?: {
    parent1: string[];
    parent2: string[];
    cells: string[][];
    highlights?: Array<[number, number]>;
  };
  title?: string;
  caption?: string;
}

export type DiagramSpec =
  | FunctionPlotDiagram
  | CircuitDiagram
  | MechanicsDiagram
  | OpticsDiagram
  | GeometryDiagram
  | ChemistryDiagram
  | BiologyDiagram;

export interface QuestionOption {
  id: string;
  text: LocalizedText;
}

export interface Question {
  id: string;
  number: number;
  subject: SubjectName;
  topic: string;
  difficulty: Difficulty;
  type: QuestionType;
  positiveMarks: number;
  negativeMarks: number;
  text: LocalizedText;
  diagram?: DiagramSpec;
  options?: QuestionOption[];
  correctAnswer: string;
  numericTolerance?: number;
  solution?: LocalizedText;
}

export interface MockTest {
  id: string;
  title: string;
  subtitle?: string;
  examType: ExamType;
  code: string;
  durationSec: number;
  subjects: SubjectName[];
  languages: string[];
  markingSummary?: string;
  difficulty: Difficulty;
  maxViolationsBeforeAutoSubmit: number;
  description?: string;
  syllabusTags: string[];
  benchmarkMean: number;
  benchmarkStdDev: number;
  questions: Question[];
}

export interface ProctorEventRecord {
  eventId: string;
  attemptId: string;
  userId: string;
  type: ViolationType;
  severity: SeverityLevel;
  questionNumber: number;
  elapsedSec: number;
  durationAwaySec: number;
  detail: string;
  timestampIso: string;
}

export interface DetailedResultAnalytics {
  score: number;
  maxScore: number;
  percentage: number;
  correctCount: number;
  incorrectCount: number;
  unattemptedCount: number;
  accuracy: number;
  estimatedPercentile: number;
  estimatedRankRange: string;
  bySubject: Array<{
    subject: SubjectName;
    score: number;
    maxScore: number;
    correct: number;
    incorrect: number;
    unattempted: number;
    accuracy: number;
    avgTimeSec: number;
    totalTimeSec: number;
  }>;
  byTopic: Array<{
    subject: SubjectName;
    topic: string;
    correct: number;
    incorrect: number;
    unattempted: number;
    accuracy: number;
  }>;
  byDifficulty: Array<{
    difficulty: Difficulty;
    correct: number;
    incorrect: number;
    unattempted: number;
    accuracy: number;
  }>;
  timeOutcome: Array<{
    questionId: string;
    number: number;
    subject: SubjectName;
    topic: string;
    timeSec: number;
    outcome: 'correct' | 'incorrect' | 'unattempted';
    bucket: 'Skipped' | 'Ideal Solve' | 'Slow Correct' | 'Rushed Mistake' | 'Slow Trap';
  }>;
}

export interface EngineSubmitPayload {
  attemptId: string;
  testId: string;
  userId: string;
  candidateName: string;
  status: AttemptStatus;
  language: string;
  answers: Record<string, string | null>;
  timings: Record<string, number>;
  events: ProctorEventRecord[];
  timeTakenSec: number;
  analytics: DetailedResultAnalytics;
  integrityScore: number;
  riskLevel: RiskLevel;
  submittedAtIso: string;
}
