use crate::color::RGBAColor;
use crate::font::{ClockFontFamily, ClockFontWeight};
use crate::preset::ClockPreset;
use crate::saved_style::SavedStyle;
use serde::{Deserialize, Serialize};

pub struct ClockLimits;

impl ClockLimits {
    pub const FONT_SIZE_MIN: f64 = 14.0;
    pub const FONT_SIZE_MAX: f64 = 160.0;
    pub const LETTER_SPACING_MIN: f64 = -1.0;
    pub const LETTER_SPACING_MAX: f64 = 6.0;
    pub const CORNER_RADIUS_MAX: f64 = 44.0;
    pub const CLOCK_OPACITY_MIN: f64 = 0.35;
    pub const DEFAULT_FONT_SIZE: f64 = 32.0;
    pub const RECENT_COLORS: usize = 20;
    pub const RECENT_FONTS: usize = 20;
    pub const SAVED_STYLES: usize = 12;
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum ClockBackgroundStyle {
    Transparent,
    Glass,
    Solid,
}

impl ClockBackgroundStyle {
    pub const ALL: [Self; 3] = [Self::Transparent, Self::Glass, Self::Solid];

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Transparent => "transparent",
            Self::Glass => "glass",
            Self::Solid => "solid",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        Self::ALL.iter().copied().find(|s| s.as_str() == value)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum AppLanguage {
    #[serde(rename = "en")]
    English,
    #[serde(rename = "zh-Hans")]
    SimplifiedChinese,
}

impl AppLanguage {
    pub const ALL: [Self; 2] = [Self::English, Self::SimplifiedChinese];

    pub fn as_str(self) -> &'static str {
        match self {
            Self::English => "en",
            Self::SimplifiedChinese => "zh-Hans",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "en" => Some(Self::English),
            "zh-Hans" => Some(Self::SimplifiedChinese),
            _ => None,
        }
    }

    pub fn display_name(self) -> &'static str {
        match self {
            Self::English => "English",
            Self::SimplifiedChinese => "简体中文",
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default, rename_all = "camelCase")]
pub struct ClockPreferences {
    // Appearance
    #[serde(rename = "presetID")]
    pub preset_id: Option<String>,
    /// Identifier of the active user-saved style, or nil when a curated preset or a
    /// custom look is active.
    #[serde(rename = "activeStyleID")]
    pub active_style_id: Option<String>,
    pub text_color: RGBAColor,
    pub font_family: ClockFontFamily,
    /// Any font family installed on the machine, chosen from System Fonts. When set
    /// it takes precedence over the curated `font_family` preset.
    pub custom_font_family: Option<String>,
    pub font_weight: ClockFontWeight,
    pub font_size: f64,
    pub letter_spacing: f64,
    pub background_style: ClockBackgroundStyle,
    pub background_color: RGBAColor,
    pub background_opacity: f64,
    pub corner_radius: f64,
    pub drop_shadow: f64,
    pub glow: f64,

    // Time
    #[serde(rename = "use24Hour")]
    pub use_24_hour: bool,
    pub show_seconds: bool,
    pub blink_colon: bool,
    pub show_date: bool,
    pub show_weekday: bool,

    // Behaviour
    pub clock_opacity: f64,
    pub lock_position: bool,

    // Interface
    pub language: AppLanguage,

    // Histories
    pub recent_text_colors: Vec<RGBAColor>,
    pub recent_background_colors: Vec<RGBAColor>,
    pub recent_system_fonts: Vec<String>,
    pub saved_styles: Vec<SavedStyle>,
}

impl Default for ClockPreferences {
    fn default() -> Self {
        Self {
            preset_id: Some("mist".to_string()),
            active_style_id: None,
            text_color: RGBAColor::from_hex(0xF7F3EA, 1.0),
            font_family: ClockFontFamily::Rounded,
            custom_font_family: None,
            font_weight: ClockFontWeight::Semibold,
            font_size: 32.0,
            letter_spacing: 0.5,
            background_style: ClockBackgroundStyle::Glass,
            background_color: RGBAColor::from_hex(0x16181D, 1.0),
            background_opacity: 0.55,
            corner_radius: 16.0,
            drop_shadow: 0.22,
            glow: 0.0,
            use_24_hour: true,
            show_seconds: true,
            blink_colon: true,
            show_date: false,
            show_weekday: true,
            clock_opacity: 1.0,
            lock_position: false,
            language: AppLanguage::English,
            recent_text_colors: Vec::new(),
            recent_background_colors: Vec::new(),
            recent_system_fonts: Vec::new(),
            saved_styles: Vec::new(),
        }
    }
}

impl ClockPreferences {
    pub fn standard() -> Self {
        Self::default()
    }

    /// Clamps every numeric field into its supported range and drops stale ids.
    /// Font availability is checked by the caller through `normalize_with`.
    pub fn normalize(&mut self) {
        self.normalize_with(&|_| true);
    }

    pub fn normalize_with(&mut self, is_font_available: &dyn Fn(&str) -> bool) {
        self.font_size = self.font_size.clamp(ClockLimits::FONT_SIZE_MIN, ClockLimits::FONT_SIZE_MAX);
        self.letter_spacing = self
            .letter_spacing
            .clamp(ClockLimits::LETTER_SPACING_MIN, ClockLimits::LETTER_SPACING_MAX);
        self.background_opacity = self.background_opacity.clamp(0.0, 1.0);
        self.corner_radius = self.corner_radius.clamp(0.0, ClockLimits::CORNER_RADIUS_MAX);
        self.drop_shadow = self.drop_shadow.clamp(0.0, 1.0);
        self.glow = self.glow.clamp(0.0, 1.0);
        self.clock_opacity = self.clock_opacity.clamp(ClockLimits::CLOCK_OPACITY_MIN, 1.0);

        if let Some(custom) = self.custom_font_family.clone() {
            let trimmed = custom.trim();
            if trimmed.is_empty() || !is_font_available(trimmed) {
                self.custom_font_family = None;
            } else if trimmed != custom {
                self.custom_font_family = Some(trimmed.to_string());
            }
        }
        if self.custom_font_family.is_none() {
            self.font_weight = self.font_family.resolved_weight(self.font_weight);
        }

        self.recent_text_colors = sanitized_recents(&self.recent_text_colors);
        self.recent_background_colors = sanitized_recents(&self.recent_background_colors);
        self.recent_system_fonts = sanitized_recent_fonts(&self.recent_system_fonts);
        self.saved_styles = sanitized_saved_styles(&self.saved_styles, is_font_available);

        if let Some(id) = &self.preset_id {
            if ClockPreset::preset(id).is_none() {
                self.preset_id = None;
            }
        }
        if let Some(id) = &self.active_style_id {
            if !self.saved_styles.iter().any(|style| &style.id == id) {
                self.active_style_id = None;
            }
        }
        // A curated preset and a saved style are mutually exclusive selections.
        if self.preset_id.is_some() {
            self.active_style_id = None;
        }
    }

    pub fn uses_system_font(&self) -> bool {
        self.custom_font_family.is_some()
    }

    pub fn matches_appearance_of(&self, preset: &ClockPreset) -> bool {
        let mut probe = self.clone();
        preset.apply(&mut probe);
        probe == *self
    }
}

pub fn sanitized_saved_styles(
    styles: &[SavedStyle],
    is_font_available: &dyn Fn(&str) -> bool,
) -> Vec<SavedStyle> {
    let mut seen = std::collections::HashSet::new();
    let mut result: Vec<SavedStyle> = Vec::new();
    for style in styles.iter().rev() {
        let mut cleaned = style.clone();
        cleaned.normalize_with(is_font_available);
        if cleaned.id.is_empty() || cleaned.name.is_empty() || seen.contains(&cleaned.id) {
            continue;
        }
        seen.insert(cleaned.id.clone());
        result.push(cleaned);
        if result.len() >= ClockLimits::SAVED_STYLES {
            break;
        }
    }
    result.reverse();
    result
}

pub fn sanitized_recents(colors: &[RGBAColor]) -> Vec<RGBAColor> {
    let mut seen = std::collections::HashSet::new();
    let mut result: Vec<RGBAColor> = Vec::new();
    for color in colors.iter().rev() {
        let key = color.hex_string();
        if !seen.insert(key) {
            continue;
        }
        result.push(*color);
        if result.len() >= ClockLimits::RECENT_COLORS {
            break;
        }
    }
    result.reverse();
    result
}

pub fn sanitized_recent_fonts(fonts: &[String]) -> Vec<String> {
    let mut seen = std::collections::HashSet::new();
    let mut result: Vec<String> = Vec::new();
    for font in fonts.iter().rev() {
        let trimmed = font.trim().to_string();
        if trimmed.is_empty() || !seen.insert(trimmed.clone()) {
            continue;
        }
        result.push(trimmed);
        if result.len() >= ClockLimits::RECENT_FONTS {
            break;
        }
    }
    result.reverse();
    result
}
