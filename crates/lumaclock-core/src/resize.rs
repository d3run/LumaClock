use crate::preferences::ClockLimits;

/// The eight invisible grab zones around the borderless clock window.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum ClockResizeEdge {
    Top,
    Bottom,
    Left,
    Right,
    TopLeft,
    TopRight,
    BottomLeft,
    BottomRight,
}

impl ClockResizeEdge {
    pub const ALL: [Self; 8] = [
        Self::Top,
        Self::Bottom,
        Self::Left,
        Self::Right,
        Self::TopLeft,
        Self::TopRight,
        Self::BottomLeft,
        Self::BottomRight,
    ];

    /// +1 when dragging right grows the window, -1 when dragging left grows it.
    pub fn horizontal_sign(self) -> f64 {
        match self {
            Self::Right | Self::TopRight | Self::BottomRight => 1.0,
            Self::Left | Self::TopLeft | Self::BottomLeft => -1.0,
            _ => 0.0,
        }
    }

    /// +1 when dragging down grows the window, -1 when dragging up grows it.
    /// Coordinates use a top-left origin (x right, y down).
    pub fn vertical_sign(self) -> f64 {
        match self {
            Self::Bottom | Self::BottomLeft | Self::BottomRight => 1.0,
            Self::Top | Self::TopLeft | Self::TopRight => -1.0,
            _ => 0.0,
        }
    }

    pub fn is_corner(self) -> bool {
        matches!(self, Self::TopLeft | Self::TopRight | Self::BottomLeft | Self::BottomRight)
    }
}

/// Pure geometry behind edge-drag resizing. Every dimension of the clock scales with
/// its font size, so dragging any edge simply scales the window around its opposite
/// anchor.
pub struct ClockResizeGeometry;

impl ClockResizeGeometry {
    pub fn scale(edge: ClockResizeEdge, delta_width: f64, delta_height: f64, initial_width: f64, initial_height: f64) -> f64 {
        let width = initial_width.max(1.0);
        let height = initial_height.max(1.0);
        let horizontal = (width + edge.horizontal_sign() * delta_width) / width;
        let vertical = (height + edge.vertical_sign() * delta_height) / height;
        if edge.horizontal_sign() != 0.0 && edge.vertical_sign() != 0.0 {
            (horizontal + vertical) / 2.0
        } else if edge.horizontal_sign() != 0.0 {
            horizontal
        } else if edge.vertical_sign() != 0.0 {
            vertical
        } else {
            1.0
        }
    }

    pub fn target_font_size(
        initial_font_size: f64,
        edge: ClockResizeEdge,
        delta_width: f64,
        delta_height: f64,
        initial_width: f64,
        initial_height: f64,
    ) -> f64 {
        let factor = Self::scale(edge, delta_width, delta_height, initial_width, initial_height);
        (initial_font_size * factor).clamp(ClockLimits::FONT_SIZE_MIN, ClockLimits::FONT_SIZE_MAX)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn edge_drag_scales_font_size() {
        let size = ClockResizeGeometry::target_font_size(32.0, ClockResizeEdge::Right, 110.0, 0.0, 220.0, 80.0);
        assert!((size - 48.0).abs() < 0.001);
        let size = ClockResizeGeometry::target_font_size(32.0, ClockResizeEdge::Left, 110.0, 0.0, 220.0, 80.0);
        assert!((size - 16.0).abs() < 0.001);
        let clamped = ClockResizeGeometry::target_font_size(160.0, ClockResizeEdge::Bottom, 0.0, 500.0, 220.0, 80.0);
        assert_eq!(clamped, ClockLimits::FONT_SIZE_MAX);
        let corner = ClockResizeGeometry::target_font_size(32.0, ClockResizeEdge::BottomRight, 110.0, 40.0, 220.0, 80.0);
        assert!((corner - 48.0).abs() < 0.001);
    }
}
