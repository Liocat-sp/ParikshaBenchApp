import React from 'react';
import katex from 'katex';

interface MathTextProps {
  text: string;
  dir?: 'ltr' | 'rtl';
  className?: string;
}

type Token =
  | { kind: 'text'; value: string }
  | { kind: 'inlineMath'; value: string }
  | { kind: 'displayMath'; value: string }
  | { kind: 'bold'; value: string }
  | { kind: 'code'; value: string };

function tokenize(input: string): Token[] {
  const out: Token[] = [];
  let buf = '';
  let i = 0;

  const flush = () => {
    if (buf) {
      out.push({ kind: 'text', value: buf });
      buf = '';
    }
  };

  while (i < input.length) {
    if (input[i] === '\\' && input[i + 1] === '$') {
      buf += '$';
      i += 2;
      continue;
    }
    if (input.startsWith('$$', i)) {
      const close = input.indexOf('$$', i + 2);
      if (close !== -1) {
        flush();
        out.push({ kind: 'displayMath', value: input.slice(i + 2, close).trim() });
        i = close + 2;
        continue;
      }
    }
    if (input[i] === '$') {
      let close = i + 1;
      let found = false;
      while (close < input.length) {
        if (input[close] === '\\' && close + 1 < input.length) {
          close += 2;
          continue;
        }
        if (input[close] === '$') {
          found = true;
          break;
        }
        close++;
      }
      if (found && close > i + 1) {
        flush();
        out.push({ kind: 'inlineMath', value: input.slice(i + 1, close).trim() });
        i = close + 1;
        continue;
      }
    }
    if (input.startsWith('**', i)) {
      const close = input.indexOf('**', i + 2);
      if (close !== -1 && close > i + 2) {
        flush();
        out.push({ kind: 'bold', value: input.slice(i + 2, close) });
        i = close + 2;
        continue;
      }
    }
    if (input[i] === '`') {
      const close = input.indexOf('`', i + 1);
      if (close !== -1 && close > i + 1) {
        flush();
        out.push({ kind: 'code', value: input.slice(i + 1, close) });
        i = close + 1;
        continue;
      }
    }
    buf += input[i];
    i++;
  }
  flush();
  return out;
}

function renderKatex(latex: string, displayMode: boolean): string {
  try {
    return katex.renderToString(latex, {
      displayMode,
      throwOnError: false,
      strict: false,
    });
  } catch {
    return latex;
  }
}

export const MathText: React.FC<MathTextProps> = ({ text, dir = 'ltr', className = '' }) => {
  const tokens = tokenize(text);
  return (
    <div dir={dir} className={`${dir === 'rtl' ? 'font-urdu text-right' : 'text-left'} leading-relaxed ${className}`}>
      {tokens.map((tok, idx) => {
        if (tok.kind === 'displayMath') {
          return (
            <div
              key={idx}
              dir="ltr"
              className="my-2 overflow-x-auto text-center"
              dangerouslySetInnerHTML={{ __html: renderKatex(tok.value, true) }}
            />
          );
        }
        if (tok.kind === 'inlineMath') {
          return (
            <span
              key={idx}
              dir="ltr"
              className="inline-block align-middle mx-0.5"
              dangerouslySetInnerHTML={{ __html: renderKatex(tok.value, false) }}
            />
          );
        }
        if (tok.kind === 'bold') {
          return <strong key={idx} className="font-semibold text-[#142033]">{tok.value}</strong>;
        }
        if (tok.kind === 'code') {
          return (
            <code key={idx} className="px-1.5 py-0.5 rounded bg-[#EEF1F5] border border-[#DFE3EA] text-[0.9em] font-mono">
              {tok.value}
            </code>
          );
        }
        return <React.Fragment key={idx}>{tok.value}</React.Fragment>;
      })}
    </div>
  );
};
