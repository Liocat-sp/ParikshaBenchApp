import React, { useState } from 'react';
import { SAMPLE_DIAGRAMS } from '../engine/sampleData';
import { DiagramRenderer } from './DiagramRenderer';

export const DiagramsGallery: React.FC = () => {
  const keys = Object.keys(SAMPLE_DIAGRAMS);
  const [activeKey, setActiveKey] = useState(keys[0]);
  const entry = SAMPLE_DIAGRAMS[activeKey];

  return (
    <div className="max-w-[1440px] mx-auto px-4 sm:px-6 py-5">
      <div className="mb-4 flex flex-wrap items-baseline justify-between gap-2">
        <div>
          <h1 className="text-xl font-bold text-[#142033] tracking-tight">Vector Diagram DSL</h1>
          <p className="text-xs text-[#526075] mt-0.5">
            All 7 procedural DiagramSpec kinds rendered without image files (CustomPainter parity with DiagramRenderer.tsx)
          </p>
        </div>
      </div>

      <div className="flex items-center gap-1 p-1 bg-[#EEF1F5] rounded-lg overflow-x-auto mb-5 w-fit max-w-full">
        {keys.map((key) => (
          <button
            key={key}
            type="button"
            onClick={() => setActiveKey(key)}
            className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 ${
              activeKey === key
                ? 'bg-white text-[#142033] shadow-sm'
                : 'text-[#526075] hover:text-[#142033]'
            }`}
          >
            {SAMPLE_DIAGRAMS[key].label}
          </button>
        ))}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)] gap-4 items-stretch">
        <DiagramRenderer spec={entry.spec} className="h-full flex flex-col justify-between" />
        <div className="bg-white border border-[#DFE3EA] rounded-lg overflow-hidden flex flex-col">
          <div className="px-4 py-2.5 border-b border-[#DFE3EA] text-xs font-semibold text-[#526075]">
            JSON DiagramSpec · kind: <span className="font-mono text-[#142033]">{entry.spec.kind}</span>
          </div>
          <pre className="p-4 text-[12px] font-mono leading-relaxed text-[#142033] overflow-auto flex-1 max-h-[380px] bg-[#FAFBFC]">
            {JSON.stringify(entry.spec, null, 2)}
          </pre>
        </div>
      </div>
    </div>
  );
};
