export interface RGBAColor {
  red: number;
  green: number;
  blue: number;
  alpha: number;
}

export type ClockBackgroundStyle = "transparent" | "glass" | "solid";

export type ClockFontFamily =
  | "rounded"
  | "system"
  | "mono"
  | "avenirNext"
  | "dinAlternate"
  | "futura"
  | "georgia"
  | "didot";

export type ClockFontWeight = "light" | "regular" | "medium" | "semibold" | "bold";

export type AppLanguage = "en" | "zh-Hans";

export type ClockScreenAnchor =
  | "topLeft"
  | "topCenter"
  | "topRight"
  | "middleLeft"
  | "center"
  | "middleRight"
  | "bottomLeft"
  | "bottomCenter"
  | "bottomRight";

export interface SavedStylePosition {
  x: number;
  y: number;
}

export interface SavedStyle {
  id: string;
  name: string;
  textColor: RGBAColor;
  fontFamily: ClockFontFamily;
  customFontFamily: string | null;
  fontWeight: ClockFontWeight;
  fontSize: number;
  letterSpacing: number;
  backgroundStyle: ClockBackgroundStyle;
  backgroundColor: RGBAColor;
  backgroundOpacity: number;
  cornerRadius: number;
  dropShadow: number;
  glow: number;
  position: SavedStylePosition | null;
}

export interface ClockPreferences {
  presetID: string | null;
  activeStyleID: string | null;
  textColor: RGBAColor;
  fontFamily: ClockFontFamily;
  customFontFamily: string | null;
  fontWeight: ClockFontWeight;
  fontSize: number;
  letterSpacing: number;
  backgroundStyle: ClockBackgroundStyle;
  backgroundColor: RGBAColor;
  backgroundOpacity: number;
  cornerRadius: number;
  dropShadow: number;
  glow: number;
  use24Hour: boolean;
  showSeconds: boolean;
  blinkColon: boolean;
  showDate: boolean;
  showWeekday: boolean;
  clockOpacity: number;
  lockPosition: boolean;
  language: AppLanguage;
  recentTextColors: RGBAColor[];
  recentBackgroundColors: RGBAColor[];
  recentSystemFonts: string[];
  savedStyles: SavedStyle[];
}

export interface PresetInfo {
  id: string;
  template: ClockPreferences;
}

export interface FontFamilyInfo {
  id: ClockFontFamily;
  cssStack: string;
  weights: ClockFontWeight[];
}

export interface Bootstrap {
  preferences: ClockPreferences;
  fonts: string[];
  version: string;
  platform: string;
  autostart: boolean;
  presets: PresetInfo[];
  textColors: RGBAColor[];
  backgroundColors: RGBAColor[];
  fontFamilies: FontFamilyInfo[];
}

export interface ClockPlacement {
  anchor: ClockScreenAnchor;
  displayName: string | null;
}

export const FONT_WEIGHTS: ClockFontWeight[] = ["light", "regular", "medium", "semibold", "bold"];

export const FONT_WEIGHT_CSS: Record<ClockFontWeight, number> = {
  light: 300,
  regular: 400,
  medium: 500,
  semibold: 600,
  bold: 700,
};

export const LIMITS = {
  fontSizeMin: 14,
  fontSizeMax: 160,
  letterSpacingMin: -1,
  letterSpacingMax: 6,
  cornerRadiusMax: 44,
  clockOpacityMin: 0.35,
  defaultFontSize: 32,
} as const;

export const ANCHORS: ClockScreenAnchor[] = [
  "topLeft",
  "topCenter",
  "topRight",
  "middleLeft",
  "center",
  "middleRight",
  "bottomLeft",
  "bottomCenter",
  "bottomRight",
];

export function anchorRow(anchor: ClockScreenAnchor): number {
  if (anchor === "topLeft" || anchor === "topCenter" || anchor === "topRight") return 0;
  if (anchor === "middleLeft" || anchor === "center" || anchor === "middleRight") return 1;
  return 2;
}

export function anchorColumn(anchor: ClockScreenAnchor): number {
  if (anchor === "topLeft" || anchor === "middleLeft" || anchor === "bottomLeft") return 0;
  if (anchor === "topCenter" || anchor === "center" || anchor === "bottomCenter") return 1;
  return 2;
}
