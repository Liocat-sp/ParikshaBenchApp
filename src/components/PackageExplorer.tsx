import React, { useMemo, useState } from 'react';
import { Check, Copy, Download, FileCode2, FolderOpen } from 'lucide-react';

export interface PackageFileEntry {
  path: string; // e.g. "pariksha_test_engine/lib/core/scoring.dart"
  relativePath: string; // e.g. "lib/core/scoring.dart"
  content: string;
}

interface PackageExplorerProps {
  files: PackageFileEntry[];
}

function groupByFolder(files: PackageFileEntry[]) {
  const groups = new Map<string, PackageFileEntry[]>();
  for (const f of files) {
    const slash = f.relativePath.lastIndexOf('/');
    const dir = slash === -1 ? '(root)' : f.relativePath.slice(0, slash);
    const list = groups.get(dir) ?? [];
    list.push(f);
    groups.set(dir, list);
  }
  return [...groups.entries()].sort(([a], [b]) => a.localeCompare(b));
}

export const PackageExplorer: React.FC<PackageExplorerProps> = ({ files }) => {
  const [selectedPath, setSelectedPath] = useState<string>(() => {
    const preferred = files.find((f) => f.relativePath === 'lib/pariksha_test_engine.dart');
    return preferred?.relativePath ?? files[0]?.relativePath ?? '';
  });
  const [filter, setFilter] = useState('');
  const [copied, setCopied] = useState(false);

  const filtered = useMemo(() => {
    const q = filter.trim().toLowerCase();
    if (!q) return files;
    return files.filter((f) => f.relativePath.toLowerCase().includes(q));
  }, [files, filter]);

  const groups = useMemo(() => groupByFolder(filtered), [filtered]);
  const activeFile = files.find((f) => f.relativePath === selectedPath) ?? files[0];
  const lines = useMemo(() => (activeFile ? activeFile.content.split('\n') : []), [activeFile]);

  const totalBytes = useMemo(
    () => files.reduce((acc, f) => acc + f.content.length, 0),
    [files],
  );

  const handleCopy = async () => {
    if (!activeFile) return;
    await navigator.clipboard.writeText(activeFile.content);
    setCopied(true);
    setTimeout(() => setCopied(false), 1600);
  };

  const handleDownloadFile = () => {
    if (!activeFile) return;
    const blob = new Blob([activeFile.content], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = activeFile.relativePath.split('/').pop() ?? 'file.dart';
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div className="max-w-[1440px] mx-auto px-4 sm:px-6 py-5">
      <div className="mb-4 flex flex-wrap items-baseline justify-between gap-2">
        <div>
          <h1 className="text-xl font-bold text-[#142033] tracking-tight">pariksha_test_engine</h1>
          <p className="text-xs text-[#526075] mt-0.5 tabular-nums">
            {files.length} files · {(totalBytes / 1024).toFixed(1)} KB · Dart &ge; 3.3 / Flutter &ge; 3.19 · Android &amp; iOS
          </p>
        </div>
        <div className="text-xs text-[#526075] font-mono">
          Protocol 1.0.0 · Spec parity verified via TS twin tests
        </div>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-[270px_minmax(0,1fr)] border border-[#DFE3EA] rounded-lg bg-white overflow-hidden">
        {/* Sidebar Tree */}
        <aside className="border-b lg:border-b-0 lg:border-r border-[#DFE3EA] bg-[#FAFBFC] flex flex-col max-h-[340px] lg:max-h-[calc(100vh-200px)]">
          <div className="p-3 border-b border-[#DFE3EA]">
            <input
              type="search"
              value={filter}
              onChange={(e) => setFilter(e.target.value)}
              placeholder="Filter files..."
              aria-label="Filter package files"
              className="w-full px-2.5 py-1.5 text-xs rounded-md bg-white border border-[#DFE3EA] text-[#142033] placeholder:text-[#64748B] focus:outline-none focus:border-[#1D4ED8]"
            />
          </div>
          <nav aria-label="Package file tree" className="overflow-y-auto p-2 space-y-3 flex-1">
            {groups.length === 0 ? (
              <p className="text-xs text-[#526075] px-2 py-4">No files match "{filter}".</p>
            ) : (
              groups.map(([dir, entries]) => (
                <div key={dir}>
                  <div className="flex items-center gap-1.5 px-2 py-1 text-[11px] font-semibold text-[#526075]">
                    <FolderOpen className="w-3.5 h-3.5 text-[#64748B]" />
                    <span className="truncate">{dir}</span>
                  </div>
                  <div className="mt-0.5 space-y-0.5">
                    {entries.map((entry) => {
                      const fileName = entry.relativePath.split('/').pop() ?? entry.relativePath;
                      const isActive = entry.relativePath === activeFile?.relativePath;
                      return (
                        <button
                          key={entry.relativePath}
                          type="button"
                          onClick={() => setSelectedPath(entry.relativePath)}
                          className={`w-full flex items-center gap-2 pl-5 pr-2 py-1.5 rounded-md text-left text-xs transition-colors whitespace-nowrap ${
                            isActive
                              ? 'bg-[#EFF6FF] text-[#1D4ED8] font-semibold'
                              : 'text-[#142033] hover:bg-[#EEF1F5]'
                          }`}
                        >
                          <FileCode2 className="w-3.5 h-3.5 shrink-0 opacity-75" />
                          <span className="truncate font-mono">{fileName}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>
              ))
            )}
          </nav>
        </aside>

        {/* Source Viewer */}
        <section className="flex flex-col min-w-0 max-h-[calc(100vh-200px)]">
          <div className="flex items-center justify-between gap-3 px-4 py-2.5 border-b border-[#DFE3EA] bg-white">
            <div className="min-w-0 flex items-center gap-2 text-xs">
              <span className="font-mono font-semibold text-[#142033] truncate">
                {activeFile ? activeFile.relativePath : 'No file selected'}
              </span>
              <span className="text-[#94A3B8]">·</span>
              <span className="text-[#526075] tabular-nums shrink-0">{lines.length} lines</span>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              <button
                type="button"
                onClick={handleCopy}
                className="inline-flex items-center gap-1.5 px-2.5 py-1.5 text-xs font-medium rounded-md border border-[#DFE3EA] bg-white text-[#142033] hover:bg-[#EEF1F5] transition-colors whitespace-nowrap"
              >
                {copied ? <Check className="w-3.5 h-3.5 text-[#047857]" /> : <Copy className="w-3.5 h-3.5" />}
                {copied ? 'Copied' : 'Copy'}
              </button>
              <button
                type="button"
                onClick={handleDownloadFile}
                className="inline-flex items-center gap-1.5 px-2.5 py-1.5 text-xs font-medium rounded-md border border-[#DFE3EA] bg-white text-[#142033] hover:bg-[#EEF1F5] transition-colors whitespace-nowrap"
              >
                <Download className="w-3.5 h-3.5" />
                File
              </button>
            </div>
          </div>
          <div className="overflow-auto flex-1 bg-[#FAFBFC]">
            <pre className="p-4 text-[12.5px] leading-[1.6] font-mono text-[#142033] min-w-max">
              {lines.map((line, i) => (
                <div key={i} className="flex">
                  <span className="w-10 pr-4 text-right text-[#94A3B8] select-none tabular-nums shrink-0">
                    {i + 1}
                  </span>
                  <span className="whitespace-pre">{line || ' '}</span>
                </div>
              ))}
            </pre>
          </div>
        </section>
      </div>
    </div>
  );
};
