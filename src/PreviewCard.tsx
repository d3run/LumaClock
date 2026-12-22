import { useEffect, useState, type ReactNode } from "react";
import { ClockFace } from "./ClockFace";
import { formatDisplay } from "./clock";
import type { L10n } from "./i18n";
import type { ClockPreferences, FontFamilyInfo } from "./types";

export type PreviewBackdrop = "dark" | "light";

interface PreviewCardProps {
  prefs: ClockPreferences;
  l10n: L10n;
  families: FontFamilyInfo[];
  backdrop: PreviewBackdrop;
  onBackdropChange: (backdrop: PreviewBackdrop) => void;
}

function MoonIcon() {
  return (
    <svg width="10" height="10" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
      <path d="M13.4 9.9A5.8 5.8 0 0 1 6.1 2.6a5.9 5.9 0 1 0 7.3 7.3z" />
    </svg>
  );
}

function SunIcon() {
  return (
    <svg
      width="10"
      height="10"
      viewBox="0 0 16 16"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.5"
      strokeLinecap="round"
      aria-hidden="true"
    >
      <circle cx="8" cy="8" r="2.8" fill="currentColor" stroke="none" />
      <path d="M8 1.6v1.6M8 12.8v1.6M1.6 8h1.6M12.8 8h1.6M3.5 3.5l1.1 1.1M11.4 11.4l1.1 1.1M12.5 3.5l-1.1 1.1M4.6 11.4l-1.1 1.1" />
    </svg>
  );
}

export function PreviewCard({ prefs, l10n, families, backdrop, onBackdropChange }: PreviewCardProps) {
  const [now, setNow] = useState(() => new Date());

  useEffect(() => {
    let timer = 0;
    const schedule = () => {
      timer = window.setTimeout(
        () => {
          setNow(new Date());
          schedule();
        },
        1000 - (Date.now() % 1000) + 8,
      );
    };
    schedule();
    return () => window.clearTimeout(timer);
  }, []);

  const scaled = Math.min(42, Math.max(24, 28 + (prefs.fontSize - 32) * 0.18));
  const sample: ClockPreferences = { ...prefs, fontSize: scaled };
  const display = formatDisplay(now, sample);
  const colonDimmed = sample.blinkColon && Math.floor(now.getTime() / 1000) % 2 === 1;

  const options: { value: PreviewBackdrop; label: string; icon: ReactNode }[] = [
    { value: "dark", label: l10n.dark, icon: <MoonIcon /> },
    { value: "light", label: l10n.light, icon: <SunIcon /> },
  ];

  return (
    <div className={`preview-card ${backdrop}`}>
      <div className="desktop-backdrop" aria-hidden="true" />
      <div className="preview-face">
        <ClockFace
          prefs={sample}
          display={display}
          colonDimmed={colonDimmed}
          families={families}
          animateColon={false}
        />
      </div>
      <div className="preview-badge">
        <span className="preview-dot" />
        <span>{l10n.livePreview}</span>
      </div>
      <div className="preview-switcher" role="group">
        {options.map((option) => {
          const selected = backdrop === option.value;
          return (
            <button
              key={option.value}
              type="button"
              className={`preview-switch-btn${selected ? " selected" : ""}`}
              aria-label={l10n.previewAccessibility(option.label)}
              aria-pressed={selected}
              onClick={() => onBackdropChange(option.value)}
            >
              {option.icon}
              <span>{option.label}</span>
            </button>
          );
        })}
      </div>
    </div>
  );
}
