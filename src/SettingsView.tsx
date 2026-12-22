import { useCallback, useEffect, useRef, useState } from "react";
import { BrandMark, Icon, type IconName } from "./components";
import { isDarkColor } from "./clock";
import { PreviewCard, type PreviewBackdrop } from "./PreviewCard";
import { useApp } from "./state";
import { AppearanceTab } from "./tabs/AppearanceTab";
import { GeneralTab } from "./tabs/GeneralTab";
import { TimeTab } from "./tabs/TimeTab";
import { TypographyTab } from "./tabs/TypographyTab";
import type { SavedStyle } from "./types";

type Tab = "appearance" | "typography" | "time" | "general";

const TABS: { id: Tab; icon: IconName }[] = [
  { id: "appearance", icon: "appearance" },
  { id: "typography", icon: "typography" },
  { id: "time", icon: "time" },
  { id: "general", icon: "general" },
];

function isTab(value: string | null): value is Tab {
  return value === "appearance" || value === "typography" || value === "time" || value === "general";
}

function initialTab(): Tab {
  const value = new URLSearchParams(window.location.search).get("tab");
  return isTab(value) ? value : "appearance";
}

function useSystemDark(): boolean {
  const [dark, setDark] = useState(() =>
    typeof window !== "undefined" && window.matchMedia
      ? window.matchMedia("(prefers-color-scheme: dark)").matches
      : true,
  );
  useEffect(() => {
    const query = window.matchMedia("(prefers-color-scheme: dark)");
    const onChange = (event: MediaQueryListEvent) => setDark(event.matches);
    query.addEventListener("change", onChange);
    return () => query.removeEventListener("change", onChange);
  }, []);
  return dark;
}

export function SettingsView() {
  const { prefs, boot, l10n, run } = useApp();
  const [tab, setTab] = useState<Tab>(initialTab);
  const systemDark = useSystemDark();
  const [backdrop, setBackdrop] = useState<PreviewBackdrop>(() =>
    window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light",
  );
  const [followsSystem, setFollowsSystem] = useState(true);

  useEffect(() => {
    document.title = l10n.settingsWindowTitle;
  }, [l10n.settingsWindowTitle]);

  // Deep links, `--tab` on a running instance and tray actions can ask the open
  // Settings window to switch sections.
  useEffect(() => {
    let active = true;
    let unlisten: (() => void) | undefined;
    import("@tauri-apps/api/event")
      .then(({ listen }) =>
        listen<string>("select-tab", (event) => {
          if (active && isTab(event.payload)) setTab(event.payload);
        }),
      )
      .then((off) => {
        if (active) unlisten = off;
        else off();
      })
      .catch(() => {});
    return () => {
      active = false;
      unlisten?.();
    };
  }, []);

  const followSystem = useCallback(() => {
    setFollowsSystem(true);
    setBackdrop(systemDark ? "dark" : "light");
  }, [systemDark]);

  // While following the system, mirror appearance changes live.
  useEffect(() => {
    if (followsSystem) setBackdrop(systemDark ? "dark" : "light");
  }, [systemDark, followsSystem]);

  // Picking a curated preset previews it on the backdrop it was designed for.
  const previousPreset = useRef(prefs.presetID);
  useEffect(() => {
    if (prefs.presetID === previousPreset.current) return;
    previousPreset.current = prefs.presetID;
    if (!prefs.presetID) return;
    const preset = boot.presets.find((entry) => entry.id === prefs.presetID);
    if (!preset) return;
    setFollowsSystem(false);
    setBackdrop(isDarkColor(preset.template.textColor) ? "light" : "dark");
  }, [prefs.presetID, boot.presets]);

  // Saved styles carry no backdrop of their own: switch back to the system one.
  const previousStyle = useRef(prefs.activeStyleID);
  useEffect(() => {
    if (prefs.activeStyleID === previousStyle.current) return;
    previousStyle.current = prefs.activeStyleID;
    if (prefs.activeStyleID) followSystem();
  }, [prefs.activeStyleID, followSystem]);

  const handleStyleSaved = useCallback(() => {
    followSystem();
  }, [followSystem]);

  const handleStyleSelected = useCallback(
    (style: SavedStyle) => {
      void run("apply_saved_style", { id: style.id });
      followSystem();
    },
    [followSystem, run],
  );

  const titleFor = (id: Tab) => {
    switch (id) {
      case "appearance":
        return l10n.tabAppearance;
      case "typography":
        return l10n.tabTypography;
      case "time":
        return l10n.tabTime;
      case "general":
        return l10n.tabGeneral;
    }
  };

  const subtitleFor = (id: Tab) => {
    switch (id) {
      case "appearance":
        return l10n.subtitleAppearance;
      case "typography":
        return l10n.subtitleTypography;
      case "time":
        return l10n.subtitleTime;
      case "general":
        return l10n.subtitleGeneral;
    }
  };

  return (
    <div className="settings-root">
      <aside className="sidebar">
        <div className="brand-header">
          <BrandMark size={36} />
          <div className="brand-copy">
            <div className="brand-name">LumaClock</div>
            <div className="brand-tagline">{l10n.brandTagline}</div>
          </div>
        </div>

        <nav className="sidebar-nav" aria-label="Settings sections">
          {TABS.map((entry) => {
            const selected = tab === entry.id;
            return (
              <button
                key={entry.id}
                type="button"
                className={`sidebar-tab${selected ? " selected" : ""}`}
                aria-current={selected ? "page" : undefined}
                onClick={() => setTab(entry.id)}
              >
                <Icon name={entry.icon} size={17} strokeWidth={1.5} />
                <span className="sidebar-tab-label">{titleFor(entry.id)}</span>
                {selected && <span className="sidebar-dot" aria-hidden="true" />}
              </button>
            );
          })}
        </nav>

        <div className="sidebar-spacer" />

        <div className="hint-card">
          <div className="hint-card-title">
            <Icon name="sparkles" size={12} />
            <span>{l10n.desktopControls}</span>
          </div>
          <div className="hint-row">
            <Icon name="move" size={11} />
            <span>{l10n.hintMove}</span>
          </div>
          <div className="hint-row">
            <Icon name="resize" size={11} />
            <span>{l10n.hintResize}</span>
          </div>
          <div className="hint-row">
            <Icon name="cursor" size={11} />
            <span>{l10n.hintMenu}</span>
          </div>
        </div>

        <div className="sidebar-footer">
          <div className="status-line">
            <span className="status-dot" />
            <span>{l10n.statusRunning}</span>
          </div>
          <div className="footer-meta">
            <span>{l10n.versionLabel(boot.version)}</span>
            <span>{l10n.platformLabel}</span>
          </div>
        </div>
      </aside>

      <div className="sidebar-divider" />

      <main className="detail">
        <header className="detail-header">
          <h1>{titleFor(tab)}</h1>
          <p>{subtitleFor(tab)}</p>
        </header>

        <div className="preview-wrap">
          <PreviewCard
            prefs={prefs}
            l10n={l10n}
            families={boot.fontFamilies}
            backdrop={backdrop}
            onBackdropChange={(next) => {
              setFollowsSystem(false);
              setBackdrop(next);
            }}
          />
        </div>

        <div className="detail-scroll" key={tab}>
          {tab === "appearance" && (
            <AppearanceTab onStyleSaved={handleStyleSaved} onStyleSelected={handleStyleSelected} />
          )}
          {tab === "typography" && <TypographyTab />}
          {tab === "time" && <TimeTab />}
          {tab === "general" && <GeneralTab />}
        </div>
      </main>
    </div>
  );
}
