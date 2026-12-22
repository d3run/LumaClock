use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum ClockFontWeight {
    Light,
    Regular,
    Medium,
    Semibold,
    Bold,
}

impl ClockFontWeight {
    pub const ALL: [ClockFontWeight; 5] = [
        Self::Light,
        Self::Regular,
        Self::Medium,
        Self::Semibold,
        Self::Bold,
    ];

    pub fn order(self) -> i32 {
        match self {
            Self::Light => 0,
            Self::Regular => 1,
            Self::Medium => 2,
            Self::Semibold => 3,
            Self::Bold => 4,
        }
    }

    /// CSS numeric font weight.
    pub fn css_weight(self) -> u16 {
        match self {
            Self::Light => 300,
            Self::Regular => 400,
            Self::Medium => 500,
            Self::Semibold => 600,
            Self::Bold => 700,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Light => "light",
            Self::Regular => "regular",
            Self::Medium => "medium",
            Self::Semibold => "semibold",
            Self::Bold => "bold",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "light" => Some(Self::Light),
            "regular" => Some(Self::Regular),
            "medium" => Some(Self::Medium),
            "semibold" => Some(Self::Semibold),
            "bold" => Some(Self::Bold),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum ClockFontFamily {
    Rounded,
    System,
    Mono,
    AvenirNext,
    DinAlternate,
    Futura,
    Georgia,
    Didot,
}

impl ClockFontFamily {
    pub const ALL: [ClockFontFamily; 8] = [
        Self::Rounded,
        Self::System,
        Self::Mono,
        Self::AvenirNext,
        Self::DinAlternate,
        Self::Futura,
        Self::Georgia,
        Self::Didot,
    ];

    pub fn available_weights(self) -> &'static [ClockFontWeight] {
        use ClockFontWeight::*;
        match self {
            Self::Rounded | Self::System | Self::Mono | Self::AvenirNext => {
                &[Light, Regular, Medium, Semibold, Bold]
            }
            Self::DinAlternate => &[Bold],
            Self::Futura => &[Medium, Bold],
            Self::Georgia | Self::Didot => &[Regular, Bold],
        }
    }

    pub fn is_single_weight(self) -> bool {
        self.available_weights().len() == 1
    }

    /// Picks the closest weight that the family actually ships with.
    pub fn resolved_weight(self, weight: ClockFontWeight) -> ClockFontWeight {
        let weights = self.available_weights();
        if weights.contains(&weight) {
            return weight;
        }
        weights
            .iter()
            .copied()
            .min_by_key(|candidate| (candidate.order() - weight.order()).abs())
            .unwrap_or(ClockFontWeight::Regular)
    }

    /// CSS font-family stack with cross-platform fallbacks.
    pub fn css_stack(self) -> &'static str {
        match self {
            Self::Rounded => {
                "ui-rounded, \"SF Pro Rounded\", \"Hiragino Maru Gothic ProN\", \"Nunito\", \"Segoe UI Variable Display\", \"Segoe UI\", system-ui, sans-serif"
            }
            Self::System => {
                "-apple-system, BlinkMacSystemFont, \"SF Pro Display\", \"Segoe UI Variable Display\", \"Segoe UI\", \"Inter\", \"Noto Sans\", Cantarell, system-ui, sans-serif"
            }
            Self::Mono => {
                "ui-monospace, \"SF Mono\", Menlo, Monaco, Consolas, \"Cascadia Mono\", \"DejaVu Sans Mono\", monospace"
            }
            Self::AvenirNext => {
                "\"Avenir Next\", \"Avenir\", \"Segoe UI Variable Display\", \"Segoe UI\", \"Nunito Sans\", \"Noto Sans\", sans-serif"
            }
            Self::DinAlternate => {
                "\"DIN Alternate\", \"Bahnschrift\", \"DIN Condensed\", \"Roboto Condensed\", \"Arial Narrow\", sans-serif"
            }
            Self::Futura => {
                "Futura, \"Century Gothic\", \"URW Gothic\", \"Jost\", \"Trebuchet MS\", sans-serif"
            }
            Self::Georgia => "Georgia, \"Noto Serif\", \"Times New Roman\", serif",
            Self::Didot => "Didot, \"Bodoni MT\", \"Bodoni 72\", \"Playfair Display\", \"Times New Roman\", serif",
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Rounded => "rounded",
            Self::System => "system",
            Self::Mono => "mono",
            Self::AvenirNext => "avenirNext",
            Self::DinAlternate => "dinAlternate",
            Self::Futura => "futura",
            Self::Georgia => "georgia",
            Self::Didot => "didot",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        Self::ALL.iter().copied().find(|f| f.as_str() == value)
    }
}
