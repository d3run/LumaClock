import { useCallback, useEffect, useState } from "react";
import {
  BrandMark,
  Button,
  Card,
  CardHeader,
  Hairline,
  Modal,
  PositionGrid,
  SegmentedPill,
  Slider,
  ToggleRow,
} from "../components";
import { useApp } from "../state";
import {
  LIMITS,
  type AppLanguage,
  type ClockPlacement,
  type ClockScreenAnchor,
} from "../types";

export function GeneralTab() {
  const { prefs, boot, l10n, run, invoke } = useApp();
  const [autostart, setAutostart] = useState(boot.autostart);
  const [autostartError, setAutostartError] = useState<string | null>(null);
  const [placement, setPlacement] = useState<ClockPlacement | null>(null);
  const [confirmReset, setConfirmReset] = useState(false);

  const refreshPlacement = useCallback(() => {
    invoke<ClockPlacement>("get_clock_placement")
      .then((next) => setPlacement(next))
      .catch(() => {});
  }, [invoke]);

  useEffect(() => {
    refreshPlacement();
  }, [refreshPlacement]);

  const moveClock = async (anchor: ClockScreenAnchor) => {
    try {
      await invoke<boolean>("move_clock", { anchor });
    } catch {
      // ignore; placement refresh below still reflects reality
    }
    refreshPlacement();
  };

  const toggleAutostart = async (enabled: boolean) => {
    setAutostartError(null);
    try {
      const result = await invoke<boolean>("set_autostart", { enabled });
      setAutostart(result);
    } catch (error) {
      setAutostart(enabled);
      setAutostartError(l10n.launchError(String(error)));
    }
  };

  const languageOptions: { value: AppLanguage; label: string }[] = [
    { value: "en", label: "English" },
    { value: "zh-Hans", label: "简体中文" },
  ];

  return (
    <div className="tab-content">
      <Card>
        <CardHeader title={l10n.languageSection} />
        <SegmentedPill
          options={languageOptions}
          value={prefs.language}
          ariaLabel={l10n.languageSection}
          onChange={(language) => {
            void run("set_language", { language });
          }}
        />
        <p className="hint-text small">{l10n.languageSubtitle}</p>
      </Card>

      <Card>
        <CardHeader title={l10n.windowSection} />
        <Slider
          title={l10n.opacity}
          value={prefs.clockOpacity}
          min={LIMITS.clockOpacityMin}
          max={1}
          step={0.01}
          format={l10n.percentValue}
          onChange={(value) => {
            void run("set_clock_opacity", { value });
          }}
        />
        <Hairline />
        <ToggleRow
          title={l10n.lockPosition}
          subtitle={l10n.lockPositionSubtitle}
          checked={prefs.lockPosition}
          onChange={(locked) => {
            void run("set_lock_position", { locked });
          }}
        />
        <Hairline />
        <div className="position-row-wrap">
          <div className="position-copy">
            <div className="toggle-title">{l10n.position}</div>
            <div className="toggle-subtitle">{l10n.positionSubtitle}</div>
            {placement?.displayName && (
              <div className="position-display">
                {l10n.positionCurrentDisplay(placement.displayName)}
              </div>
            )}
          </div>
          <PositionGrid
            selected={placement?.anchor ?? null}
            l10n={l10n}
            onSelect={(anchor) => {
              void moveClock(anchor);
            }}
          />
        </div>
      </Card>

      <Card>
        <CardHeader title={l10n.launchSection} />
        <ToggleRow
          title={l10n.launchAtLogin}
          subtitle={l10n.launchAtLoginSubtitle}
          checked={autostart}
          onChange={(enabled) => {
            void toggleAutostart(enabled);
          }}
        />
        {autostartError && <div className="notice-box">{autostartError}</div>}
        <p className="hint-text small">{l10n.launchTip}</p>
      </Card>

      <Card>
        <div className="about-head">
          <BrandMark size={48} />
          <div className="about-copy">
            <div className="about-title-row">
              <span className="about-title">LumaClock</span>
              <span className="version-badge">v{boot.version}</span>
            </div>
            <p className="hint-text small">{l10n.aboutDescription}</p>
          </div>
        </div>
        <Hairline />
        <div className="about-actions">
          <Button
            title={l10n.resetToDefaults}
            icon="reset"
            kind="destructive"
            onClick={() => setConfirmReset(true)}
          />
          <Button
            title={l10n.quitApp}
            icon="power"
            kind="secondary"
            onClick={() => {
              void invoke("quit_app");
            }}
          />
        </div>
      </Card>

      {confirmReset && (
        <Modal onClose={() => setConfirmReset(false)} width={380}>
          <div className="modal-title">{l10n.resetAlertTitle}</div>
          <div className="modal-subtitle">{l10n.resetAlertMessage}</div>
          <div className="modal-actions">
            <button type="button" className="btn btn-quiet" onClick={() => setConfirmReset(false)}>
              {l10n.cancel}
            </button>
            <button
              type="button"
              className="btn btn-destructive"
              onClick={() => {
                setConfirmReset(false);
                void run("reset_defaults");
              }}
            >
              {l10n.reset}
            </button>
          </div>
        </Modal>
      )}
    </div>
  );
}
