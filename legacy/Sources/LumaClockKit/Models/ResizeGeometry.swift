import CoreGraphics
import Foundation

/// The eight invisible grab zones around the borderless clock panel.
public enum ClockResizeEdge: String, CaseIterable, Sendable {
    case top
    case bottom
    case left
    case right
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    /// +1 when dragging right grows the window, -1 when dragging left grows it.
    public var horizontalSign: CGFloat {
        switch self {
        case .right, .topRight, .bottomRight: return 1
        case .left, .topLeft, .bottomLeft: return -1
        default: return 0
        }
    }

    /// +1 when dragging up grows the window, -1 when dragging down grows it.
    /// Coordinates follow AppKit's screen space (origin bottom-left, +y is up).
    public var verticalSign: CGFloat {
        switch self {
        case .top, .topLeft, .topRight: return 1
        case .bottom, .bottomLeft, .bottomRight: return -1
        default: return 0
        }
    }

    public var isCorner: Bool {
        switch self {
        case .topLeft, .topRight, .bottomLeft, .bottomRight: return true
        default: return false
        }
    }

    /// Fraction of the initial frame that stays pinned while resizing.
    /// fx: 0 pins the left edge, 1 pins the right edge, 0.5 pins the horizontal centre.
    /// fy: 0 pins the bottom edge, 1 pins the top edge, 0.5 pins the vertical centre.
    public var anchorFraction: CGPoint {
        switch self {
        case .left: return CGPoint(x: 1, y: 0.5)
        case .right: return CGPoint(x: 0, y: 0.5)
        case .top: return CGPoint(x: 0.5, y: 0)
        case .bottom: return CGPoint(x: 0.5, y: 1)
        case .topLeft: return CGPoint(x: 1, y: 0)
        case .topRight: return CGPoint(x: 0, y: 0)
        case .bottomLeft: return CGPoint(x: 1, y: 1)
        case .bottomRight: return CGPoint(x: 0, y: 1)
        }
    }
}

/// Pure geometry behind edge-drag resizing. Every dimension of the clock scales with
/// its font size, so dragging any edge simply scales the panel around its opposite anchor.
public enum ClockResizeGeometry {
    public static func scale(for edge: ClockResizeEdge, delta: CGSize, initialSize: CGSize) -> CGFloat {
        let width = max(initialSize.width, 1)
        let height = max(initialSize.height, 1)
        let horizontal = (width + edge.horizontalSign * delta.width) / width
        let vertical = (height + edge.verticalSign * delta.height) / height

        if edge.horizontalSign != 0 && edge.verticalSign != 0 {
            return (horizontal + vertical) / 2
        }
        if edge.horizontalSign != 0 { return horizontal }
        if edge.verticalSign != 0 { return vertical }
        return 1
    }

    public static func targetFontSize(
        initialFontSize: Double,
        edge: ClockResizeEdge,
        delta: CGSize,
        initialSize: CGSize,
        limits: ClosedRange<Double> = ClockLimits.fontSize
    ) -> Double {
        let factor = Double(scale(for: edge, delta: delta, initialSize: initialSize))
        return (initialFontSize * factor).clamped(to: limits)
    }

    /// Returns the frame after resizing `initialFrame` to `newSize` while keeping the
    /// edge or corner opposite to `edge` pinned in place.
    public static func resizedFrame(initialFrame: CGRect, newSize: CGSize, edge: ClockResizeEdge) -> CGRect {
        let fraction = edge.anchorFraction
        let anchorX = initialFrame.minX + fraction.x * initialFrame.width
        let anchorY = initialFrame.minY + fraction.y * initialFrame.height
        return CGRect(
            x: anchorX - fraction.x * newSize.width,
            y: anchorY - fraction.y * newSize.height,
            width: newSize.width,
            height: newSize.height
        )
    }

    public static func proportionalFrame(
        initialFrame: CGRect,
        initialFontSize: Double,
        targetFontSize: Double,
        edge: ClockResizeEdge
    ) -> CGRect {
        guard initialFontSize > 0 else { return initialFrame }
        let factor = CGFloat(targetFontSize / initialFontSize)
        let newSize = CGSize(width: initialFrame.width * factor, height: initialFrame.height * factor)
        return resizedFrame(initialFrame: initialFrame, newSize: newSize, edge: edge)
    }
}
