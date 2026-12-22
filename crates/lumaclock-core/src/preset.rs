use crate::color::RGBAColor;
use crate::font::{ClockFontFamily, ClockFontWeight};
use crate::preferences::{ClockBackgroundStyle, ClockPreferences};

/// A curated appearance preset. Presets only touch appearance fields; time format,
/// visibility, behaviour and language settings stay exactly as the user left them.
#[derive(Debug, Clone, PartialEq)]
pub struct ClockPreset {
    pub id: &'static str,
    pub template: ClockPreferences,
}

impl ClockPreset {
    pub fn uses_light_backdrop(&self) -> bool {
        self.template.text_color.is_dark()
    }

    pub fn apply(&self, preferences: &mut ClockPreferences) {
        preferences.preset_id = Some(self.id.to_string());
        preferences.active_style_id = None;
        preferences.text_color = self.template.text_color;
        preferences.font_family = self.template.font_family;
        preferences.custom_font_family = None;
        preferences.font_weight = self.template.font_weight;
        preferences.font_size = self.template.font_size;
        preferences.letter_spacing = self.template.letter_spacing;
        preferences.background_style = self.template.background_style;
        preferences.background_color = self.template.background_color;
        preferences.background_opacity = self.template.background_opacity;
        preferences.corner_radius = self.template.corner_radius;
        preferences.drop_shadow = self.template.drop_shadow;
        preferences.glow = self.template.glow;
        preferences.normalize();
    }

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

    pub fn all() -> Vec<ClockPreset> {
        vec![
            Self::make(
                "mist",
                make(
                    0xF7F3EA,
                    ClockFontFamily::Rounded,
                    ClockFontWeight::Semibold,
                    32.0,
                    0.5,
                    ClockBackgroundStyle::Glass,
                    0x16181D,
                    0.55,
                    16.0,
                    0.22,
                    0.0,
                ),
            ),
            Self::make(
                "minimal",
                make(
                    0xFFFFFF,
                    ClockFontFamily::Rounded,
                    ClockFontWeight::Medium,
                    32.0,
                    1.0,
                    ClockBackgroundStyle::Transparent,
                    0x16181D,
                    0.55,
                    16.0,
                    0.32,
                    0.0,
                ),
            ),
            Self::make(
                "amber",
                make(
                    0xFFD38A,
                    ClockFontFamily::AvenirNext,
                    ClockFontWeight::Semibold,
                    32.0,
                    0.6,
                    ClockBackgroundStyle::Transparent,
                    0x16181D,
                    0.55,
                    16.0,
                    0.25,
                    0.18,
                ),
            ),
            Self::make(
                "neon",
                make(
                    0x63F5C9,
                    ClockFontFamily::Rounded,
                    ClockFontWeight::Bold,
                    32.0,
                    1.2,
                    ClockBackgroundStyle::Transparent,
                    0x0B1416,
                    0.55,
                    16.0,
                    0.0,
                    0.75,
                ),
            ),
            Self::make(
                "paper",
                make(
                    0xF4E7D3,
                    ClockFontFamily::Georgia,
                    ClockFontWeight::Regular,
                    33.0,
                    0.2,
                    ClockBackgroundStyle::Solid,
                    0x241F1B,
                    0.94,
                    10.0,
                    0.18,
                    0.0,
                ),
            ),
            Self::make(
                "ink",
                make(
                    0x15161A,
                    ClockFontFamily::DinAlternate,
                    ClockFontWeight::Bold,
                    32.0,
                    1.0,
                    ClockBackgroundStyle::Transparent,
                    0xFFFFFF,
                    0.6,
                    16.0,
                    0.0,
                    0.0,
                ),
            ),
        ]
    }

    pub fn preset(id: &str) -> Option<ClockPreset> {
        Self::all().into_iter().find(|preset| preset.id == id)
    }

    fn make(id: &'static str, template: ClockPreferences) -> Self {
        Self { id, template }
    }
}

#[allow(clippy::too_many_arguments)]
fn make(
    text_color: u32,
    family: ClockFontFamily,
    weight: ClockFontWeight,
    font_size: f64,
    tracking: f64,
    background: ClockBackgroundStyle,
    background_color: u32,
    background_opacity: f64,
    corner_radius: f64,
    drop_shadow: f64,
    glow: f64,
) -> ClockPreferences {
    let mut preferences = ClockPreferences::standard();
    preferences.preset_id = None;
    preferences.text_color = RGBAColor::from_hex(text_color, 1.0);
    preferences.font_family = family;
    preferences.font_weight = weight;
    preferences.font_size = font_size;
    preferences.letter_spacing = tracking;
    preferences.background_style = background;
    preferences.background_color = RGBAColor::from_hex(background_color, 1.0);
    preferences.background_opacity = background_opacity;
    preferences.corner_radius = corner_radius;
    preferences.drop_shadow = drop_shadow;
    preferences.glow = glow;
    preferences
}
