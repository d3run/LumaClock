use serde::{Deserialize, Serialize};

/// The nine preset spots on a display, laid out as a 3 × 3 grid.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum ClockScreenAnchor {
    TopLeft,
    TopCenter,
    TopRight,
    MiddleLeft,
    Center,
    MiddleRight,
    BottomLeft,
    BottomCenter,
    BottomRight,
}

impl ClockScreenAnchor {
    pub const ALL: [Self; 9] = [
        Self::TopLeft,
        Self::TopCenter,
        Self::TopRight,
        Self::MiddleLeft,
        Self::Center,
        Self::MiddleRight,
        Self::BottomLeft,
        Self::BottomCenter,
        Self::BottomRight,
    ];

    /// 0 = top row, 1 = middle row, 2 = bottom row.
    pub fn row(self) -> u8 {
        match self {
            Self::TopLeft | Self::TopCenter | Self::TopRight => 0,
            Self::MiddleLeft | Self::Center | Self::MiddleRight => 1,
            Self::BottomLeft | Self::BottomCenter | Self::BottomRight => 2,
        }
    }

    /// 0 = left column, 1 = centre column, 2 = right column.
    pub fn column(self) -> u8 {
        match self {
            Self::TopLeft | Self::MiddleLeft | Self::BottomLeft => 0,
            Self::TopCenter | Self::Center | Self::BottomCenter => 1,
            Self::TopRight | Self::MiddleRight | Self::BottomRight => 2,
        }
    }

    pub fn from_row_column(row: u8, column: u8) -> Option<Self> {
        if row > 2 || column > 2 {
            return None;
        }
        Self::ALL
            .into_iter()
            .find(|anchor| anchor.row() == row && anchor.column() == column)
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::TopLeft => "topLeft",
            Self::TopCenter => "topCenter",
            Self::TopRight => "topRight",
            Self::MiddleLeft => "middleLeft",
            Self::Center => "center",
            Self::MiddleRight => "middleRight",
            Self::BottomLeft => "bottomLeft",
            Self::BottomCenter => "bottomCenter",
            Self::BottomRight => "bottomRight",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        Self::ALL.into_iter().find(|a| a.as_str() == value)
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Rect {
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

/// Pure geometry behind the nine preset positions. Coordinates use a top-left screen
/// origin (x right, y down), matching Tauri's window coordinates on every platform.
pub struct ClockPositionGeometry;

impl ClockPositionGeometry {
    /// Gap between an edge anchor and the usable screen edge.
    pub const DEFAULT_MARGIN: f64 = 26.0;

    /// Frame for `anchor` inside a work area (`area_x`, `area_y`, `area_width`,
    /// `area_height`). Edge anchors keep `margin` points from the relevant edges; the
    /// middle row and centre column are centred. The frame is clamped into the work
    /// area so an oversized clock stays reachable.
    pub fn frame(
        anchor: ClockScreenAnchor,
        width: f64,
        height: f64,
        area_x: f64,
        area_y: f64,
        area_width: f64,
        area_height: f64,
        margin: f64,
    ) -> Rect {
        let width = width.min(area_width);
        let height = height.min(area_height);

        let proposed_x = match anchor.column() {
            0 => area_x + margin,
            2 => area_x + area_width - width - margin,
            _ => area_x + (area_width - width) / 2.0,
        };
        let proposed_y = match anchor.row() {
            0 => area_y + margin,
            2 => area_y + area_height - height - margin,
            _ => area_y + (area_height - height) / 2.0,
        };

        let x = proposed_x.clamp(area_x, area_x + area_width - width);
        let y = proposed_y.clamp(area_y, area_y + area_height - height);
        Rect { x, y, width, height }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn anchors_map_to_rows_and_columns() {
        assert_eq!(ClockScreenAnchor::TopLeft.row(), 0);
        assert_eq!(ClockScreenAnchor::TopLeft.column(), 0);
        assert_eq!(ClockScreenAnchor::Center.row(), 1);
        assert_eq!(ClockScreenAnchor::Center.column(), 1);
        assert_eq!(ClockScreenAnchor::BottomRight.row(), 2);
        assert_eq!(ClockScreenAnchor::BottomRight.column(), 2);
        assert_eq!(
            ClockScreenAnchor::from_row_column(2, 1),
            Some(ClockScreenAnchor::BottomCenter)
        );
        assert_eq!(ClockScreenAnchor::from_row_column(3, 0), None);
    }

    #[test]
    fn frames_respect_margins_and_clamp() {
        let top_right = ClockPositionGeometry::frame(
            ClockScreenAnchor::TopRight,
            200.0,
            80.0,
            0.0,
            25.0,
            1440.0,
            875.0,
            26.0,
        );
        assert_eq!(top_right.x, 1440.0 - 200.0 - 26.0);
        assert_eq!(top_right.y, 25.0 + 26.0);

        let center = ClockPositionGeometry::frame(
            ClockScreenAnchor::Center,
            200.0,
            80.0,
            0.0,
            0.0,
            1000.0,
            600.0,
            26.0,
        );
        assert_eq!(center.x, 400.0);
        assert_eq!(center.y, 260.0);

        let oversized = ClockPositionGeometry::frame(
            ClockScreenAnchor::BottomRight,
            2000.0,
            900.0,
            0.0,
            0.0,
            1000.0,
            600.0,
            26.0,
        );
        assert_eq!((oversized.x, oversized.y), (0.0, 0.0));
        assert_eq!((oversized.width, oversized.height), (1000.0, 600.0));
    }
}
