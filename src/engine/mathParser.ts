type TokType = 'num' | 'ident' | 'op' | 'lparen' | 'rparen' | 'comma' | 'eof';

interface Token {
  type: TokType;
  lexeme: string;
  value?: number;
}

const CONSTANTS: Record<string, number> = {
  pi: Math.PI,
  e: Math.E,
  tau: Math.PI * 2,
};

const FUNCTIONS = new Set([
  'sin', 'cos', 'tan', 'asin', 'acos', 'atan',
  'sinh', 'cosh', 'tanh', 'exp', 'ln', 'log', 'log2',
  'sqrt', 'cbrt', 'abs', 'floor', 'ceil', 'round', 'sign',
  'min', 'max', 'pow', 'sec', 'csc', 'cot',
]);

function tokenize(raw: string): Token[] {
  const out: Token[] = [];
  let i = 0;
  const n = raw.length;
  while (i < n) {
    const ch = raw[i];
    if (/\s/.test(ch)) {
      i++;
      continue;
    }
    if (/[0-9]/.test(ch) || (ch === '.' && /[0-9]/.test(raw[i + 1] ?? ''))) {
      const start = i;
      let dot = false;
      while (i < n && (/[0-9]/.test(raw[i]) || (raw[i] === '.' && !dot))) {
        if (raw[i] === '.') dot = true;
        i++;
      }
      if ((raw[i] === 'e' || raw[i] === 'E')) {
        let j = i + 1;
        if (raw[j] === '+' || raw[j] === '-') j++;
        if (/[0-9]/.test(raw[j] ?? '')) {
          i = j;
          while (i < n && /[0-9]/.test(raw[i])) i++;
        }
      }
      const lex = raw.slice(start, i);
      out.push({ type: 'num', lexeme: lex, value: Number(lex) });
      continue;
    }
    if (/[A-Za-z_]/.test(ch)) {
      const start = i;
      while (i < n && /[A-Za-z0-9_]/.test(raw[i])) i++;
      out.push({ type: 'ident', lexeme: raw.slice(start, i) });
      continue;
    }
    if ('+-*/^'.includes(ch)) {
      out.push({ type: 'op', lexeme: ch });
      i++;
      continue;
    }
    if (ch === '(') {
      out.push({ type: 'lparen', lexeme: '(' });
      i++;
      continue;
    }
    if (ch === ')') {
      out.push({ type: 'rparen', lexeme: ')' });
      i++;
      continue;
    }
    if (ch === ',') {
      out.push({ type: 'comma', lexeme: ',' });
      i++;
      continue;
    }
    throw new Error(`Unexpected char: ${ch}`);
  }

  const expanded: Token[] = [];
  for (let k = 0; k < out.length; k++) {
    const cur = out[k];
    expanded.push(cur);
    const next = out[k + 1];
    if (!next) break;
    const curEnd = cur.type === 'num' || cur.type === 'rparen' || cur.type === 'ident';
    const nextStart = next.type === 'num' || next.type === 'lparen' || next.type === 'ident';
    if (!curEnd || !nextStart) continue;
    if (cur.type === 'ident' && next.type === 'lparen' && FUNCTIONS.has(cur.lexeme.toLowerCase())) {
      continue;
    }
    expanded.push({ type: 'op', lexeme: '*' });
  }
  expanded.push({ type: 'eof', lexeme: '' });
  return expanded;
}

function callFn(name: string, args: number[]): number {
  if (args.length === 0) return NaN;
  const a = args[0];
  const b = args[1];
  switch (name) {
    case 'sin': return Math.sin(a);
    case 'cos': return Math.cos(a);
    case 'tan': return Math.tan(a);
    case 'asin': return Math.asin(a);
    case 'acos': return Math.acos(a);
    case 'atan': return Math.atan(a);
    case 'sinh': return Math.sinh(a);
    case 'cosh': return Math.cosh(a);
    case 'tanh': return Math.tanh(a);
    case 'exp': return Math.exp(a);
    case 'ln': return a > 0 ? Math.log(a) : NaN;
    case 'log': return a > 0 ? Math.log10(a) : NaN;
    case 'log2': return a > 0 ? Math.log2(a) : NaN;
    case 'sqrt': return a >= 0 ? Math.sqrt(a) : NaN;
    case 'cbrt': return Math.cbrt(a);
    case 'abs': return Math.abs(a);
    case 'floor': return Math.floor(a);
    case 'ceil': return Math.ceil(a);
    case 'round': return Math.round(a);
    case 'sign': return Math.sign(a);
    case 'min': return Math.min(...args);
    case 'max': return Math.max(...args);
    case 'pow': return args.length >= 2 ? Math.pow(a, b) : NaN;
    case 'sec': return Math.abs(Math.cos(a)) < 1e-12 ? NaN : 1 / Math.cos(a);
    case 'csc': return Math.abs(Math.sin(a)) < 1e-12 ? NaN : 1 / Math.sin(a);
    case 'cot': return Math.abs(Math.sin(a)) < 1e-12 ? NaN : Math.cos(a) / Math.sin(a);
    default: return NaN;
  }
}

export function evaluateExpression(expr: string, x: number): number {
  const trimmed = expr.trim();
  if (!trimmed) return NaN;
  try {
    const tokens = tokenize(trimmed);
    let pos = 0;
    const peek = () => tokens[pos];
    const eat = () => tokens[pos++];

    const parseExpr = (): number => {
      let left = parseTerm();
      while (peek().type === 'op' && (peek().lexeme === '+' || peek().lexeme === '-')) {
        const op = eat().lexeme;
        const right = parseTerm();
        left = op === '+' ? left + right : left - right;
      }
      return left;
    };

    const parseTerm = (): number => {
      let left = parseUnary();
      while (peek().type === 'op' && (peek().lexeme === '*' || peek().lexeme === '/')) {
        const op = eat().lexeme;
        const right = parseUnary();
        left = op === '*' ? left * right : right === 0 ? NaN : left / right;
      }
      return left;
    };

    const parseUnary = (): number => {
      if (peek().type === 'op' && peek().lexeme === '+') {
        eat();
        return parseUnary();
      }
      if (peek().type === 'op' && peek().lexeme === '-') {
        eat();
        return -parseUnary();
      }
      return parsePower();
    };

    const parsePower = (): number => {
      const base = parsePrimary();
      if (peek().type === 'op' && peek().lexeme === '^') {
        eat();
        return Math.pow(base, parseUnary());
      }
      return base;
    };

    const parsePrimary = (): number => {
      const t = peek();
      if (t.type === 'num') {
        eat();
        return t.value ?? NaN;
      }
      if (t.type === 'ident') {
        eat();
        const lower = t.lexeme.toLowerCase();
        if (lower === 'x') return x;
        if (lower in CONSTANTS) return CONSTANTS[lower];
        if (FUNCTIONS.has(lower) && peek().type === 'lparen') {
          eat();
          const args: number[] = [];
          if (peek().type !== 'rparen') {
            args.push(parseExpr());
            while (peek().type === 'comma') {
              eat();
              args.push(parseExpr());
            }
          }
          if (peek().type !== 'rparen') return NaN;
          eat();
          return callFn(lower, args);
        }
        return NaN;
      }
      if (t.type === 'lparen') {
        eat();
        const val = parseExpr();
        if (peek().type !== 'rparen') return NaN;
        eat();
        return val;
      }
      return NaN;
    };

    const result = parseExpr();
    if (peek().type !== 'eof') return NaN;
    return Number.isFinite(result) ? result : NaN;
  } catch {
    return NaN;
  }
}

export function sampleFunctionSegments(
  expr: string,
  xMin: number,
  xMax: number,
  yMin: number,
  yMax: number,
  samples = 280,
): Array<{ points: Array<{ x: number; y: number }> }> {
  const count = Math.max(10, samples);
  const ySpan = Math.max(1, yMax - yMin);
  const segments: Array<{ points: Array<{ x: number; y: number }> }> = [];
  let current: Array<{ x: number; y: number }> = [];
  let prevY: number | null = null;

  for (let i = 0; i <= count; i++) {
    const x = xMin + ((xMax - xMin) * i) / count;
    const y = evaluateExpression(expr, x);
    if (!Number.isFinite(y) || Math.abs(y) > 1e6) {
      if (current.length > 1) segments.push({ points: current });
      current = [];
      prevY = null;
      continue;
    }
    if (prevY !== null) {
      const dy = Math.abs(y - prevY);
      if ((y - yMin) * (prevY - yMin) < 0 && dy > ySpan * 1.4 || dy > ySpan * 2.1) {
        if (current.length > 1) segments.push({ points: current });
        current = [];
      }
    }
    current.push({ x, y });
    prevY = y;
  }
  if (current.length > 1) segments.push({ points: current });
  return segments;
}
