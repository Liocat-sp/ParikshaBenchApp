import React from 'react';
import type {
  BiologyDiagram,
  ChemistryDiagram,
  CircuitDiagram,
  CircuitElement,
  DiagramSpec,
  FunctionPlotDiagram,
  GeometryDiagram,
  MechanicsDiagram,
  OpticsDiagram,
} from '../engine/types';
import { evaluateExpression, sampleFunctionSegments } from '../engine/mathParser';

const INK = '#142033';
const MUTED = '#526075';
const GRID = '#E2E7EE';
const ACCENT = '#1D4ED8';
const OK = '#047857';
const WARN = '#B45309';
const DANGER = '#B91C1C';

function renderFunctionPlot(spec: FunctionPlotDiagram) {
  const W = 540;
  const H = 315;
  const pad = { top: 38, right: 28, bottom: 42, left: 56 };
  const plotW = W - pad.left - pad.right;
  const plotH = H - pad.top - pad.bottom;

  const [xMin, xMax] = spec.xRange;
  const [yMin, yMax] = spec.yRange;
  const sx = (x: number) => pad.left + ((x - xMin) / (xMax - xMin)) * plotW;
  const sy = (y: number) => pad.top + plotH - ((y - yMin) / (yMax - yMin)) * plotH;

  const stepX = spec.gridStep?.x ?? Math.max(0.5, Number(((xMax - xMin) / 6).toPrecision(1)));
  const stepY = spec.gridStep?.y ?? Math.max(0.5, Number(((yMax - yMin) / 5).toPrecision(1)));

  const xTicks: number[] = [];
  for (let x = Math.ceil(xMin / stepX) * stepX; x <= xMax + 1e-9; x += stepX) {
    xTicks.push(Number(x.toFixed(4)));
  }
  const yTicks: number[] = [];
  for (let y = Math.ceil(yMin / stepY) * stepY; y <= yMax + 1e-9; y += stepY) {
    yTicks.push(Number(y.toFixed(4)));
  }

  const axisXPos = yMin <= 0 && yMax >= 0 ? sy(0) : pad.top + plotH;
  const axisYPos = xMin <= 0 && xMax >= 0 ? sx(0) : pad.left;

  const clipId = `plot-clip-${Math.abs(
    (spec.curves[0]?.expr ?? 'c').split('').reduce((a, b) => (a * 31 + b.charCodeAt(0)) | 0, 7),
  )}`;

  const palette = [ACCENT, DANGER, OK, WARN];
  const labeledCurves = spec.curves
    .map((c, idx) => ({ ...c, color: c.color ?? palette[idx % palette.length] }))
    .filter((c) => Boolean(c.label));

  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-auto max-h-[305px]" role="img" aria-label={spec.title ?? 'Function plot diagram'}>
      <defs>
        <clipPath id={clipId}>
          <rect x={pad.left} y={pad.top} width={plotW} height={plotH} />
        </clipPath>
        <marker id="axisArrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
          <path d="M 0 1 L 10 5 L 0 9 z" fill={INK} />
        </marker>
      </defs>

      <rect x={pad.left} y={pad.top} width={plotW} height={plotH} fill="#FAFBFC" stroke={GRID} strokeWidth={1} />

      {xTicks.map((t) => (
        <g key={`xt-${t}`}>
          <line x1={sx(t)} y1={pad.top} x2={sx(t)} y2={pad.top + plotH} stroke={GRID} strokeWidth={1} />
          <text x={sx(t)} y={pad.top + plotH + 16} textAnchor="middle" fontSize="11" fill={MUTED} fontFamily="IBM Plex Mono, monospace">
            {Number.isInteger(t) ? t : t.toFixed(1)}
          </text>
        </g>
      ))}
      {yTicks.map((t) => (
        <g key={`yt-${t}`}>
          <line x1={pad.left} y1={sy(t)} x2={pad.left + plotW} y2={sy(t)} stroke={GRID} strokeWidth={1} />
          <text x={pad.left - 10} y={sy(t) + 4} textAnchor="end" fontSize="11" fill={MUTED} fontFamily="IBM Plex Mono, monospace">
            {Number.isInteger(t) ? t : t.toFixed(1)}
          </text>
        </g>
      ))}

      <line x1={pad.left} y1={axisXPos} x2={pad.left + plotW + 10} y2={axisXPos} stroke={INK} strokeWidth={1.4} markerEnd="url(#axisArrow)" />
      <line x1={axisYPos} y1={pad.top + plotH} x2={axisYPos} y2={pad.top - 10} stroke={INK} strokeWidth={1.4} markerEnd="url(#axisArrow)" />

      <text x={pad.left + plotW} y={H - 8} textAnchor="end" fontSize="12" fontWeight={600} fill={INK} fontFamily="Plus Jakarta Sans, sans-serif">
        {spec.xLabel ?? 'x'}
      </text>
      <text x={pad.left - 10} y={pad.top - 18} textAnchor="end" fontSize="12" fontWeight={600} fill={INK} fontFamily="Plus Jakarta Sans, sans-serif">
        {spec.yLabel ?? 'y'}
      </text>

      <g clipPath={`url(#${clipId})`}>
        {spec.asymptotes?.map((a, idx) =>
          a.x !== undefined ? (
            <line key={`ax-${idx}`} x1={sx(a.x)} y1={pad.top} x2={sx(a.x)} y2={pad.top + plotH} stroke="#94A3B8" strokeWidth={1.2} strokeDasharray="5 4" />
          ) : a.y !== undefined ? (
            <line key={`ay-${idx}`} x1={pad.left} y1={sy(a.y)} x2={pad.left + plotW} y2={sy(a.y)} stroke="#94A3B8" strokeWidth={1.2} strokeDasharray="5 4" />
          ) : null,
        )}

        {spec.curves.map((curve, idx) => {
          if (!curve.fillArea) return null;
          const { from, to, color = palette[idx % palette.length], opacity = 0.14 } = curve.fillArea;
          const steps = 80;
          const pts: string[] = [`${sx(from).toFixed(1)},${sy(0).toFixed(1)}`];
          for (let i = 0; i <= steps; i++) {
            const x = from + ((to - from) * i) / steps;
            const y = evaluateExpression(curve.expr, x);
            if (Number.isFinite(y)) pts.push(`${sx(x).toFixed(1)},${sy(y).toFixed(1)}`);
          }
          pts.push(`${sx(to).toFixed(1)},${sy(0).toFixed(1)}`);
          return <polygon key={`area-${idx}`} points={pts.join(' ')} fill={color} fillOpacity={opacity} />;
        })}

        {spec.curves.map((curve, idx) => {
          const color = curve.color ?? palette[idx % palette.length];
          const segments = sampleFunctionSegments(curve.expr, xMin, xMax, yMin, yMax, 280);
          return (
            <g key={`curve-${idx}`}>
              {segments.map((seg, sIdx) => {
                const d = seg.points.map((p, i) => `${i === 0 ? 'M' : 'L'} ${sx(p.x).toFixed(1)} ${sy(p.y).toFixed(1)}`).join(' ');
                return (
                  <path
                    key={sIdx}
                    d={d}
                    fill="none"
                    stroke={color}
                    strokeWidth={curve.strokeWidth ?? 2.2}
                    strokeDasharray={curve.dashed ? '6 4' : undefined}
                    strokeLinejoin="round"
                  />
                );
              })}
            </g>
          );
        })}
      </g>

      {spec.points?.map((pt, idx) => (
        <g key={`pt-${idx}`}>
          <line x1={sx(pt.x)} y1={axisXPos} x2={sx(pt.x)} y2={sy(pt.y)} stroke="#94A3B8" strokeWidth={1} strokeDasharray="3 3" />
          <circle cx={sx(pt.x)} cy={sy(pt.y)} r={4.2} fill={pt.color ?? DANGER} stroke="#FFFFFF" strokeWidth={1.5} />
          {pt.label && (
            <text x={sx(pt.x) + 8} y={sy(pt.y) - 8} fontSize="11" fontWeight={600} fill={INK} stroke="#FFFFFF" strokeWidth={3.5} paintOrder="stroke" fontFamily="IBM Plex Mono, monospace">
              {pt.label}
            </text>
          )}
        </g>
      ))}

      {labeledCurves.length > 0 && (
        <g transform={`translate(${pad.left + plotW}, 18)`}>
          {labeledCurves.map((curve, idx) => {
            const offset = -(labeledCurves.length - 1 - idx) * 145;
            return (
              <g key={`leg-${idx}`} transform={`translate(${offset}, 0)`}>
                <line x1={-124} y1={-4} x2={-108} y2={-4} stroke={curve.color} strokeWidth={2.2} strokeDasharray={curve.dashed ? '4 2' : undefined} />
                <text x={-102} y={0} fontSize="10.5" fill={INK} fontFamily="IBM Plex Mono, monospace">{curve.label}</text>
              </g>
            );
          })}
        </g>
      )}
    </svg>
  );
}

function renderCircuitElement(el: CircuitElement, idx: number) {
  const [x1, y1] = el.from;
  const [x2, y2] = el.to;
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy);
  const angle = (Math.atan2(dy, dx) * 180) / Math.PI;
  const mx = (x1 + x2) / 2;
  const my = (y1 + y2) / 2;
  const bodyLen = Math.min(len * 0.56, 56);
  const isHorizontal = Math.abs(dy) < Math.abs(dx);
  const labelX = isHorizontal ? mx : mx + 22;
  const labelY = isHorizontal ? my - 16 : my;

  let symbol: React.ReactNode = null;
  if (el.type === 'wire') {
    symbol = <line x1={0} y1={0} x2={len} y2={0} stroke={INK} strokeWidth={1.8} />;
  } else if (el.type === 'resistor') {
    const start = (len - bodyLen) / 2;
    const step = bodyLen / 6;
    const zig = [
      `M 0 0 L ${start} 0`,
      `L ${start + step * 0.5} -8`,
      `L ${start + step * 1.5} 8`,
      `L ${start + step * 2.5} -8`,
      `L ${start + step * 3.5} 8`,
      `L ${start + step * 4.5} -8`,
      `L ${start + step * 5.5} 8`,
      `L ${start + bodyLen} 0 L ${len} 0`,
    ].join(' ');
    symbol = <path d={zig} fill="none" stroke={INK} strokeWidth={1.8} strokeLinejoin="round" />;
  } else if (el.type === 'capacitor') {
    const mid = len / 2;
    symbol = (
      <g>
        <line x1={0} y1={0} x2={mid - 6} y2={0} stroke={INK} strokeWidth={1.8} />
        <line x1={mid - 6} y1={-15} x2={mid - 6} y2={15} stroke={ACCENT} strokeWidth={2.4} />
        <line x1={mid + 6} y1={-15} x2={mid + 6} y2={15} stroke={ACCENT} strokeWidth={2.4} />
        <line x1={mid + 6} y1={0} x2={len} y2={0} stroke={INK} strokeWidth={1.8} />
      </g>
    );
  } else if (el.type === 'inductor') {
    const start = (len - bodyLen) / 2;
    const r = bodyLen / 8;
    const arcs = [0, 1, 2, 3].map((i) => `A ${r} ${r} 0 0 1 ${start + (i + 1) * 2 * r} 0`).join(' ');
    symbol = <path d={`M 0 0 L ${start} 0 ${arcs} L ${len} 0`} fill="none" stroke={INK} strokeWidth={1.8} />;
  } else if (el.type === 'battery') {
    const mid = len / 2;
    const longX = el.reversePolarity ? mid + 5 : mid - 5;
    const shortX = el.reversePolarity ? mid - 5 : mid + 5;
    symbol = (
      <g>
        <line x1={0} y1={0} x2={mid - 5} y2={0} stroke={INK} strokeWidth={1.8} />
        <line x1={longX} y1={-17} x2={longX} y2={17} stroke={INK} strokeWidth={2} />
        <line x1={shortX} y1={-9} x2={shortX} y2={9} stroke={DANGER} strokeWidth={3.2} />
        <text x={longX + (el.reversePolarity ? 6 : -11)} y={-10} fontSize="12" fontWeight={700} fill={INK}>+</text>
        <line x1={mid + 5} y1={0} x2={len} y2={0} stroke={INK} strokeWidth={1.8} />
      </g>
    );
  } else if (el.type === 'ammeter' || el.type === 'voltmeter') {
    const mid = len / 2;
    const letter = el.type === 'ammeter' ? 'A' : 'V';
    symbol = (
      <g>
        <line x1={0} y1={0} x2={mid - 15} y2={0} stroke={INK} strokeWidth={1.8} />
        <circle cx={mid} cy={0} r={15} fill="#FFFFFF" stroke={ACCENT} strokeWidth={1.8} />
        <text x={mid} y={4} textAnchor="middle" fontSize="12" fontWeight={700} fill={ACCENT} transform={`rotate(${-angle} ${mid} 0)`}>
          {letter}
        </text>
        <line x1={mid + 15} y1={0} x2={len} y2={0} stroke={INK} strokeWidth={1.8} />
      </g>
    );
  } else if (el.type === 'switch') {
    const mid = len / 2;
    symbol = (
      <g>
        <line x1={0} y1={0} x2={mid - 14} y2={0} stroke={INK} strokeWidth={1.8} />
        <circle cx={mid - 14} cy={0} r={3} fill="#FFFFFF" stroke={INK} strokeWidth={1.5} />
        <line x1={mid - 12} y1={-1} x2={mid + 12} y2={-12} stroke={WARN} strokeWidth={2} />
        <circle cx={mid + 14} cy={0} r={3} fill="#FFFFFF" stroke={INK} strokeWidth={1.5} />
        <line x1={mid + 14} y1={0} x2={len} y2={0} stroke={INK} strokeWidth={1.8} />
      </g>
    );
  } else if (el.type === 'diode') {
    const mid = len / 2;
    symbol = (
      <g>
        <line x1={0} y1={0} x2={mid - 10} y2={0} stroke={INK} strokeWidth={1.8} />
        <polygon points={`${mid - 10},-10 ${mid - 10},10 ${mid + 10},0`} fill="#FFFFFF" stroke={INK} strokeWidth={1.8} />
        <line x1={mid + 10} y1={-10} x2={mid + 10} y2={10} stroke={INK} strokeWidth={2.2} />
        <line x1={mid + 10} y1={0} x2={len} y2={0} stroke={INK} strokeWidth={1.8} />
      </g>
    );
  }

  return (
    <g key={el.id || idx}>
      <g transform={`translate(${x1}, ${y1}) rotate(${angle})`}>
        {symbol}
        {el.currentArrow && (
          <path d={`M ${len * 0.24 - 4} -4 L ${len * 0.24 + 4} 0 L ${len * 0.24 - 4} 4`} fill="none" stroke={DANGER} strokeWidth={1.6} />
        )}
      </g>
      {(el.label || el.value) && (
        <text x={labelX} y={labelY} textAnchor={isHorizontal ? 'middle' : 'start'} fontSize="11.5" fontWeight={600} fill={INK} fontFamily="IBM Plex Mono, monospace">
          {el.label}{el.label && el.value ? ' = ' : ''}{el.value}
        </text>
      )}
    </g>
  );
}

function renderCircuit(spec: CircuitDiagram) {
  const W = spec.width ?? 520;
  const H = spec.height ?? 260;
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-auto max-h-[280px]" role="img" aria-label={spec.title ?? 'Electrical circuit schematic'}>
      {spec.elements.map((el, i) => renderCircuitElement(el, i))}
      {spec.grounds?.map(([x, y], i) => (
        <g key={`g-${i}`} transform={`translate(${x}, ${y})`}>
          <line x1={0} y1={0} x2={0} y2={12} stroke={INK} strokeWidth={1.8} />
          <line x1={-12} y1={12} x2={12} y2={12} stroke={INK} strokeWidth={2} />
          <line x1={-8} y1={17} x2={8} y2={17} stroke={INK} strokeWidth={1.6} />
          <line x1={-4} y1={22} x2={4} y2={22} stroke={INK} strokeWidth={1.4} />
        </g>
      ))}
      {spec.nodes?.map((n, i) => (
        <g key={`n-${i}`}>
          {n.dot !== false && <circle cx={n.pos[0]} cy={n.pos[1]} r={3.5} fill={INK} />}
          {n.label && (
            <text x={n.pos[0] + 6} y={n.pos[1] - 7} fontSize="11.5" fontWeight={700} fill={ACCENT} fontFamily="IBM Plex Mono, monospace">
              {n.label}
            </text>
          )}
        </g>
      ))}
    </svg>
  );
}

function renderMechanics(spec: MechanicsDiagram) {
  const W = 520;
  const H = 280;
  const p = spec.params;

  if (spec.scene === 'incline') {
    const theta = ((p.angleDeg ?? 30) * Math.PI) / 180;
    const bx = 90;
    const by = 235;
    const baseLen = 300;
    const h = Math.min(180, Math.tan(theta) * baseLen);
    const topX = bx + h / Math.tan(theta);
    const topY = by - h;
    const midX = (bx + topX) / 2;
    const midY = (by + topY) / 2;
    const deg = p.angleDeg ?? 30;
    const mgX = midX - 21 * Math.sin(theta);
    const mgYStart = midY + (21 * Math.sin(theta) * Math.sin(theta)) / Math.max(0.25, Math.cos(theta));
    const mgYEnd = Math.min(by - 10, mgYStart + 58);

    return (
      <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-auto max-h-[270px]" role="img" aria-label={spec.title ?? 'Inclined plane mechanics diagram'}>
        <defs>
          <marker id="vecBlue" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M 0 1 L 10 5 L 0 9 z" fill={ACCENT} /></marker>
          <marker id="vecRed" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M 0 1 L 10 5 L 0 9 z" fill={DANGER} /></marker>
          <marker id="vecGreen" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M 0 1 L 10 5 L 0 9 z" fill={OK} /></marker>
        </defs>
        <line x1={40} y1={by} x2={470} y2={by} stroke={INK} strokeWidth={2} />
        {[...Array(14)].map((_, i) => <line key={i} x1={55 + i * 30} y1={by} x2={45 + i * 30} y2={by + 9} stroke="#94A3B8" strokeWidth={1.2} />)}
        <polygon points={`${bx},${by} ${topX},${by} ${topX},${topY}`} fill="#EEF1F5" stroke={INK} strokeWidth={2} />
        <path d={`M ${bx + 42} ${by} A 42 42 0 0 0 ${bx + 42 * Math.cos(theta)} ${by - 42 * Math.sin(theta)}`} fill="none" stroke={ACCENT} strokeWidth={1.5} />
        <text x={bx + 50} y={by - 10} fontSize="12" fontWeight={600} fill={ACCENT} fontFamily="IBM Plex Mono, monospace">{deg}°</text>
        <g transform={`translate(${midX}, ${midY}) rotate(${-deg})`}>
          <rect x={-32} y={-42} width={64} height={42} fill="#FFFFFF" stroke={INK} strokeWidth={2} rx={2} />
          <text x={0} y={-17} textAnchor="middle" fontSize="13" fontWeight={700} fill={INK} stroke="#FFFFFF" strokeWidth={3} paintOrder="stroke" fontFamily="IBM Plex Mono, monospace">{p.massA ?? 'm'}</text>
          <line x1={0} y1={-42} x2={0} y2={-92} stroke={OK} strokeWidth={2} markerEnd="url(#vecGreen)" />
          <text x={8} y={-78} fontSize="12" fontWeight={700} fill={OK}>N</text>
          {p.forces?.map((f, idx) =>
            f.dir === 'up_slope' ? (
              <g key={idx}>
                <line x1={32} y1={-21} x2={86} y2={-21} stroke={f.color ?? ACCENT} strokeWidth={2} markerEnd="url(#vecBlue)" />
                <text x={60} y={-28} textAnchor="middle" fontSize="11.5" fontWeight={600} fill={f.color ?? ACCENT}>{f.label}</text>
              </g>
            ) : f.dir === 'down_slope' ? (
              <g key={idx}>
                <line x1={-32} y1={-21} x2={-86} y2={-21} stroke={f.color ?? DANGER} strokeWidth={2} markerEnd="url(#vecRed)" />
                <text x={-62} y={-28} textAnchor="middle" fontSize="11.5" fontWeight={600} fill={f.color ?? DANGER}>{f.label}</text>
              </g>
            ) : null,
          )}
        </g>
        <line x1={mgX} y1={mgYStart} x2={mgX} y2={mgYEnd} stroke={DANGER} strokeWidth={2} markerEnd="url(#vecRed)" />
        <text x={mgX + 9} y={mgYEnd - 6} fontSize="12" fontWeight={700} fill={DANGER} stroke="#EEF1F5" strokeWidth={3.5} paintOrder="stroke">mg</text>
        {p.frictionLabel && (
          <text x={445} y={40} textAnchor="end" fontSize="12" fontWeight={600} fill={MUTED} fontFamily="IBM Plex Mono, monospace">{p.frictionLabel}</text>
        )}
      </svg>
    );
  }

  return null;
}

function renderOptics(spec: OpticsDiagram) {
  const W = 540;
  const H = 260;
  const axisY = 138;
  const cx = 290;
  const f = spec.focalLengthPx ?? 90;
  const u = spec.objectDistPx ?? 160;
  const hObj = spec.objectHeightPx ?? 56;
  const isConvex = spec.element === 'convex_lens';
  const objX = cx - u;
  const imgX = isConvex && u > f ? cx + (u * f) / (u - f) : cx - (u * f) / (u + f);
  const imgH = isConvex && u > f ? -hObj * ((imgX - cx) / u) : hObj * (Math.abs(imgX - cx) / u);

  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-auto max-h-[260px]" role="img" aria-label={spec.title ?? 'Ray optics diagram'}>
      <line x1={24} y1={axisY} x2={W - 24} y2={axisY} stroke={INK} strokeWidth={1.2} strokeDasharray="6 4" />
      <path d={`M ${cx} ${axisY - 96} Q ${cx + 22} ${axisY} ${cx} ${axisY + 96} Q ${cx - 22} ${axisY} ${cx} ${axisY - 96} Z`} fill="#EFF6FF" stroke={ACCENT} strokeWidth={2} />
      {[cx - f, cx + f, cx - 2 * f, cx + 2 * f].map((fx, i) =>
        fx > 24 && fx < W - 24 ? (
          <g key={i}>
            <circle cx={fx} cy={axisY} r={3} fill={INK} />
            <text x={fx} y={axisY + 18} textAnchor="middle" fontSize="11" fontWeight={600} fill={MUTED} fontFamily="IBM Plex Mono, monospace">{['F₁', 'F₂', '2F₁', '2F₂'][i]}</text>
          </g>
        ) : null,
      )}
      <line x1={objX} y1={axisY} x2={objX} y2={axisY - hObj} stroke={INK} strokeWidth={2.6} />
      <polygon points={`${objX - 5},${axisY - hObj + 8} ${objX},${axisY - hObj} ${objX + 5},${axisY - hObj + 8}`} fill={INK} />
      <text x={objX} y={axisY - hObj - 8} textAnchor="middle" fontSize="11.5" fontWeight={600} fill={INK}>{spec.objectLabel ?? 'Object'}</text>
      <line x1={objX} y1={axisY - hObj} x2={cx} y2={axisY - hObj} stroke={DANGER} strokeWidth={1.6} />
      <line x1={cx} y1={axisY - hObj} x2={Math.min(W - 20, imgX)} y2={axisY + (isConvex && u > f ? imgH : -imgH)} stroke={DANGER} strokeWidth={1.6} />
      <line x1={objX} y1={axisY - hObj} x2={Math.min(W - 20, imgX)} y2={axisY + (isConvex && u > f ? imgH : -imgH)} stroke={OK} strokeWidth={1.6} />
      {imgX > 30 && imgX < W - 24 && (
        <g>
          <line x1={imgX} y1={axisY} x2={imgX} y2={axisY + imgH} stroke={ACCENT} strokeWidth={2.2} />
          <text x={imgX} y={axisY + imgH + 16} textAnchor="middle" fontSize="11.5" fontWeight={600} fill={ACCENT}>{spec.imageLabel ?? 'Image'}</text>
        </g>
      )}
    </svg>
  );
}

function renderGeometry(spec: GeometryDiagram) {
  const W = 500;
  const H = 280;
  const pad = 32;
  const [xMin, xMax] = spec.xRange;
  const [yMin, yMax] = spec.yRange;
  const sx = (x: number) => pad + ((x - xMin) / (xMax - xMin)) * (W - 2 * pad);
  const sy = (y: number) => H - pad - ((y - yMin) / (yMax - yMin)) * (H - 2 * pad);
  const rx = (r: number) => (r / (xMax - xMin)) * (W - 2 * pad);

  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-auto max-h-[270px]" role="img" aria-label={spec.title ?? 'Geometry diagram'}>
      {spec.showAxes && (
        <g>
          <line x1={pad} y1={sy(0)} x2={W - pad} y2={sy(0)} stroke="#CBD5E1" strokeWidth={1.2} />
          <line x1={sx(0)} y1={pad} x2={sx(0)} y2={H - pad} stroke="#CBD5E1" strokeWidth={1.2} />
        </g>
      )}
      {spec.shapes.map((s, idx) => {
        if (s.type === 'polygon' && s.points) {
          return <polygon key={idx} points={s.points.map(([x, y]) => `${sx(x)},${sy(y)}`).join(' ')} fill={s.fill ?? '#EFF6FF'} fillOpacity={0.5} stroke={s.color ?? INK} strokeWidth={1.9} />;
        }
        if (s.type === 'circle' && s.center && s.radius) {
          return <circle key={idx} cx={sx(s.center[0])} cy={sy(s.center[1])} r={rx(s.radius)} fill={s.fill ?? 'none'} stroke={s.color ?? ACCENT} strokeWidth={1.9} />;
        }
        if ((s.type === 'line' || s.type === 'dashed') && s.points && s.points.length >= 2) {
          return (
            <g key={idx}>
              <line x1={sx(s.points[0][0])} y1={sy(s.points[0][1])} x2={sx(s.points[1][0])} y2={sy(s.points[1][1])} stroke={s.color ?? INK} strokeWidth={s.type === 'dashed' ? 1.4 : 1.9} strokeDasharray={s.type === 'dashed' ? '5 4' : undefined} />
              {s.label && (
                <text x={(sx(s.points[0][0]) + sx(s.points[1][0])) / 2 + (s.labelOffset?.[0] ?? 8)} y={(sy(s.points[0][1]) + sy(s.points[1][1])) / 2 + (s.labelOffset?.[1] ?? -4)} fontSize="11.5" fontWeight={600} fill={s.color ?? INK} fontFamily="IBM Plex Mono, monospace">
                  {s.label}
                </text>
              )}
            </g>
          );
        }
        if (s.type === 'point' && s.center) {
          return (
            <g key={idx}>
              <circle cx={sx(s.center[0])} cy={sy(s.center[1])} r={4} fill={s.color ?? DANGER} stroke="#FFFFFF" strokeWidth={1.3} />
              {s.label && (
                <text x={sx(s.center[0]) + (s.labelOffset?.[0] ?? 8)} y={sy(s.center[1]) + (s.labelOffset?.[1] ?? -8)} fontSize="12" fontWeight={700} fill={INK} fontFamily="IBM Plex Mono, monospace">
                  {s.label}
                </text>
              )}
            </g>
          );
        }
        return null;
      })}
    </svg>
  );
}

function renderChemistry(spec: ChemistryDiagram) {
  const atomMap = new Map(spec.atoms.map((a) => [a.id, a]));
  return (
    <svg viewBox="0 0 500 250" className="w-full h-auto max-h-[250px]" role="img" aria-label={spec.title ?? 'Molecular structure diagram'}>
      {spec.ringCenter?.aromatic && (
        <circle cx={spec.ringCenter.x} cy={spec.ringCenter.y} r={spec.ringCenter.r} fill="none" stroke={ACCENT} strokeWidth={1.8} strokeDasharray="6 3" />
      )}
      {spec.bonds.map((bond, i) => {
        const a = atomMap.get(bond.from);
        const b = atomMap.get(bond.to);
        if (!a || !b) return null;
        return <line key={i} x1={a.x} y1={a.y} x2={b.x} y2={b.y} stroke={INK} strokeWidth={bond.stereo === 'wedge' ? 5 : 2} strokeDasharray={bond.stereo === 'dash' ? '4 4' : undefined} />;
      })}
      {spec.atoms.map((atom) =>
        atom.symbol ? (
          <g key={atom.id}>
            <circle cx={atom.x} cy={atom.y} r={14} fill="#FFFFFF" />
            <text x={atom.x} y={atom.y + 5} textAnchor="middle" fontSize="14" fontWeight={700} fill={atom.color ?? (atom.symbol === 'O' ? DANGER : atom.symbol === 'N' ? ACCENT : atom.symbol === 'Cl' ? OK : INK)} fontFamily="IBM Plex Mono, monospace">
              {atom.symbol}
            </text>
          </g>
        ) : null,
      )}
      {spec.annotations?.map((ann, idx) => (
        <text key={idx} x={ann.x} y={ann.y} textAnchor="middle" fontSize="12" fontWeight={600} fill={ann.color ?? MUTED} fontFamily="IBM Plex Mono, monospace">
          {ann.text}
        </text>
      ))}
    </svg>
  );
}

function renderBiology(spec: BiologyDiagram) {
  if (spec.mode === 'punnett' && spec.punnett) {
    const { parent1, parent2, cells, highlights = [] } = spec.punnett;
    const isHl = (r: number, c: number) => highlights.some(([hr, hc]) => hr === r && hc === c);
    return (
      <svg viewBox="0 0 420 250" className="w-full h-auto max-h-[250px]" role="img" aria-label={spec.title ?? 'Punnett square diagram'}>
        <text x={225} y={24} textAnchor="middle" fontSize="12" fontWeight={700} fill={MUTED}>Gametes (Parent 1)</text>
        {parent1.map((g, c) => <text key={`p1-${c}`} x={170 + c * 110} y={54} textAnchor="middle" fontSize="16" fontWeight={700} fill={ACCENT} fontFamily="IBM Plex Mono, monospace">{g}</text>)}
        {parent2.map((g, r) => <text key={`p2-${r}`} x={82} y={114 + r * 76} textAnchor="middle" fontSize="16" fontWeight={700} fill={DANGER} fontFamily="IBM Plex Mono, monospace">{g}</text>)}
        {cells.map((row, r) =>
          row.map((val, c) => (
            <g key={`c-${r}-${c}`}>
              <rect x={115 + c * 110} y={70 + r * 76} width={110} height={76} fill={isHl(r, c) ? '#EFF6FF' : '#FFFFFF'} stroke={INK} strokeWidth={1.6} />
              <text x={170 + c * 110} y={114 + r * 76} textAnchor="middle" fontSize="18" fontWeight={700} fill={isHl(r, c) ? ACCENT : INK} fontFamily="IBM Plex Mono, monospace">{val}</text>
            </g>
          )),
        )}
      </svg>
    );
  }
  return null;
}

export const DiagramRenderer: React.FC<{ spec: DiagramSpec; className?: string }> = ({ spec, className = '' }) => {
  let content: React.ReactNode = null;
  if (spec.kind === 'functionPlot') content = renderFunctionPlot(spec);
  else if (spec.kind === 'circuit') content = renderCircuit(spec);
  else if (spec.kind === 'mechanics') content = renderMechanics(spec);
  else if (spec.kind === 'optics') content = renderOptics(spec);
  else if (spec.kind === 'geometry') content = renderGeometry(spec);
  else if (spec.kind === 'chemistry') content = renderChemistry(spec);
  else if (spec.kind === 'biology') content = renderBiology(spec);

  return (
    <figure dir="ltr" className={`bg-white border border-[#DFE3EA] rounded-lg p-3 sm:p-4 text-left ${className}`}>
      {spec.title && (
        <figcaption className="text-xs font-semibold text-[#526075] mb-2 flex items-center justify-between gap-2">
          <span>{spec.title}</span>
          <span className="font-mono font-normal text-[11px] text-[#64748B]">Vector schematic</span>
        </figcaption>
      )}
      <div className="w-full overflow-x-auto flex justify-center">{content}</div>
      {spec.caption && <p className="mt-2 text-xs text-[#526075] leading-relaxed">{spec.caption}</p>}
    </figure>
  );
};
