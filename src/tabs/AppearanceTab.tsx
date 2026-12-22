import { useEffect, useMemo, useRef, useState } from "react";
import {
  Button,
  Card,
  CardHeader,
  ColorEditor,
  ContextMenu,
  Icon,
  Modal,
  SegmentedPill,
  Slider,
  SwatchRow,
} from "../components";
import { ClockFace } from "../ClockFace";
import {
  formatDisplay,
  hexOf,
  isDarkColor,
  presetSample,
  sampleDate,
  styleSample,
} from "../clock";
import { useApp } from "../state";
import {
  LIMITS,
  type ClockBackgroundStyle,
  type ClockPreferences,
  type PresetInfo,
  type RGBAColor,
  type SavedStyle,
} from "../types";

interface AppearanceTabProps {
  onStyleSaved: () => void;
  onStyleSelected: (style: SavedStyle) => void;
}

type StyleEditorMode = { kind: "create" } | { kind: "rename"; style: SavedStyle };

export function AppearanceTab({ onStyleSaved, onStyleSelected }: AppearanceTabProps) {
  const { prefs, boot, l10n, run } = useApp();
  const [styleEditor, setStyleEditor] = useState<StyleEditorMode | null>(null);
  const [styleName, setStyleName] = useState("");
  const [colorEditor, setColorEditor] = useState<"text" | "background" | null>(null);
  const [editorAnchor, setEditorAnchor] = useState<DOMRect | null>(null);
  const [menu, setMenu] = useState<{ x: number; y: number; style: SavedStyle } | null>(null);

  const toggleEditor = (slot: "text" | "background", element: HTMLElement) => {
    if (colorEditor === slot) {
      setColorEditor(null);
      setEditorAnchor(null);
    } else {
      setColorEditor(slot);
      setEditorAnchor(element.getBoundingClientRect());
    }
  };

  const closeEditor = () => {
    setColorEditor(null);
    setEditorAnchor(null);
  };

  const isCustomLook = prefs.presetID === null && prefs.activeStyleID === null;

  const beginSavingStyle = () => {
    const existing = new Set(prefs.savedStyles.map((style) => style.name));
    let index = 1;
    while (existing.has(l10n.defaultStyleName(index))) index += 1;
    setStyleName(l10n.defaultStyleName(index));
    setStyleEditor({ kind: "create" });
  };

  const beginRenaming = (style: SavedStyle) => {
    setStyleName(style.name);
    setStyleEditor({ kind: "rename", style });
  };

  const commitStyleEditor = async (mode: StyleEditorMode, name: string) => {
    if (mode.kind === "create") {
      const result = await run("save_style", { name });
      if (result) onStyleSaved();
    } else {
      await run("rename_style", { id: mode.style.id, name });
    }
    setStyleEditor(null);
  };

  const styleColumns = prefs.savedStyles.length % 3 === 2 ? 2 : 3;

  return (
    <div className="tab-content">
      <div className="section-block">
        <div className="section-heading">
          <span className="section-title">{l10n.stylePresets}</span>
          {isCustomLook && <span className="badge">{l10n.custom}</span>}
        </div>
        <div className="preset-grid">
          {boot.presets.map((preset) => (
            <PresetCard
              key={preset.id}
              preset={preset}
              selected={prefs.presetID === preset.id}
              base={prefs}
              onSelect={() => {
                void run("select_preset", { id: preset.id });
              }}
            />
          ))}
        </div>

        <div className="saved-styles">
          <div className="saved-styles-head">
            <span className="section-subtitle">{l10n.myStyles}</span>
            <Button
              title={l10n.saveCurrentStyle}
              icon="plus"
              kind="secondary"
              onClick={beginSavingStyle}
            />
          </div>
          {prefs.savedStyles.length === 0 ? (
            <p className="hint-text">{l10n.savedStylesHint}</p>
          ) : (
            <>
              <div
                className="saved-grid"
                style={{ gridTemplateColumns: `repeat(${styleColumns}, minmax(0, 1fr))` }}
              >
                {prefs.savedStyles.map((style) => (
                  <SavedStyleCard
                    key={style.id}
                    style={style}
                    selected={prefs.activeStyleID === style.id}
                    base={prefs}
                    onSelect={() => onStyleSelected(style)}
                    onMenu={(x, y) => setMenu({ x, y, style })}
                  />
                ))}
              </div>
              <p className="hint-text small">{l10n.savedStylesManageHint}</p>
            </>
          )}
        </div>
      </div>

      <ColorCard
        slot="text"
        title={l10n.textColor}
        current={prefs.textColor}
        builtIns={boot.textColors}
        recents={prefs.recentTextColors}
        editorOpen={colorEditor === "text"}
        editorAnchor={editorAnchor}
        onToggleEditor={(element) => toggleEditor("text", element)}
        onCloseEditor={closeEditor}
      />

      <BackgroundCard
        editorOpen={colorEditor === "background"}
        editorAnchor={editorAnchor}
        onToggleEditor={(element) => toggleEditor("background", element)}
        onCloseEditor={closeEditor}
      />

      <Card>
        <CardHeader title={l10n.lightAndShadow} />
        <Slider
          title={l10n.dropShadow}
          value={prefs.dropShadow}
          min={0}
          max={1}
          step={0.01}
          format={l10n.percentValue}
          onChange={(value) => {
            void run("set_drop_shadow", { value });
          }}
        />
        <Slider
          title={l10n.glow}
          value={prefs.glow}
          min={0}
          max={1}
          step={0.01}
          format={l10n.percentValue}
          onChange={(value) => {
            void run("set_glow", { value });
          }}
        />
        <p className="hint-text small">{l10n.lightHint}</p>
      </Card>

      {menu && (
        <ContextMenu
          x={menu.x}
          y={menu.y}
          onClose={() => setMenu(null)}
          items={[
            {
              label: l10n.updateStyle,
              icon: "refresh",
              onSelect: () => {
                void (async () => {
                  const result = await run("update_style", { id: menu.style.id });
                  if (result) onStyleSaved();
                })();
              },
            },
            {
              label: l10n.renameStyle,
              icon: "pencil",
              onSelect: () => beginRenaming(menu.style),
            },
            {
              label: l10n.deleteStyle,
              icon: "trash",
              danger: true,
              onSelect: () => {
                void run("delete_style", { id: menu.style.id });
              },
            },
          ]}
        />
      )}

      {styleEditor && (
        <StyleEditorModal
          mode={styleEditor}
          initialName={styleName}
          onCancel={() => setStyleEditor(null)}
          onCommit={(name) => commitStyleEditor(styleEditor, name)}
        />
      )}
    </div>
  );
}

// MARK: - Style editor dialog

function StyleEditorModal({
  mode,
  initialName,
  onCancel,
  onCommit,
}: {
  mode: StyleEditorMode;
  initialName: string;
  onCancel: () => void;
  onCommit: (name: string) => void | Promise<void>;
}) {
  const { l10n } = useApp();
  const [name, setName] = useState(initialName);
  const submitted = useRef(false);
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    inputRef.current?.focus();
    inputRef.current?.select();
  }, []);

  const trimmed = name.trim();
  const submit = () => {
    if (submitted.current || !trimmed) return;
    submitted.current = true;
    void onCommit(trimmed);
  };

  const isCreating = mode.kind === "create";

  return (
    <Modal onClose={onCancel} width={360}>
      <form
        onSubmit={(event) => {
          event.preventDefault();
          submit();
        }}
      >
        <div className="modal-title">{isCreating ? l10n.saveCurrentStyle : l10n.renameStyleTitle}</div>
        <div className="modal-subtitle">
          {isCreating ? l10n.styleEditorHint : l10n.styleNamePlaceholder}
        </div>
        <input
          ref={inputRef}
          className="text-input modal-input"
          value={name}
          placeholder={l10n.styleNamePlaceholder}
          maxLength={48}
          onChange={(event) => setName(event.target.value)}
        />
        <div className="modal-actions">
          <button type="button" className="btn btn-quiet" onClick={onCancel}>
            {l10n.cancel}
          </button>
          <button type="submit" className="btn btn-primary" disabled={!trimmed}>
            {l10n.save}
          </button>
        </div>
      </form>
    </Modal>
  );
}

// MARK: - Preset & saved style cards

function CheckBadge() {
  return (
    <span className="selected-check" aria-hidden="true">
      <Icon name="check" size={9} strokeWidth={2.6} />
    </span>
  );
}

function PresetCard({
  preset,
  selected,
  base,
  onSelect,
}: {
  preset: PresetInfo;
  selected: boolean;
  base: ClockPreferences;
  onSelect: () => void;
}) {
  const { boot, l10n } = useApp();
  const sample = useMemo(
    () => presetSample(preset.template, base, base.language),
    [preset.template, base],
  );
  const display = formatDisplay(sampleDate(), sample);
  const backdrop = isDarkColor(preset.template.textColor) ? "light" : "dark";
  const name = l10n.presetName(preset.id);
  const blurb = l10n.presetBlurb(preset.id);

  return (
    <button
      type="button"
      className={`style-card${selected ? " selected" : ""}`}
      aria-label={`${name}, ${blurb}`}
      aria-pressed={selected}
      onClick={onSelect}
    >
      <div className={`style-thumb ${backdrop}`}>
        <div className="desktop-backdrop" aria-hidden="true" />
        <ClockFace
          prefs={sample}
          display={display}
          colonDimmed={false}
          families={boot.fontFamilies}
          animateColon={false}
        />
      </div>
      <div className="style-meta">
        <span className="style-name">{name}</span>
        <span className="style-blurb">{blurb}</span>
        {selected && <CheckBadge />}
      </div>
    </button>
  );
}

function SavedStyleCard({
  style,
  selected,
  base,
  onSelect,
  onMenu,
}: {
  style: SavedStyle;
  selected: boolean;
  base: ClockPreferences;
  onSelect: () => void;
  onMenu: (x: number, y: number) => void;
}) {
  const { boot, l10n } = useApp();
  const sample = useMemo(() => styleSample(style, base, base.language), [style, base]);
  const display = formatDisplay(sampleDate(), sample);
  const backdrop = isDarkColor(style.textColor) ? "light" : "dark";
  const blurb = style.customFontFamily ?? l10n.fontFamilyName(style.fontFamily);

  return (
    <div
      role="button"
      tabIndex={0}
      className={`style-card saved${selected ? " selected" : ""}`}
      aria-label={`${style.name}, ${blurb}`}
      aria-pressed={selected}
      onClick={onSelect}
      onKeyDown={(event) => {
        if (event.key === "Enter" || event.key === " ") {
          event.preventDefault();
          onSelect();
        }
      }}
      onContextMenu={(event) => {
        event.preventDefault();
        onMenu(event.clientX, event.clientY);
      }}
    >
      <div className={`style-thumb ${backdrop}`}>
        <div className="desktop-backdrop" aria-hidden="true" />
        <ClockFace
          prefs={sample}
          display={display}
          colonDimmed={false}
          families={boot.fontFamilies}
          animateColon={false}
        />
      </div>
      <div className="style-meta">
        <span className="style-name">{style.name}</span>
        <span className="style-blurb">{blurb}</span>
        {selected && <CheckBadge />}
        <button
          type="button"
          className="style-more"
          aria-label={l10n.savedStylesManageHint}
          title={l10n.savedStylesManageHint}
          onClick={(event) => {
            event.stopPropagation();
            const rect = event.currentTarget.getBoundingClientRect();
            onMenu(rect.left, rect.bottom + 4);
          }}
        >
          <Icon name="more" size={14} />
        </button>
      </div>
    </div>
  );
}

// MARK: - Color card

interface ColorCardProps {
  slot: "text" | "background";
  title: string;
  current: RGBAColor;
  builtIns: RGBAColor[];
  recents: RGBAColor[];
  editorOpen: boolean;
  editorAnchor: DOMRect | null;
  onToggleEditor: (element: HTMLElement) => void;
  onCloseEditor: () => void;
}

function useSwatches(builtIns: RGBAColor[], recents: RGBAColor[]) {
  return useMemo(() => {
    const builtInKeys = new Set(builtIns.map((color) => hexOf(color)));
    const extra = recents.filter((color) => !builtInKeys.has(hexOf(color)));
    return {
      colors: [...builtIns, ...extra],
      recentHexes: new Set(recents.map((color) => hexOf(color))),
    };
  }, [builtIns, recents]);
}

function ColorCard({
  slot,
  title,
  current,
  builtIns,
  recents,
  editorOpen,
  editorAnchor,
  onToggleEditor,
  onCloseEditor,
}: ColorCardProps) {
  const { l10n, run } = useApp();
  const { colors, recentHexes } = useSwatches(builtIns, recents);
  const currentHex = hexOf(current);

  return (
    <Card>
      <CardHeader title={title} />
      <div className="color-row">
        <SwatchRow
          colors={colors}
          currentHex={currentHex}
          recentHexes={recentHexes}
          removeTitle={l10n.removeColor}
          onPick={(color) => {
            void run("set_color", { slot, hex: hexOf(color), remember: false });
          }}
          onRemove={(color) => {
            void run("remove_recent_color", { slot, hex: hexOf(color) });
          }}
        />
        <div className="color-well-wrap">
          <button
            type="button"
            className="color-well"
            aria-label={l10n.editRGB}
            title={l10n.editRGB}
            aria-expanded={editorOpen}
            onClick={(event) => onToggleEditor(event.currentTarget)}
          >
            <span className="color-well-preview" style={{ background: currentHex }} />
            <span className="color-well-copy">
              <span className="color-well-label">{l10n.customColor}</span>
              <span className="color-well-hex mono">
                {currentHex}
                <Icon name="sliders" size={11} />
              </span>
            </span>
          </button>
          {editorOpen && (
            <ColorEditor
              color={current}
              label={title}
              l10n={l10n}
              anchor={editorAnchor}
              onPreview={(color) => {
                void run("set_color", { slot, hex: hexOf(color), remember: false });
              }}
              onCommit={(color) => {
                void run("set_color", { slot, hex: hexOf(color), remember: true });
              }}
              onClose={onCloseEditor}
            />
          )}
        </div>
      </div>
    </Card>
  );
}

// MARK: - Background card

function BackgroundCard({
  editorOpen,
  editorAnchor,
  onToggleEditor,
  onCloseEditor,
}: {
  editorOpen: boolean;
  editorAnchor: DOMRect | null;
  onToggleEditor: (element: HTMLElement) => void;
  onCloseEditor: () => void;
}) {
  const { prefs, boot, l10n, run } = useApp();
  const { colors, recentHexes } = useSwatches(boot.backgroundColors, prefs.recentBackgroundColors);
  const currentHex = hexOf(prefs.backgroundColor);

  const options: { value: ClockBackgroundStyle; label: string }[] = [
    { value: "transparent", label: l10n.transparent },
    { value: "glass", label: l10n.glass },
    { value: "solid", label: l10n.solid },
  ];

  return (
    <Card>
      <CardHeader title={l10n.background} />
      <SegmentedPill
        options={options}
        value={prefs.backgroundStyle}
        ariaLabel={l10n.background}
        onChange={(style) => {
          void run("set_background_style", { style });
        }}
      />
      {prefs.backgroundStyle === "transparent" ? (
        <p className="hint-text small">{l10n.transparentHint}</p>
      ) : (
        <>
          <div className="color-row">
            <span className="fill-label">{l10n.fill}</span>
            <SwatchRow
              colors={colors}
              currentHex={currentHex}
              recentHexes={recentHexes}
              removeTitle={l10n.removeColor}
              onPick={(color) => {
                void run("set_color", { slot: "background", hex: hexOf(color), remember: false });
              }}
              onRemove={(color) => {
                void run("remove_recent_color", { slot: "background", hex: hexOf(color) });
              }}
            />
            <div className="color-well-wrap">
              <button
                type="button"
                className="color-well compact"
                aria-label={l10n.editRGB}
                title={l10n.editRGB}
                aria-expanded={editorOpen}
                onClick={(event) => onToggleEditor(event.currentTarget)}
              >
                <span className="color-well-preview" style={{ background: currentHex }} />
                <span className="color-well-copy">
                  <span className="color-well-label">{l10n.fill}</span>
                  <span className="color-well-hex mono">
                    {currentHex}
                    <Icon name="sliders" size={11} />
                  </span>
                </span>
              </button>
              {editorOpen && (
                <ColorEditor
                  color={prefs.backgroundColor}
                  label={l10n.fill}
                  l10n={l10n}
                  anchor={editorAnchor}
                  onPreview={(color) => {
                    void run("set_color", { slot: "background", hex: hexOf(color), remember: false });
                  }}
                  onCommit={(color) => {
                    void run("set_color", { slot: "background", hex: hexOf(color), remember: true });
                  }}
                  onClose={onCloseEditor}
                />
              )}
            </div>
          </div>
          <Slider
            title={prefs.backgroundStyle === "glass" ? l10n.tintStrength : l10n.opacity}
            value={prefs.backgroundOpacity}
            min={0}
            max={1}
            step={0.01}
            format={l10n.percentValue}
            onChange={(value) => {
              void run("set_background_opacity", { value });
            }}
          />
          <Slider
            title={l10n.cornerRadius}
            value={prefs.cornerRadius}
            min={0}
            max={LIMITS.cornerRadiusMax}
            step={1}
            format={l10n.pointValue}
            onChange={(value) => {
              void run("set_corner_radius", { value });
            }}
          />
        </>
      )}
    </Card>
  );
}
