import type {
  AppLanguage,
  ClockFontFamily,
  ClockFontWeight,
  ClockPreferences,
  FontFamilyInfo,
  RGBAColor,
  SavedStyle,
} from "./types";
import { FONT_WEIGHTS, FONT_WEIGHT_CSS } from "./types";

export function hexOf(color: RGBAColor): string {
  const channel = (value: number) =>
    Math.max(0, Math.min(255, Math.round(value * 255)))
      .toString(16)
      .padStart(2, "0")
      .toUpperCase();
  return `#${channel(color.red)}${channel(color.green)}${channel(color.blue)}`;
}

export function rgbaCss(color: RGBAColor, alpha = color.alpha): string {
  const r = Math.round(color.red * 255);
  const g = Math.round(color.green * 255);
  const b = Math.round(color.blue * 255);
  return `rgba(${r}, ${g}, ${b}, ${Math.max(0, Math.min(1, alpha)).toFixed(3)})`;
}

export function colorFromBytes(red: number, green: number, blue: number, alpha = 1): RGBAColor {
  return { red: red / 255, green: green / 255, blue: blue / 255, alpha };
}

export function bytesOf(color: RGBAColor): [number, number, number] {
  return [Math.round(color.red * 255), Math.round(color.green * 255), Math.round(color.blue * 255)];
}

/** Accepts `#RRGGBB`, `RRGGBB` or `#RGB` style text. */
export function parseHex(input: string): RGBAColor | null {
  let value = input.trim().replace(/^#/, "");
  if (value.length === 3) {
    value = value
      .split("")
      .map((c) => c + c)
      .join("");
  }
  if (value.length !== 6 || !/^[0-9a-fA-F]{6}$/.test(value)) return null;
  const n = parseInt(value, 16);
  return colorFromBytes((n >> 16) & 0xff, (n >> 8) & 0xff, n & 0xff);
}

export function luminance(color: RGBAColor): number {
  const linear = (channel: number) =>
    channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
  return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue);
}

/** True for colors that read as "ink" and need a light backdrop behind them. */
export function isDarkColor(color: RGBAColor): boolean {
  return luminance(color) < 0.42;
}

export function weightOrder(weight: ClockFontWeight): number {
  return FONT_WEIGHTS.indexOf(weight);
}

export function resolveWeight(weight: ClockFontWeight, available: ClockFontWeight[]): ClockFontWeight {
  if (available.length === 0) return weight;
  if (available.includes(weight)) return weight;
  const target = weightOrder(weight);
  let best = available[0];
  let bestDistance = Number.MAX_SAFE_INTEGER;
  for (const candidate of available) {
    const distance = Math.abs(weightOrder(candidate) - target);
    if (distance < bestDistance) {
      bestDistance = distance;
      best = candidate;
    }
  }
  return best;
}

export function fontStack(
  family: ClockFontFamily,
  customFontFamily: string | null,
  families: FontFamilyInfo[],
): string {
  if (customFontFamily) {
    const escaped = customFontFamily.replace(/\\/g, "\\\\").replace(/"/g, '\\"');
    return `"${escaped}", sans-serif`;
  }
  return families.find((entry) => entry.id === family)?.cssStack ?? "system-ui, sans-serif";
}

export function fontShorthand(
  size: number,
  weight: ClockFontWeight,
  family: ClockFontFamily,
  customFontFamily: string | null,
  families: FontFamilyInfo[],
): string {
  return `${FONT_WEIGHT_CSS[weight]} ${size}px ${fontStack(family, customFontFamily, families)}`;
}

// MARK: - Time formatting

export interface ClockDisplay {
  hour: string;
  minute: string;
  second: string;
  meridiem: string | null;
  dateText: string | null;
  accessibilityText: string;
}

const WEEKDAYS_ZH = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"];
const WEEKDAYS_EN = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const MONTHS_EN = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

type DisplayPreferences = Pick<
  ClockPreferences,
  "use24Hour" | "showSeconds" | "showDate" | "showWeekday" | "language"
>;

export function formatDisplay(date: Date, preferences: DisplayPreferences): ClockDisplay {
  const hour24 = date.getHours();
  const minute = date.getMinutes();
  const second = date.getSeconds();

  let hourText: string;
  let meridiem: string | null;
  if (preferences.use24Hour) {
    hourText = String(hour24).padStart(2, "0");
    meridiem = null;
  } else {
    const hour12 = hour24 % 12 === 0 ? 12 : hour24 % 12;
    hourText = String(hour12);
    meridiem = hour24 < 12 ? "AM" : "PM";
  }
  const minuteText = String(minute).padStart(2, "0");
  const secondText = String(second).padStart(2, "0");

  let dateText: string | null = null;
  if (preferences.showDate) {
    const month = date.getMonth();
    const day = date.getDate();
    const weekdayIndex = date.getDay();
    let dateBase: string;
    let weekdayText: string;
    if (preferences.language === "zh-Hans") {
      dateBase = `${month + 1}月${day}日`;
      weekdayText = WEEKDAYS_ZH[weekdayIndex];
    } else {
      dateBase = `${MONTHS_EN[month]} ${day}`;
      weekdayText = WEEKDAYS_EN[weekdayIndex];
    }
    dateText = preferences.showWeekday ? `${dateBase} · ${weekdayText}` : dateBase;
  }

  let spoken: string;
  if (preferences.language === "zh-Hans") {
    let value = "";
    if (meridiem) value += meridiem === "AM" ? "上午 " : "下午 ";
    value += `${parseInt(hourText, 10)}点${minute}分`;
    if (preferences.showSeconds) value += `${second}秒`;
    if (dateText) value += `，${dateText}`;
    spoken = value;
  } else {
    let value = `${hourText}:${minuteText}`;
    if (preferences.showSeconds) value += `:${secondText}`;
    if (meridiem) value += ` ${meridiem}`;
    if (dateText) value += `, ${dateText.replace(" · ", ", ")}`;
    spoken = value;
  }

  return {
    hour: hourText,
    minute: minuteText,
    second: secondText,
    meridiem,
    dateText,
    accessibilityText: spoken,
  };
}

/** The fixed sample time used in preset thumbnails: 19:22:27 on 2026-12-21. */
export function sampleDate(): Date {
  return new Date(2026, 11, 21, 19, 22, 27);
}

// MARK: - Sample preferences for thumbnails

function appearanceOverrides(
  source: Pick<
    ClockPreferences,
    | "textColor"
    | "fontFamily"
    | "customFontFamily"
    | "fontWeight"
    | "letterSpacing"
    | "backgroundStyle"
    | "backgroundColor"
    | "backgroundOpacity"
    | "cornerRadius"
    | "dropShadow"
    | "glow"
  >,
  base: ClockPreferences,
  language: AppLanguage,
  fontSize: number,
): ClockPreferences {
  return {
    ...base,
    presetID: null,
    activeStyleID: null,
    textColor: source.textColor,
    fontFamily: source.fontFamily,
    customFontFamily: source.customFontFamily,
    fontWeight: source.fontWeight,
    fontSize,
    letterSpacing: source.letterSpacing,
    backgroundStyle: source.backgroundStyle,
    backgroundColor: source.backgroundColor,
    backgroundOpacity: source.backgroundOpacity,
    cornerRadius: source.cornerRadius,
    dropShadow: source.dropShadow,
    glow: source.glow,
    use24Hour: true,
    showSeconds: true,
    blinkColon: false,
    showDate: false,
    showWeekday: false,
    clockOpacity: 1,
    lockPosition: false,
    language,
  };
}

export function presetSample(
  template: ClockPreferences,
  base: ClockPreferences,
  language: AppLanguage,
): ClockPreferences {
  return appearanceOverrides(template, base, language, 14.5);
}

export function styleSample(
  style: SavedStyle,
  base: ClockPreferences,
  language: AppLanguage,
): ClockPreferences {
  return appearanceOverrides(style, base, language, 14.5);
}

export function isRecentColor(color: RGBAColor, recents: RGBAColor[]): boolean {
  const key = hexOf(color);
  return recents.some((entry) => hexOf(entry) === key);
}
