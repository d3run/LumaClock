import CoreGraphics
import Foundation

/// The nine preset spots on a display, laid out as a 3 × 3 grid: the four corners,
/// the four edge midpoints and the centre.
public enum ClockScreenAnchor: String, CaseIterable, Identifiable, Sendable {
    case topLeft
    case topCenter
    case topRight
    case middleLeft
    case center
    case middleRight
    case bottomLeft
    case bottomCenter
    case bottomRight

    public var id: String { rawValue }

    /// 0 = top row, 1 = middle row, 2 = bottom row. Screen coordinates grow upward,
    /// so the top row sits at the largest y values.
    public var row: Int {
        switch self {
        case .topLeft, .topCenter, .topRight: return 0
        case .middleLeft, .center, .middleRight: return 1
        case .bottomLeft, .bottomCenter, .bottomRight: return 2
        }
    }

    /// 0 = left column, 1 = centre column, 2 = right column.
    public var column: Int {
        switch self {
        case .topLeft, .middleLeft, .bottomLeft: return 0
        case .topCenter, .center, .bottomCenter: return 1
        case .topRight, .middleRight, .bottomRight: return 2
        }
    }

    public init?(row: Int, column: Int) {
        guard (0...2).contains(row), (0...2).contains(column) else { return nil }
        guard let match = ClockScreenAnchor.allCases.first(where: { $0.row == row && $0.column == column }) else { return nil }
        self = match
    }
}

/// Pure geometry behind the nine preset positions. Coordinates follow AppKit's screen
/// space (origin bottom-left, +y up). `visibleFrame` already excludes the menu bar and
/// Dock, so edge anchors sit inside the usable area on every display.
public enum ClockPositionGeometry {
    /// Gap between an edge anchor and the usable screen edge. Matches the historical
    /// top-right default so `lumaclock://reset-position` lands exactly where it used to.
    public static let defaultMargin: CGFloat = 26

    /// Frame for `anchor` on a display whose usable area is `visibleFrame`.
    ///
    /// Edge anchors keep `margin` points from the relevant edges; the middle row and
    /// centre column are centred exactly. The frame is clamped into the visible area,
    /// so a clock larger than the display stays reachable instead of hanging off-screen.
    public static func frame(
        for anchor: ClockScreenAnchor,
        size: CGSize,
        in visibleFrame: CGRect,
        margin: CGFloat = defaultMargin
    ) -> CGRect {
        let width = min(size.width, visibleFrame.width)
        let height = min(size.height, visibleFrame.height)

        let proposedX: CGFloat
        switch anchor.column {
        case 0: proposedX = visibleFrame.minX + margin
        case 2: proposedX = visibleFrame.maxX - width - margin
        default: proposedX = visibleFrame.midX - width / 2
        }

        let proposedY: CGFloat
        switch anchor.row {
        case 0: proposedY = visibleFrame.maxY - height - margin
        case 2: proposedY = visibleFrame.minY + margin
        default: proposedY = visibleFrame.midY - height / 2
        }

        let x = min(max(proposedX, visibleFrame.minX), visibleFrame.maxX - width)
        let y = min(max(proposedY, visibleFrame.minY), visibleFrame.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
