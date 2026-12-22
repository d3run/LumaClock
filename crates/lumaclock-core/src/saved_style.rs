use crate::color::RGBAColor;
use crate::font::{ClockFontFamily, ClockFontWeight};
use crate::preferences::{ClockBackgroundStyle, ClockLimits, ClockPreferences};
use serde::{Deserialize, Serialize};

/// Where the clock sat when a style was saved. Optional on `SavedStyle` so older
/// payloads still decode.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct SavedStylePosition {
    pub x: f64,
    pub y: f64,
}

impl SavedStylePosition {
    pub fn new(x: f64, y: f64) -> Self {
        Self { x, y }
    }
}

/// A user-saved snapshot of the current look: colors, typeface, size, background,
/// light/shadow settings and — optionally — the clock's on-screen position.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default, rename_all = "camelCase")]
pub struct SavedStyle {
    pub id: String,
    pub name: String,
    pub text_color: RGBAColor,
    pub font_family: ClockFontFamily,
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
    pub position: Option<SavedStylePosition>,
}

impl Default for SavedStyle {
    fn default() -> Self {
        let preferences = ClockPreferences::standard();
        Self {
            id: String::new(),
            name: String::new(),
            text_color: preferences.text_color,
            font_family: preferences.font_family,
            custom_font_family: None,
            font_weight: preferences.font_weight,
            font_size: preferences.font_size,
            letter_spacing: preferences.letter_spacing,
            background_style: preferences.background_style,
            background_color: preferences.background_color,
            background_opacity: preferences.background_opacity,
            corner_radius: preferences.corner_radius,
            drop_shadow: preferences.drop_shadow,
            glow: preferences.glow,
            position: None,
        }
    }
}

impl SavedStyle {
    pub fn new(name: &str, preferences: &ClockPreferences, position: Option<SavedStylePosition>) -> Self {
        Self {
            id: uuid::Uuid::new_v4().to_string(),
            name: name.to_string(),
            text_color: preferences.text_color,
            font_family: preferences.font_family,
            custom_font_family: preferences.custom_font_family.clone(),
            font_weight: preferences.font_weight,
            font_size: preferences.font_size,
            letter_spacing: preferences.letter_spacing,
            background_style: preferences.background_style,
            background_color: preferences.background_color,
            background_opacity: preferences.background_opacity,
            corner_radius: preferences.corner_radius,
            drop_shadow: preferences.drop_shadow,
            glow: preferences.glow,
            position,
        }
    }

    pub fn with_id(
        id: &str,
        name: &str,
        preferences: &ClockPreferences,
        position: Option<SavedStylePosition>,
    ) -> Self {
        let mut style = Self::new(name, preferences, position);
        style.id = id.to_string();
        style
    }

    pub fn uses_light_backdrop(&self) -> bool {
        self.text_color.is_dark()
    }

    pub fn normalize(&mut self) {
        self.normalize_with(&|_| true);
    }

    /// Clamps numeric fields into their supported ranges, trims the name and drops a
    /// system font that is no longer installed.
    pub fn normalize_with(&mut self, is_font_available: &dyn Fn(&str) -> bool) {
        self.name = self.name.trim().to_string();
        self.font_size = self.font_size.clamp(ClockLimits::FONT_SIZE_MIN, ClockLimits::FONT_SIZE_MAX);
        self.letter_spacing = self
            .letter_spacing
            .clamp(ClockLimits::LETTER_SPACING_MIN, ClockLimits::LETTER_SPACING_MAX);
        self.background_opacity = self.background_opacity.clamp(0.0, 1.0);
        self.corner_radius = self.corner_radius.clamp(0.0, ClockLimits::CORNER_RADIUS_MAX);
        self.drop_shadow = self.drop_shadow.clamp(0.0, 1.0);
        self.glow = self.glow.clamp(0.0, 1.0);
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
    }

    /// Copies the saved look onto live preferences without touching timing, behaviour
    /// or language settings. The saved style becomes the active look.
    pub fn apply(&self, preferences: &mut ClockPreferences) {
        preferences.preset_id = None;
        preferences.active_style_id = Some(self.id.clone());
        preferences.text_color = self.text_color;
        preferences.font_family = self.font_family;
        preferences.custom_font_family = self.custom_font_family.clone();
        preferences.font_weight = self.font_weight;
        preferences.font_size = self.font_size;
        preferences.letter_spacing = self.letter_spacing;
        preferences.background_style = self.background_style;
        preferences.background_color = self.background_color;
        preferences.background_opacity = self.background_opacity;
        preferences.corner_radius = self.corner_radius;
        preferences.drop_shadow = self.drop_shadow;
        preferences.glow = self.glow;
        preferences.normalize();
    }

    /// Appearance-only template used to render the miniature preview card.
    pub fn sample_preferences(&self) -> ClockPreferences {
        let mut preferences = ClockPreferences::standard();
        self.apply(&mut preferences);
        preferences.use_24_hour = true;
        preferences.show_seconds = true;
        preferences.blink_colon = false;
        preferences.show_date = false;
        preferences.show_weekday = false;
        preferences.clock_opacity = 1.0;
        preferences.lock_position = false;
        preferences
    }

    /// True when every appearance field of the given preferences matches this style,
    /// regardless of which preset or style is currently selected.
    pub fn matches_appearance_of(&self, preferences: &ClockPreferences) -> bool {
        let mut probe = preferences.clone();
        self.apply(&mut probe);
        probe.preset_id = preferences.preset_id.clone();
        probe.active_style_id = preferences.active_style_id.clone();
        probe == *preferences
    }
}
