use serde::{Deserialize, Serialize};

/// A small sRGB color value used for every user-customisable color.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct RGBAColor {
    pub red: f64,
    pub green: f64,
    pub blue: f64,
    pub alpha: f64,
}

impl RGBAColor {
    pub fn new(red: f64, green: f64, blue: f64, alpha: f64) -> Self {
        Self {
            red: red.clamp(0.0, 1.0),
            green: green.clamp(0.0, 1.0),
            blue: blue.clamp(0.0, 1.0),
            alpha: alpha.clamp(0.0, 1.0),
        }
    }

    pub fn from_hex(hex: u32, alpha: f64) -> Self {
        Self::new(
            f64::from((hex >> 16) & 0xFF) / 255.0,
            f64::from((hex >> 8) & 0xFF) / 255.0,
            f64::from(hex & 0xFF) / 255.0,
            alpha,
        )
    }

    pub fn from_hex_string(hex: &str) -> Option<Self> {
        let value = hex.trim().trim_start_matches('#');
        if value.len() != 6 || !value.chars().all(|c| c.is_ascii_hexdigit()) {
            return None;
        }
        u32::from_str_radix(value, 16).ok().map(|n| Self::from_hex(n, 1.0))
    }

    pub fn hex_string(&self) -> String {
        format!(
            "#{:02X}{:02X}{:02X}",
            (self.red * 255.0).round() as i64,
            (self.green * 255.0).round() as i64,
            (self.blue * 255.0).round() as i64
        )
    }

    /// Relative luminance (WCAG) in 0...1.
    pub fn luminance(&self) -> f64 {
        fn linear(channel: f64) -> f64 {
            if channel <= 0.04045 {
                channel / 12.92
            } else {
                ((channel + 0.055) / 1.055).powf(2.4)
            }
        }
        0.2126 * linear(self.red) + 0.7152 * linear(self.green) + 0.0722 * linear(self.blue)
    }

    /// True for colors that read as "ink" and need a light backdrop behind them.
    pub fn is_dark(&self) -> bool {
        self.luminance() < 0.42
    }

    pub fn with_alpha(&self, alpha: f64) -> Self {
        Self::new(self.red, self.green, self.blue, alpha)
    }

    pub fn mixed(&self, other: &Self, amount: f64) -> Self {
        let t = amount.clamp(0.0, 1.0);
        Self::new(
            self.red + (other.red - self.red) * t,
            self.green + (other.green - self.green) * t,
            self.blue + (other.blue - self.blue) * t,
            self.alpha + (other.alpha - self.alpha) * t,
        )
    }

    /// CSS `rgba(...)` string, handy for the frontend previews.
    pub fn css(&self) -> String {
        format!(
            "rgba({}, {}, {}, {:.3})",
            (self.red * 255.0).round() as i64,
            (self.green * 255.0).round() as i64,
            (self.blue * 255.0).round() as i64,
            self.alpha
        )
    }
}

impl Default for RGBAColor {
    fn default() -> Self {
        Self::from_hex(0xFFFFFF, 1.0)
    }
}

/// Parses the text typed into the custom color editor.
pub struct RGBInput;

impl RGBInput {
    /// A single channel value in 0...255, ignoring surrounding whitespace.
    pub fn channel(text: &str) -> Option<u8> {
        let value: i32 = text.trim().parse().ok()?;
        if (0..=255).contains(&value) {
            Some(value as u8)
        } else {
            None
        }
    }

    /// Builds a color from three 0...255 channel strings.
    pub fn color(red: &str, green: &str, blue: &str) -> Option<RGBAColor> {
        let r = Self::channel(red)?;
        let g = Self::channel(green)?;
        let b = Self::channel(blue)?;
        Some(RGBAColor::new(
            f64::from(r) / 255.0,
            f64::from(g) / 255.0,
            f64::from(b) / 255.0,
            1.0,
        ))
    }

    /// Builds a color from `#RRGGBB`, `RRGGBB` or `#RGB` style hex text.
    pub fn color_hex(hex: &str) -> Option<RGBAColor> {
        let value = hex.trim().trim_start_matches('#');
        if value.len() == 3 {
            let expanded: String = value.chars().flat_map(|c| [c, c]).collect();
            return RGBAColor::from_hex_string(&expanded);
        }
        RGBAColor::from_hex_string(value)
    }

    /// Strict 6-digit hex, used while the user is still typing.
    pub fn exact_color_hex(hex: &str) -> Option<RGBAColor> {
        let value = hex.trim().trim_start_matches('#');
        if value.len() != 6 {
            return None;
        }
        RGBAColor::from_hex_string(value)
    }
}
