import { useEffect, useMemo, useRef, useState } from "react";
import { Card, CardHeader, ContextMenu, Icon, Modal, SegmentedPill, Slider } from "../components";
import { resolveWeight } from "../clock";
import { useApp } from "../state";
import {
  FONT_WEIGHTS,
  FONT_WEIGHT_CSS,
  LIMITS,
  type ClockFontWeight,
  type FontFamilyInfo,
} from "../types";

const ROW_HEIGHT = 34;
const LIST_HEIGHT = 316;

function familyStack(family: string): string {
  const escaped = family.replace(/\\/g, "\\\\").replace(/"/g, '\\"');
  return `"${escaped}", sans-serif`;
}

export function TypographyTab() {
  const { prefs, boot, l10n, run, invoke } = useApp();
  const [pickerOpen, setPickerOpen] = useState(false);
  const [customWeights, setCustomWeights] = useState<ClockFontWeight[] | null>(null);
  const [fontMenu, setFontMenu] = useState<{ x: number; y: number; family: string } | null>(null);

  const custom = prefs.customFontFamily;

  useEffect(() => {
    let active = true;
    if (!custom) {
      setCustomWeights(null);
      return;
    }
    invoke<ClockFontWeight[]>("get_font_weights", { family: custom })
      .then((weights) => {
        if (active) setCustomWeights(weights.length > 0 ? weights : FONT_WEIGHTS);
      })
      .catch(() => {
        if (active) setCustomWeights(FONT_WEIGHTS);
      });
    return () => {
      active = false;
    };
  }, [custom, invoke]);

  const availableWeights: ClockFontWeight[] = useMemo(() => {
    if (custom) return customWeights ?? FONT_WEIGHTS;
    return boot.fontFamilies.find((entry) => entry.id === prefs.fontFamily)?.weights ?? FONT_WEIGHTS;
  }, [boot.fontFamilies, custom, customWeights, prefs.fontFamily]);

  const effectiveName = custom ?? l10n.fontFamilyName(prefs.fontFamily);
  const resolvedWeight = resolveWeight(prefs.fontWeight, availableWeights);
  const sampleFont = custom
    ? `${FONT_WEIGHT_CSS[prefs.fontWeight]} 19px ${familyStack(custom)}`
    : `${FONT_WEIGHT_CSS[resolvedWeight]} 19px ${
        boot.fontFamilies.find((entry) => entry.id === prefs.fontFamily)?.cssStack ?? "sans-serif"
      }`;

  const recents = prefs.recentSystemFonts;

  const singleWeightNote = () => {
    if (custom) return l10n.singleWeightNote(custom);
    if (prefs.fontFamily === "dinAlternate") {
      return l10n.dinSingleWeightNote(l10n.fontFamilyName(prefs.fontFamily));
    }
    return l10n.singleWeightNote(l10n.fontFamilyName(prefs.fontFamily));
  };

  return (
    <div className="tab-content">
      <Card>
        <CardHeader title={l10n.typeface} />
        <div className="font-family-grid">
          {boot.fontFamilies.map((family) => (
            <FontFamilyCard
              key={family.id}
              family={family}
              selected={!custom && prefs.fontFamily === family.id}
              weight={prefs.fontWeight}
              onSelect={() => {
                void run("set_font_family", { family: family.id });
              }}
            />
          ))}
        </div>

        <button
          type="button"
          className={`system-font-row${custom ? " active" : ""}`}
          aria-label={`${custom ?? l10n.systemFontTitle}, ${
            custom ? l10n.systemFontSelected : l10n.systemFontSubtitle
          }`}
          onClick={() => setPickerOpen(true)}
        >
          <span className="system-font-icon">
            <Icon name="type" size={17} strokeWidth={1.7} />
          </span>
          <span className="system-font-copy">
            <span className="system-font-title-row">
              <span className="system-font-title">{custom ?? l10n.systemFontTitle}</span>
              {custom && <span className="badge">{l10n.systemFontBadge}</span>}
            </span>
            <span className="system-font-subtitle">
              {custom ? l10n.systemFontSelected : l10n.systemFontSubtitle}
            </span>
          </span>
          <span className="system-font-sample" style={{ fontFamily: sampleFont }}>
            19:22
          </span>
          <span className="system-font-action">
            <span>{custom ? l10n.changeFont : l10n.chooseFont}</span>
            <Icon name="chevronDown" size={9} strokeWidth={2} />
          </span>
          {custom && (
            <span className="selected-check" aria-hidden="true">
              <Icon name="check" size={9} strokeWidth={2.6} />
            </span>
          )}
        </button>

        {recents.length > 0 && (
          <div className="recent-fonts">
            <div className="recent-fonts-head">
              <span className="section-subtitle small">{l10n.recentFonts}</span>
              <span className="hint-text tiny">{l10n.recentFontsHint}</span>
            </div>
            <div className="recent-fonts-row">
              {recents.map((family) => {
                const selected = custom === family;
                return (
                  <button
                    key={family}
                    type="button"
                    className={`recent-font-chip${selected ? " selected" : ""}`}
                    title={family}
                    aria-pressed={selected}
                    onClick={() => {
                      void run("select_system_font", { family });
                    }}
                    onContextMenu={(event) => {
                      event.preventDefault();
                      setFontMenu({ x: event.clientX, y: event.clientY, family });
                    }}
                  >
                    <span style={{ fontFamily: familyStack(family) }}>{family}</span>
                    {selected && <Icon name="check" size={9} strokeWidth={2.4} />}
                  </button>
                );
              })}
            </div>
          </div>
        )}
      </Card>

      <Card>
        <CardHeader title={l10n.weight} />
        {availableWeights.length === 1 ? (
          <div className="single-weight">
            <span className="badge bold-badge">{l10n.boldBadge}</span>
            <span className="hint-text small">{singleWeightNote()}</span>
          </div>
        ) : (
          <>
            <SegmentedPill
              options={availableWeights.map((weight) => ({
                value: weight,
                label: l10n.fontWeightName(weight),
              }))}
              value={resolvedWeight}
              ariaLabel={l10n.weight}
              onChange={(weight) => {
                void run("set_font_weight", { weight });
              }}
            />
            {availableWeights.length < FONT_WEIGHTS.length && (
              <p className="hint-text small">{l10n.partialWeightsNote(effectiveName)}</p>
            )}
          </>
        )}
      </Card>

      <Card>
        <CardHeader title={l10n.sizeAndTracking} />
        <Slider
          title={l10n.fontSize}
          value={prefs.fontSize}
          min={LIMITS.fontSizeMin}
          max={LIMITS.fontSizeMax}
          step={1}
          format={l10n.pointValue}
          onChange={(value) => {
            void run("set_font_size", { size: value });
          }}
        />
        <Slider
          title={l10n.tracking}
          value={prefs.letterSpacing}
          min={LIMITS.letterSpacingMin}
          max={LIMITS.letterSpacingMax}
          step={0.1}
          format={l10n.trackingValue}
          onChange={(value) => {
            void run("set_letter_spacing", { value });
          }}
        />
        <p className="hint-text small tip-line">
          <Icon name="resize" size={12} />
          <span>{l10n.typographyTip}</span>
        </p>
      </Card>

      {pickerOpen && (
        <FontPicker
          selected={custom}
          families={boot.fonts}
          onClose={() => setPickerOpen(false)}
          onSelect={(family) => {
            setPickerOpen(false);
            void run("select_system_font", { family });
          }}
        />
      )}

      {fontMenu && (
        <ContextMenu
          x={fontMenu.x}
          y={fontMenu.y}
          onClose={() => setFontMenu(null)}
          items={[
            {
              label: l10n.removeRecentFont,
              icon: "trash",
              danger: true,
              onSelect: () => {
                void run("remove_recent_font", { family: fontMenu.family });
              },
            },
          ]}
        />
      )}
    </div>
  );
}

function FontFamilyCard({
  family,
  selected,
  weight,
  onSelect,
}: {
  family: FontFamilyInfo;
  selected: boolean;
  weight: ClockFontWeight;
  onSelect: () => void;
}) {
  const { l10n } = useApp();
  const name = l10n.fontFamilyName(family.id);
  const tagline = l10n.fontFamilyTagline(family.id);
  const resolved = resolveWeight(weight, family.weights);
  return (
    <button
      type="button"
      className={`font-family-card${selected ? " selected" : ""}`}
      aria-label={`${name}, ${tagline}`}
      aria-pressed={selected}
      onClick={onSelect}
    >
      <span className="font-family-copy">
        <span className="font-family-name">{name}</span>
        <span className="font-family-tagline">{tagline}</span>
      </span>
      <span
        className="font-family-sample"
        style={{ fontFamily: family.cssStack, fontWeight: FONT_WEIGHT_CSS[resolved] }}
      >
        19:22
      </span>
      {selected && (
        <span className="selected-check" aria-hidden="true">
          <Icon name="check" size={9} strokeWidth={2.6} />
        </span>
      )}
    </button>
  );
}

function FontPicker({
  selected,
  families,
  onSelect,
  onClose,
}: {
  selected: string | null;
  families: string[];
  onSelect: (family: string) => void;
  onClose: () => void;
}) {
  const { l10n } = useApp();
  const [query, setQuery] = useState("");
  const [scrollTop, setScrollTop] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    inputRef.current?.focus();
  }, []);

  const matches = useMemo(() => {
    const needle = query.trim().toLowerCase();
    if (!needle) return families;
    return families.filter((family) => family.toLowerCase().includes(needle));
  }, [families, query]);

  const start = Math.max(0, Math.floor(scrollTop / ROW_HEIGHT) - 3);
  const end = Math.min(matches.length, start + Math.ceil(LIST_HEIGHT / ROW_HEIGHT) + 6);
  const visible = matches.slice(start, end);

  return (
    <Modal onClose={onClose} width={380}>
      <div className="font-picker">
        <div className="font-picker-title">{l10n.fontPickerTitle}</div>
        <div className="search-field">
          <Icon name="search" size={13} />
          <input
            ref={inputRef}
            className="search-input"
            value={query}
            placeholder={l10n.searchFonts}
            aria-label={l10n.searchFonts}
            spellCheck={false}
            onChange={(event) => {
              setQuery(event.target.value);
              setScrollTop(0);
            }}
          />
        </div>
        {matches.length === 0 ? (
          <div className="font-empty">
            <Icon name="type" size={22} />
            <span>{l10n.noMatchingFonts(query)}</span>
          </div>
        ) : (
          <div
            className="font-list"
            style={{ height: LIST_HEIGHT }}
            onScroll={(event) => setScrollTop(event.currentTarget.scrollTop)}
          >
            <div style={{ height: matches.length * ROW_HEIGHT, position: "relative" }}>
              {visible.map((family, index) => {
                const isSelected = family === selected;
                return (
                  <button
                    key={family}
                    type="button"
                    className={`font-row${isSelected ? " selected" : ""}`}
                    style={{
                      position: "absolute",
                      top: (start + index) * ROW_HEIGHT,
                      left: 0,
                      right: 0,
                      height: ROW_HEIGHT,
                    }}
                    onClick={() => onSelect(family)}
                  >
                    <span className="font-row-name">{family}</span>
                    <span className="font-row-sample" style={{ fontFamily: familyStack(family) }}>
                      19:22
                    </span>
                    {isSelected && <Icon name="check" size={11} strokeWidth={2.4} />}
                  </button>
                );
              })}
            </div>
          </div>
        )}
        <div className="font-picker-footer">{l10n.fontCount(matches.length)}</div>
      </div>
    </Modal>
  );
}
