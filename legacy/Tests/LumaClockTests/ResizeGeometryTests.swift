import XCTest
@testable import LumaClockKit

final class ResizeGeometryTests: XCTestCase {
    private let initialFrame = CGRect(x: 400, y: 300, width: 200, height: 80)

    func testRightEdgeDragScalesAroundLeftCenterAnchor() {
        let target = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .right,
            delta: CGSize(width: 50, height: 0),
            initialSize: initialFrame.size
        )
        XCTAssertEqual(target, 32 * 250 / 200, accuracy: 0.0001)

        let frame = ClockResizeGeometry.proportionalFrame(initialFrame: initialFrame, initialFontSize: 32, targetFontSize: target, edge: .right)
        XCTAssertEqual(frame.minX, initialFrame.minX, accuracy: 0.0001)
        XCTAssertEqual(frame.midY, initialFrame.midY, accuracy: 0.0001)
        XCTAssertEqual(frame.width, 250, accuracy: 0.0001)
        XCTAssertEqual(frame.height, 100, accuracy: 0.0001)
    }

    func testLeftEdgeDragKeepsRightEdgePinned() {
        let target = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .left,
            delta: CGSize(width: -40, height: 0),
            initialSize: initialFrame.size
        )
        let frame = ClockResizeGeometry.proportionalFrame(initialFrame: initialFrame, initialFontSize: 32, targetFontSize: target, edge: .left)
        XCTAssertEqual(frame.maxX, initialFrame.maxX, accuracy: 0.0001)
        XCTAssertEqual(frame.midY, initialFrame.midY, accuracy: 0.0001)
        XCTAssertGreaterThan(frame.width, initialFrame.width)
    }

    func testTopEdgeDragKeepsBottomEdgePinned() {
        let target = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .top,
            delta: CGSize(width: 0, height: 20),
            initialSize: initialFrame.size
        )
        let frame = ClockResizeGeometry.proportionalFrame(initialFrame: initialFrame, initialFontSize: 32, targetFontSize: target, edge: .top)
        XCTAssertEqual(frame.minY, initialFrame.minY, accuracy: 0.0001)
        XCTAssertEqual(frame.midX, initialFrame.midX, accuracy: 0.0001)
        XCTAssertEqual(target, 40, accuracy: 0.0001)
    }

    func testBottomEdgeDragKeepsTopEdgePinned() {
        let target = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .bottom,
            delta: CGSize(width: 0, height: -20),
            initialSize: initialFrame.size
        )
        let frame = ClockResizeGeometry.proportionalFrame(initialFrame: initialFrame, initialFontSize: 32, targetFontSize: target, edge: .bottom)
        XCTAssertEqual(frame.maxY, initialFrame.maxY, accuracy: 0.0001)
        XCTAssertEqual(frame.midX, initialFrame.midX, accuracy: 0.0001)
        XCTAssertEqual(target, 40, accuracy: 0.0001)
    }

    func testCornerDragsPinOppositeCorner() {
        let topLeftTarget = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .topLeft,
            delta: CGSize(width: -20, height: 10),
            initialSize: initialFrame.size
        )
        let topLeftFrame = ClockResizeGeometry.proportionalFrame(initialFrame: initialFrame, initialFontSize: 32, targetFontSize: topLeftTarget, edge: .topLeft)
        XCTAssertEqual(topLeftFrame.maxX, initialFrame.maxX, accuracy: 0.0001)
        XCTAssertEqual(topLeftFrame.minY, initialFrame.minY, accuracy: 0.0001)

        let bottomRightTarget = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .bottomRight,
            delta: CGSize(width: 20, height: -10),
            initialSize: initialFrame.size
        )
        let bottomRightFrame = ClockResizeGeometry.proportionalFrame(initialFrame: initialFrame, initialFontSize: 32, targetFontSize: bottomRightTarget, edge: .bottomRight)
        XCTAssertEqual(bottomRightFrame.minX, initialFrame.minX, accuracy: 0.0001)
        XCTAssertEqual(bottomRightFrame.maxY, initialFrame.maxY, accuracy: 0.0001)
    }

    func testFontSizeClampsAtBothLimits() {
        let minimum = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .right,
            delta: CGSize(width: -10_000, height: 0),
            initialSize: initialFrame.size
        )
        XCTAssertEqual(minimum, ClockLimits.fontSize.lowerBound)

        let maximum = ClockResizeGeometry.targetFontSize(
            initialFontSize: 32,
            edge: .right,
            delta: CGSize(width: 10_000, height: 0),
            initialSize: initialFrame.size
        )
        XCTAssertEqual(maximum, ClockLimits.fontSize.upperBound)
    }

    func testCornerScaleAveragesBothAxes() {
        let scale = ClockResizeGeometry.scale(
            for: .bottomRight,
            delta: CGSize(width: 20, height: -8),
            initialSize: CGSize(width: 200, height: 80)
        )
        // Horizontal: 220/200 = 1.1, vertical: (80 + 8)/80 = 1.1.
        XCTAssertEqual(scale, 1.1, accuracy: 0.0001)
    }

    func testAllEdgesProduceMonotonicScaling() {
        for edge in ClockResizeEdge.allCases {
            let growX = edge.horizontalSign * 20
            let growY = edge.verticalSign * 20
            let grow = ClockResizeGeometry.scale(for: edge, delta: CGSize(width: growX, height: growY), initialSize: initialFrame.size)
            XCTAssertGreaterThan(grow, 1, "\(edge) should grow when dragged outwards")

            let shrinkX = -edge.horizontalSign * 20
            let shrinkY = -edge.verticalSign * 20
            let shrink = ClockResizeGeometry.scale(for: edge, delta: CGSize(width: shrinkX, height: shrinkY), initialSize: initialFrame.size)
            XCTAssertLessThan(shrink, 1, "\(edge) should shrink when dragged inwards")
        }
    }
}
