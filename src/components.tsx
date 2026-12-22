import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type CSSProperties,
  type ReactNode,
} from "react";
import { bytesOf, colorFromBytes, hexOf, parseHex, rgbaCss } from "./clock";
import type { L10n } from "./i18n";
import {
  ANCHORS,
  anchorColumn,
  anchorRow,
  type ClockScreenAnchor,
  type RGBAColor,
} from "./types";

// MARK: - Icons

export type IconName =
  | "plus"
  | "check"
  | "more"
  | "search"
  | "close"
  | "reset"
  | "power"
  | "chevronDown"
  | "sliders"
  | "appearance"
  | "typography"
  | "time"
  | "general"
  | "sparkles"
  | "move"
  | "resize"
  | "cursor"
  | "type"
  | "arrowUpRight"
  | "refresh"
  | "pencil"
  | "trash";

const ICON_PATHS: Record<IconName, ReactNode> = {
  plus: <path d="M8 3.5v9M3.5 8h9" />,
  check: <path d="M3 8.5l3.2 3.2L13 4.8" />,
  more: (
    <>
      <circle cx="3.5" cy="8" r="1" fill="currentColor" stroke="none" />
      <circle cx="8" cy="8" r="1" fill="currentColor" stroke="none" />
      <circle cx="12.5" cy="8" r="1" fill="currentColor" stroke="none" />
    </>
  ),
  search: (
    <>
      <circle cx="7" cy="7" r="4" />
      <path d="M10.2 10.2L13.5 13.5" />
    </>
  ),
  close: <path d="M4 4l8 8M12 4l-8 8" />,
  reset: (
    <>
      <path d="M3.2 8a4.8 4.8 0 1 0 1.5-3.5" />
      <path d="M3 2.8v2.6h2.6" />
    </>
  ),
  power: (
    <>
      <path d="M8 2.5v5" />
      <path d="M4.6 4.6a4.8 4.8 0 1 0 6.8 0" />
    </>
  ),
  chevronDown: <path d="M4 6l4 4 4-4" />,
  sliders: (
    <>
      <path d="M3 5h10M3 11h10" />
      <circle cx="6" cy="5" r="1.6" fill="var(--card)" />
      <circle cx="10" cy="11" r="1.6" fill="var(--card)" />
    </>
  ),
  appearance: (
    <>
      <circle cx="8" cy="8" r="5.2" />
      <path d="M8 2.8a5.2 5.2 0 0 0 0 10.4z" fill="currentColor" stroke="none" />
    </>
  ),
  typography: (
    <>
      <path d="M3.5 4.2V3h9v1.2" />
      <path d="M8 3v10M5.8 13h4.4" />
    </>
  ),
  time: (
    <>
      <circle cx="8" cy="8" r="5.4" />
      <path d="M8 4.8V8l2.2 1.5" />
    </>
  ),
  general: (
    <>
      <path d="M3 5h6.5M12 5h1M3 11h1M6.5 11H13" />
      <circle cx="10.8" cy="5" r="1.4" />
      <circle cx="5.2" cy="11" r="1.4" />
    </>
  ),
  sparkles: (
    <>
      <path d="M8 2.2l1.2 3.3 3.3 1.2-3.3 1.2L8 11.2 6.8 7.9 3.5 6.7l3.3-1.2z" />
      <path d="M12.4 10.6l.5 1.3 1.3.5-1.3.5-.5 1.3-.5-1.3-1.3-.5 1.3-.5z" />
    </>
  ),
  move: <path d="M8 2.5v11M2.5 8h11M6 4.5L8 2.5l2 2M6 11.5L8 13.5l2-2M4.5 6L2.5 8l2 2M11.5 6l2 2-2 2" />,
  resize: <path d="M3 8V3h5M13 8v5H8M3 3l4 4M13 13l-4-4" />,
  cursor: <path d="M4 2.5l7.5 5.4-3.3.6 2 3.6-1.4.8-2-3.6-2.3 2.4z" />,
  type: (
    <>
      <path d="M3.5 4.2V3h9v1.2" />
      <path d="M8 3v10M5.8 13h4.4" />
    </>
  ),
  arrowUpRight: <path d="M4.5 11.5l7-7M6 4.5h5.5V10" />,
  refresh: (
    <>
      <path d="M12.6 8a4.6 4.6 0 1 1-1.4-3.3" />
      <path d="M12.8 2.8v2.6h-2.6" />
    </>
  ),
  pencil: <path d="M3 13l.8-2.8 7.3-7.3 2 2-7.3 7.3zM9.8 4.2l2 2" />,
  trash: (
    <>
      <path d="M3.2 4.5h9.6M6.2 4.5V3h3.6v1.5M4.5 4.5l.6 8.3h5.8l.6-8.3M6.7 7v3.6M9.3 7v3.6" />
    </>
  ),
};

export function Icon({
  name,
  size = 14,
  strokeWidth = 1.6,
  className,
}: {
  name: IconName;
  size?: number;
  strokeWidth?: number;
  className?: string;
}) {
  return (
    <svg
      className={`icon${className ? ` ${className}` : ""}`}
      width={size}
      height={size}
      viewBox="0 0 16 16"
      fill="none"
      stroke="currentColor"
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      {ICON_PATHS[name]}
    </svg>
  );
}

export function BrandMark({ size = 36 }: { size?: number }) {
  return (
    <img
      className="brand-mark"
      src="/icon.png"
      width={size}
      height={size}
      alt="LumaClock"
      draggable={false}
    />
  );
}

// MARK: - Layout primitives

export function Card({
  children,
  className,
  style,
}: {
  children: ReactNode;
  className?: string;
  style?: CSSProperties;
}) {
  return (
    <section className={`card${className ? ` ${className}` : ""}`} style={style}>
      {children}
    </section>
  );
}

export function CardHeader({ title, badge }: { title: string; badge?: string }) {
  return (
    <div className="card-header">
      <span className="card-title">{title}</span>
      {badge && <span className="badge">{badge}</span>}
    </div>
  );
}

export function Hairline() {
  return <div className="hairline" />;
}

type ButtonKind = "secondary" | "primary" | "destructive" | "quiet";

export function Button({
  title,
  icon,
  kind = "secondary",
  onClick,
  disabled,
  ariaLabel,
}: {
  title: string;
  icon?: IconName;
  kind?: ButtonKind;
  onClick: () => void;
  disabled?: boolean;
  ariaLabel?: string;
}) {
  return (
    <button
      type="button"
      className={`btn btn-${kind}`}
      onClick={onClick}
      disabled={disabled}
      aria-label={ariaLabel ?? title}
    >
      {icon && <Icon name={icon} size={12} strokeWidth={1.9} />}
      <span>{title}</span>
    </button>
  );
}

// MARK: - Slider

interface SliderProps {
  title: string;
  value: number;
  min: number;
  max: number;
  step: number;
  format: (value: number) => string;
  onChange: (value: number) => void;
}

export function Slider({ title, value, min, max, step, format, onChange }: SliderProps) {
  const [draft, setDraft] = useState<number | null>(null);
  const shown = draft ?? value;
  const pending = useRef<number | null>(null);
  const timer = useRef<number | null>(null);
  const lastSent = useRef(0);
  const clearTimer = useRef<number | null>(null);

  useEffect(
    () => () => {
      if (timer.current) window.clearTimeout(timer.current);
      if (clearTimer.current) window.clearTimeout(clearTimer.current);
    },
    [],
  );

  useEffect(() => {
    if (draft !== null && Math.abs(draft - value) < step / 2) {
      setDraft(null);
    }
  }, [value, draft, step]);

  const flush = useCallback(() => {
    if (pending.current !== null) {
      const next = pending.current;
      pending.current = null;
      lastSent.current = performance.now();
      onChange(next);
    }
  }, [onChange]);

  const handleChange = (next: number) => {
    setDraft(next);
    pending.current = next;
    if (clearTimer.current) {
      window.clearTimeout(clearTimer.current);
      clearTimer.current = null;
    }
    const elapsed = performance.now() - lastSent.current;
    if (elapsed >= 50) {
      flush();
    } else if (timer.current === null) {
      timer.current = window.setTimeout(() => {
        timer.current = null;
        flush();
      }, 50 - elapsed);
    }
  };

  const handleEnd = () => {
    if (timer.current) {
      window.clearTimeout(timer.current);
      timer.current = null;
    }
    flush();
    clearTimer.current = window.setTimeout(() => setDraft(null), 350);
  };

  const fraction = Math.max(0, Math.min(1, (shown - min) / (max - min)));

  return (
    <div className="slider-row">
      <div className="slider-head">
        <span className="slider-title">{title}</span>
        <span className="slider-value">{format(shown)}</span>
      </div>
      <input
        className="luma-slider"
        type="range"
        min={min}
        max={max}
        step={step}
        value={shown}
        aria-label={title}
        style={{ "--fraction": fraction } as CSSProperties}
        onChange={(event) => handleChange(Number(event.target.value))}
        onPointerUp={handleEnd}
        onKeyUp={handleEnd}
        onBlur={handleEnd}
      />
    </div>
  );
}

// MARK: - Segmented pill

export interface Segment<T> {
  value: T;
  label: string;
}

export function SegmentedPill<T extends string | boolean>({
  options,
  value,
  onChange,
  disabled,
  ariaLabel,
}: {
  options: Segment<T>[];
  value: T;
  onChange: (value: T) => void;
  disabled?: boolean;
  ariaLabel?: string;
}) {
  return (
    <div className="segmented" role="tablist" aria-label={ariaLabel}>
      {options.map((option) => {
        const selected = option.value === value;
        return (
          <button
            key={String(option.value)}
            type="button"
            role="tab"
            aria-selected={selected}
            className={`segment${selected ? " selected" : ""}`}
            disabled={disabled}
            onClick={() => {
              if (!selected) onChange(option.value);
            }}
          >
            {option.label}
          </button>
        );
      })}
    </div>
  );
}

// MARK: - Toggle

export function ToggleRow({
  title,
  subtitle,
  checked,
  onChange,
  disabled,
}: {
  title: string;
  subtitle?: string;
  checked: boolean;
  onChange: (checked: boolean) => void;
  disabled?: boolean;
}) {
  return (
    <div className={`toggle-row${disabled ? " disabled" : ""}`}>
      <div className="toggle-copy">
        <div className="toggle-title">{title}</div>
        {subtitle && <div className="toggle-subtitle">{subtitle}</div>}
      </div>
      <button
        type="button"
        role="switch"
        aria-checked={checked}
        aria-label={title}
        disabled={disabled}
        className={`switch${checked ? " on" : ""}`}
        onClick={() => onChange(!checked)}
      >
        <span className="switch-knob" />
      </button>
    </div>
  );
}

// MARK: - Modal

export function Modal({
  children,
  onClose,
  width = 340,
}: {
  children: ReactNode;
  onClose: () => void;
  width?: number;
}) {
  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") onClose();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onClose]);

  return (
    <div
      className="modal-overlay"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
    >
      <div className="modal-panel" role="dialog" aria-modal="true" style={{ width }}>
        {children}
      </div>
    </div>
  );
}

// MARK: - Context menu

export interface ContextMenuItem {
  label: string;
  icon?: IconName;
  danger?: boolean;
  onSelect: () => void;
}

export function ContextMenu({
  x,
  y,
  items,
  onClose,
}: {
  x: number;
  y: number;
  items: ContextMenuItem[];
  onClose: () => void;
}) {
  const menuRef = useRef<HTMLDivElement>(null);
  const [position, setPosition] = useState({ left: x, top: y });

  useEffect(() => {
    const menu = menuRef.current;
    if (!menu) return;
    const rect = menu.getBoundingClientRect();
    const left = Math.min(x, window.innerWidth - rect.width - 8);
    const top = Math.min(y, window.innerHeight - rect.height - 8);
    setPosition({ left: Math.max(8, left), top: Math.max(8, top) });
  }, [x, y]);

  useEffect(() => {
    const close = () => onClose();
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") onClose();
    };
    const onPointer = (event: PointerEvent) => {
      if (menuRef.current && event.target instanceof Node && menuRef.current.contains(event.target)) {
        return;
      }
      onClose();
    };
    window.addEventListener("pointerdown", onPointer, true);
    window.addEventListener("keydown", onKey);
    window.addEventListener("blur", close);
    window.addEventListener("resize", close);
    return () => {
      window.removeEventListener("pointerdown", onPointer, true);
      window.removeEventListener("keydown", onKey);
      window.removeEventListener("blur", close);
      window.removeEventListener("resize", close);
    };
  }, [onClose]);

  return (
    <div
      ref={menuRef}
      className="context-menu"
      role="menu"
      style={{ left: position.left, top: position.top }}
    >
      {items.map((item) => (
        <button
          key={item.label}
          type="button"
          role="menuitem"
          className={`context-menu-item${item.danger ? " danger" : ""}`}
          onClick={() => {
            onClose();
            item.onSelect();
          }}
        >
          {item.icon && <Icon name={item.icon} size={13} />}
          <span>{item.label}</span>
        </button>
      ))}
    </div>
  );
}

// MARK: - Position grid

const MARKER_POSITION: Record<ClockScreenAnchor, CSSProperties> = {
  topLeft: { top: 4, left: 5 },
  topCenter: { top: 4, left: "50%", transform: "translateX(-50%)" },
  topRight: { top: 4, right: 5 },
  middleLeft: { top: "50%", left: 5, transform: "translateY(-50%)" },
  center: { top: "50%", left: "50%", transform: "translate(-50%, -50%)" },
  middleRight: { top: "50%", right: 5, transform: "translateY(-50%)" },
  bottomLeft: { bottom: 4, left: 5 },
  bottomCenter: { bottom: 4, left: "50%", transform: "translateX(-50%)" },
  bottomRight: { bottom: 4, right: 5 },
};

export function PositionGrid({
  selected,
  l10n,
  onSelect,
}: {
  selected: ClockScreenAnchor | null;
  l10n: L10n;
  onSelect: (anchor: ClockScreenAnchor) => void;
}) {
  return (
    <div className="position-grid">
      {[0, 1, 2].map((row) => (
        <div className="position-row" key={row}>
          {[0, 1, 2].map((column) => {
            const anchor = ANCHORS.find((a) => anchorRow(a) === row && anchorColumn(a) === column);
            if (!anchor) return null;
            const isSelected = selected === anchor;
            const title = l10n.moveToPosition(anchor);
            return (
              <button
                key={anchor}
                type="button"
                className={`position-cell${isSelected ? " selected" : ""}`}
                title={title}
                aria-label={title}
                aria-pressed={isSelected}
                onClick={() => onSelect(anchor)}
              >
                <span className="position-marker" style={MARKER_POSITION[anchor]} />
              </button>
            );
          })}
        </div>
      ))}
    </div>
  );
}

// MARK: - Color swatches & editor

export function SwatchRow({
  colors,
  currentHex,
  recentHexes,
  removeTitle,
  onPick,
  onRemove,
}: {
  colors: RGBAColor[];
  currentHex: string;
  recentHexes: Set<string>;
  removeTitle: string;
  onPick: (color: RGBAColor) => void;
  onRemove: (color: RGBAColor) => void;
}) {
  const [menu, setMenu] = useState<{ x: number; y: number; color: RGBAColor } | null>(null);
  return (
    <>
      <div className="swatch-row">
        {colors.map((color) => {
          const hex = hexOf(color);
        const selected = hex === currentHex;
        // The color in use stays pinned in the row: its swatch can never be removed.
        const removable = recentHexes.has(hex) && !selected;
          return (
            <button
              key={hex}
              type="button"
              className={`swatch${selected ? " selected" : ""}`}
              style={{ "--swatch": rgbaCss(color, 1) } as CSSProperties}
              title={removable ? `${hex} · ${removeTitle}` : hex}
              aria-label={hex}
              aria-pressed={selected}
              onClick={() => onPick(color)}
              onContextMenu={(event) => {
                if (!removable) return;
                event.preventDefault();
                setMenu({ x: event.clientX, y: event.clientY, color });
              }}
            >
              <span className="swatch-dot">{selected && <Icon name="check" size={9} strokeWidth={2.6} />}</span>
            </button>
          );
        })}
      </div>
      {menu && (
        <ContextMenu
          x={menu.x}
          y={menu.y}
          onClose={() => setMenu(null)}
          items={[
            {
              label: removeTitle,
              icon: "trash",
              danger: true,
              onSelect: () => onRemove(menu.color),
            },
          ]}
        />
      )}
    </>
  );
}

function clampByte(text: string): number | null {
  if (!/^\d{1,3}$/.test(text.trim())) return null;
  const value = parseInt(text, 10);
  if (value < 0 || value > 255) return null;
  return value;
}

export function ColorEditor({
  color,
  label,
  l10n,
  anchor,
  onPreview,
  onCommit,
  onClose,
}: {
  color: RGBAColor;
  label: string;
  l10n: L10n;
  anchor: DOMRect | null;
  onPreview: (color: RGBAColor) => void;
  onCommit: (color: RGBAColor) => void;
  onClose: () => void;
}) {
  const panelRef = useRef<HTMLDivElement>(null);
  const [position, setPosition] = useState<{ left: number; top: number } | null>(null);

  useLayoutEffect(() => {
    const panel = panelRef.current;
    if (!panel || !anchor) return;
    const rect = panel.getBoundingClientRect();
    let left = anchor.right - rect.width;
    left = Math.min(Math.max(8, left), window.innerWidth - rect.width - 8);
    let top = anchor.bottom + 8;
    if (top + rect.height > window.innerHeight - 8) {
      top = Math.max(8, anchor.top - rect.height - 8);
    }
    setPosition({ left, top });
  }, [anchor]);

  const [fields, setFields] = useState<[string, string, string]>(() => {
    const [r, g, b] = bytesOf(color);
    return [String(r), String(g), String(b)];
  });
  const [hexField, setHexField] = useState(() => hexOf(color).replace(/^#/, ""));
  const latest = useRef(color);

  const applyColor = (next: RGBAColor) => {
    latest.current = next;
    setHexField(hexOf(next).replace(/^#/, ""));
    const [r, g, b] = bytesOf(next);
    setFields([String(r), String(g), String(b)]);
    onPreview(next);
  };

  const onChannelChange = (index: 0 | 1 | 2, text: string) => {
    const nextFields: [string, string, string] = [...fields] as [string, string, string];
    nextFields[index] = text.replace(/[^0-9]/g, "").slice(0, 3);
    setFields(nextFields);
    const parsed = nextFields.map(clampByte);
    if (parsed.every((value) => value !== null)) {
      const next = colorFromBytes(parsed[0] as number, parsed[1] as number, parsed[2] as number);
      latest.current = next;
      setHexField(hexOf(next).replace(/^#/, ""));
      onPreview(next);
    }
  };

  const commitAndClose = () => {
    onCommit(latest.current);
    onClose();
  };

  return (
    <>
      <div className="popover-dismiss" onMouseDown={commitAndClose} />
      <div
        ref={panelRef}
        className="color-editor"
        role="dialog"
        aria-label={l10n.editRGB}
        style={{
          left: position?.left ?? 0,
          top: position?.top ?? 0,
          visibility: position ? "visible" : "hidden",
        }}
      >
        <div className="color-editor-title">{label}</div>
        <div className="color-editor-top">
          <input
            className="native-color"
            type="color"
            aria-label={l10n.editRGB}
            value={hexOf(latest.current)}
            onChange={(event) => {
              const parsed = parseHex(event.target.value);
              if (parsed) applyColor(parsed);
            }}
          />
          <div className="hex-field">
            <span className="hex-prefix">#</span>
            <input
              className="text-input mono"
              aria-label="Hex"
              value={hexField}
              maxLength={7}
              spellCheck={false}
              onChange={(event) => {
                const raw = event.target.value.toUpperCase().replace(/[^0-9A-F#]/g, "");
                setHexField(raw);
                const parsed = parseHex(raw);
                if (parsed) {
                  latest.current = parsed;
                  const [r, g, b] = bytesOf(parsed);
                  setFields([String(r), String(g), String(b)]);
                  onPreview(parsed);
                }
              }}
              onBlur={() => setHexField(hexOf(latest.current).replace(/^#/, ""))}
            />
          </div>
        </div>
        <div className="rgb-row">
          {(["R", "G", "B"] as const).map((channel, index) => (
            <label className="rgb-field" key={channel}>
              <span>{channel}</span>
              <input
                className="text-input mono"
                inputMode="numeric"
                value={fields[index]}
                maxLength={3}
                aria-label={channel}
                onChange={(event) => onChannelChange(index as 0 | 1 | 2, event.target.value)}
                onBlur={() => {
                  const parsed = fields.map(clampByte);
                  if (parsed.some((value) => value === null)) {
                    const [r, g, b] = bytesOf(latest.current);
                    setFields([String(r), String(g), String(b)]);
                  }
                }}
              />
            </label>
          ))}
        </div>
        <div className="color-editor-hint">{l10n.rgbHint}</div>
        <div className="color-editor-footer">
          <button type="button" className="btn btn-primary" onClick={commitAndClose}>
            {l10n.done}
          </button>
        </div>
      </div>
    </>
  );
}
