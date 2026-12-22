import { useMemo } from "react";
import type { CSSProperties } from "react";
import type { ClockDisplay } from "./clock";
import { fontStack, rgbaCss } from "./clock";
import type { ClockPreferences, FontFamilyInfo } from "./types";
import { FONT_WEIGHT_CSS } from "./types";

let measureContext: CanvasRenderingContext2D | null = null;
const widthCache = new Map<string, { digit: number; colon: number }>();

function measureSlots(font: string): { digit: number; colon: number } {
  const cached = widthCache.get(font);
  if (cached) return cached;
  if (!measureContext) {
    measureContext = document.createElement("canvas").getContext("2d");
  }
  let digit = 0;
  let colon = 0;
  if (measureContext) {
    measureContext.font = font;
    for (let n = 0; n <= 9; n += 1) {
      digit = Math.max(digit, measureContext.measureText(String(n)).width);
    }
    colon = measureContext.measureText(":").width;
  }
  const result = { digit: digit || 0.6 * 32, colon: colon || 0.3 * 32 };
  widthCache.set(font, result);
  return result;
}

interface Token {
  ch: string;
  colon: boolean;
}

interface ClockFaceProps {
  prefs: ClockPreferences;
  display: ClockDisplay;
  colonDimmed: boolean;
  families: FontFamilyInfo[];
  animateColon?: boolean;
  className?: string;
}

/**
 * Renders the clock face — pill background, rim, digits, meridiem and date — with
 * the same proportional metrics as the native renderer. Used by the floating clock
 * window, the live preview and every preset/style thumbnail.
 */
export function ClockFace({
  prefs,
  display,
  colonDimmed,
  families,
  animateColon = true,
  className,
}: ClockFaceProps) {
  const s = prefs.fontSize;
  const stack = fontStack(prefs.fontFamily, prefs.customFontFamily, families);
  const weight = FONT_WEIGHT_CSS[prefs.fontWeight];
  const tracking = (prefs.letterSpacing * s) / 32;
  const margin = s * 0.36;
  const hasBackground = prefs.backgroundStyle !== "transparent";
  const padH = hasBackground ? s * 0.34 : 0;
  const padV = hasBackground ? s * 0.15 : 0;

  const slots = useMemo(() => {
    const font = `${weight} ${s}px ${stack}`;
    return measureSlots(font);
  }, [weight, s, stack]);

  const tokens = useMemo<Token[]>(() => {
    const list: Token[] = [];
    for (const ch of display.hour) list.push({ ch, colon: false });
    list.push({ ch: ":", colon: true });
    for (const ch of display.minute) list.push({ ch, colon: false });
    if (prefs.showSeconds) {
      list.push({ ch: ":", colon: true });
      for (const ch of display.second) list.push({ ch, colon: false });
    }
    return list;
  }, [display.hour, display.minute, display.second, prefs.showSeconds]);

  const textColor = prefs.textColor;
  const bgColor = prefs.backgroundColor;
  const dropShadow = prefs.dropShadow;
  const glow = prefs.glow;
  const dropRadius = s * 0.15;
  const dropOffset = s * 0.055;
  const glowRadius = s * 0.26;

  const pillRadius = hasBackground
    ? Math.min(Math.max(0, prefs.cornerRadius * (s / 32)), 9999)
    : 0;

  let fillAlpha = 0;
  let rimTop = 0;
  let rimBottom = 0;
  let rimWidth = 0;
  if (prefs.backgroundStyle === "glass") {
    fillAlpha = prefs.backgroundOpacity * 0.62 * bgColor.alpha;
    rimTop = 0.3;
    rimBottom = 0.05;
    rimWidth = Math.max(0.75, s * 0.026);
  } else if (prefs.backgroundStyle === "solid") {
    fillAlpha = prefs.backgroundOpacity * bgColor.alpha;
    rimTop = 0.14;
    rimBottom = 0.02;
    rimWidth = Math.max(0.75, s * 0.026) * 0.8;
  }

  const shadows: string[] = [];
  if (hasBackground) {
    if (dropShadow > 0.001) {
      shadows.push(`0 ${dropOffset}px ${dropRadius * 2}px rgba(0, 0, 0, ${dropShadow})`);
    }
    if (glow > 0.001) {
      shadows.push(`0 0 ${glowRadius * 2}px ${rgbaCss(textColor, glow)}`);
    }
  }

  const textShadows: string[] = [];
  if (!hasBackground) {
    if (dropShadow > 0.001) {
      textShadows.push(`0 ${dropOffset}px ${dropRadius * 2}px rgba(0, 0, 0, ${dropShadow})`);
    }
    if (glow > 0.001) {
      textShadows.push(`0 0 ${glowRadius * 2}px ${rgbaCss(textColor, glow)}`);
    }
  }

  const pillStyle: CSSProperties = {
    padding: hasBackground ? `${padV}px ${padH}px` : 0,
    borderRadius: pillRadius,
    background:
      hasBackground && prefs.backgroundStyle === "glass"
        ? rgbaCss(bgColor, fillAlpha)
        : hasBackground
          ? rgbaCss(bgColor, fillAlpha)
          : "transparent",
    boxShadow: shadows.length > 0 ? shadows.join(", ") : undefined,
    textShadow: textShadows.length > 0 ? textShadows.join(", ") : undefined,
    backdropFilter:
      prefs.backgroundStyle === "glass"
        ? `blur(${Math.max(18, s * 0.6)}px) saturate(150%)`
        : undefined,
    WebkitBackdropFilter:
      prefs.backgroundStyle === "glass"
        ? `blur(${Math.max(18, s * 0.6)}px) saturate(150%)`
        : undefined,
    color: rgbaCss(textColor, textColor.alpha),
    fontFamily: stack,
    fontWeight: weight,
    fontSize: s,
  };

  const rimStyle: CSSProperties = {
    position: "absolute",
    inset: 0,
    borderRadius: "inherit",
    padding: rimWidth,
    background: `linear-gradient(135deg, rgba(255, 255, 255, ${rimTop}), rgba(255, 255, 255, ${rimBottom}))`,
    WebkitMask: "linear-gradient(#fff 0 0) content-box, linear-gradient(#fff 0 0)",
    WebkitMaskComposite: "xor",
    mask: "linear-gradient(#fff 0 0) content-box, linear-gradient(#fff 0 0)",
    maskComposite: "exclude",
    pointerEvents: "none",
  };

  const colonOpacity = colonDimmed ? 0.26 : 1;
  const dateSize = s * 0.27;
  const meridiemSize = s * 0.27;

  return (
    <div
      className={`clock-face${className ? ` ${className}` : ""}`}
      style={{ padding: margin, opacity: prefs.clockOpacity }}
      role="img"
      aria-label={display.accessibilityText}
    >
      <div className="clock-pill" style={pillStyle}>
        {hasBackground && <span className="clock-rim" style={rimStyle} aria-hidden="true" />}
        <div className="clock-time-row">
          <span className="clock-digits">
            {tokens.map((token, index) => (
              <span
                key={index}
                className={token.colon ? "clock-colon" : "clock-digit"}
                style={{
                  display: "inline-block",
                  width: token.colon ? slots.colon : slots.digit,
                  textAlign: "center",
                  marginRight: index < tokens.length - 1 ? tracking : 0,
                  opacity: token.colon ? colonOpacity : 1,
                  transition: animateColon ? "opacity 0.16s ease-in-out" : undefined,
                }}
              >
                {token.ch}
              </span>
            ))}
          </span>
          {display.meridiem && (
            <span
              className="clock-meridiem"
              style={{
                fontSize: meridiemSize,
                fontWeight: 600,
                marginLeft: s * 0.13,
                letterSpacing: meridiemSize * 0.09,
                color: rgbaCss(textColor, textColor.alpha * 0.86),
              }}
            >
              {display.meridiem}
            </span>
          )}
        </div>
        {display.dateText && (
          <div
            className="clock-date"
            style={{
              fontSize: dateSize,
              fontWeight: 500,
              marginTop: s * 0.035,
              letterSpacing: dateSize * 0.055 + tracking * 0.5,
              color: rgbaCss(textColor, textColor.alpha * 0.82),
            }}
          >
            {display.dateText}
          </div>
        )}
      </div>
    </div>
  );
}
