import { useMemo, useState } from 'react';
import { Download } from 'lucide-react';
import { strToU8, zipSync } from 'fflate';
import { PackageExplorer, type PackageFileEntry } from './components/PackageExplorer';
import { ExamSimulator } from './components/ExamSimulator';
import { DiagramsGallery } from './components/DiagramsGallery';

type TabKey = 'files' | 'simulator' | 'diagrams';

// Load real generated files directly from /pariksha_test_engine/ as single source of truth.
const rawPackageModules = import.meta.glob<string>(
  '/pariksha_test_engine/**/*.{dart,yaml,md}',
  {
    query: '?raw',
    import: 'default',
    eager: true,
  },
);

export default function App() {
  const [tab, setTab] = useState<TabKey>('files');

  const packageFiles = useMemo<PackageFileEntry[]>(() => {
    return Object.entries(rawPackageModules)
      .map(([fullPath, content]) => {
        const cleaned = fullPath.replace(/^\//, '');
        const rel = cleaned.replace(/^pariksha_test_engine\//, '');
        return { path: cleaned, relativePath: rel, content };
      })
      .sort((a, b) => a.relativePath.localeCompare(b.relativePath));
  }, []);

  const handleDownloadZip = () => {
    const entries: Record<string, Uint8Array> = {};
    for (const f of packageFiles) {
      entries[f.path] = strToU8(f.content);
    }
    const zipped = zipSync(entries, { level: 6 });
    const blob = new Blob([zipped], { type: 'application/zip' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'pariksha_test_engine_v1.0.0.zip';
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div className="min-h-screen flex flex-col bg-[#F6F7F9] text-[#142033]">
      {/* Strict 3-zone top bar */}
      <header className="bg-white border-b border-[#DFE3EA] sticky top-0 z-30">
        <div className="max-w-[1440px] mx-auto px-4 sm:px-6 h-14 flex items-center justify-between gap-8">
          <a
            href="#top"
            onClick={(e) => {
              e.preventDefault();
              setTab('files');
            }}
            className="text-base font-bold tracking-tight text-[#142033] whitespace-nowrap shrink-0"
          >
            Pariksha Test Engine
          </a>

          <nav aria-label="Primary navigation" className="flex items-center gap-6 text-sm font-medium">
            {(
              [
                ['files', 'Package Files'],
                ['simulator', 'Live Simulator'],
                ['diagrams', 'Diagrams'],
              ] as const
            ).map(([key, label]) => (
              <button
                key={key}
                type="button"
                onClick={() => setTab(key)}
                className={`py-1 whitespace-nowrap shrink-0 transition-colors border-b-2 ${
                  tab === key
                    ? 'text-[#1D4ED8] border-[#1D4ED8]'
                    : 'text-[#526075] border-transparent hover:text-[#142033]'
                }`}
              >
                {label}
              </button>
            ))}
          </nav>

          <button
            type="button"
            onClick={handleDownloadZip}
            className="inline-flex items-center gap-1.5 px-3.5 py-2 text-xs font-semibold rounded-lg bg-[#142033] text-white hover:bg-[#1E2E4A] transition-colors whitespace-nowrap shrink-0"
          >
            <Download className="w-3.5 h-3.5" />
            Download ZIP
          </button>
        </div>
      </header>

      <main className="flex-1">
        {tab === 'files' && <PackageExplorer files={packageFiles} />}
        {tab === 'simulator' && <ExamSimulator />}
        {tab === 'diagrams' && <DiagramsGallery />}
      </main>
    </div>
  );
}
