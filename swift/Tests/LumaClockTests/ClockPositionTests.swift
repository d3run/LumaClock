import XCTest
@testable import LumaClockKit

final class ClockPositionTests: XCTestCase {
    private let size = CGSize(width: 220, height: 80)
    private let primaryVisible = CGRect(x: 0, y: 0, width: 1440, height: 875)

    func testNineAnchorsLandInExpectedZones() {
        func frame(_ anchor: ClockScreenAnchor) -> CGRect {
            ClockPositionGeometry.frame(for: anchor, size: size, in: primaryVisible)
        }

        // Top row: 26pt from the top edge.
        XCTAssertEqual(frame(.topLeft).origin.x, 26, accuracy: 0.001)
        XCTAssertEqual(frame(.topLeft).origin.y, 875 - 80 - 26, accuracy: 0.001)
        XCTAssertEqual(frame(.topCenter).origin.x, 720 - 110, accuracy: 0.001)
        XCTAssertEqual(frame(.topCenter).origin.y, 875 - 80 - 26, accuracy: 0.001)
        XCTAssertEqual(frame(.topRight).origin.x, 1440 - 220 - 26, accuracy: 0.001)
        XCTAssertEqual(frame(.topRight).origin.y, 875 - 80 - 26, accuracy: 0.001)

        // Middle row: vertically centred, edge columns keep the 26pt side margin.
        XCTAssertEqual(frame(.middleLeft).origin.x, 26, accuracy: 0.001)
        XCTAssertEqual(frame(.middleLeft).origin.y, 875 / 2 - 40, accuracy: 0.001)
        XCTAssertEqual(frame(.center).origin.x, 720 - 110, accuracy: 0.001)
        XCTAssertEqual(frame(.center).origin.y, 875 / 2 - 40, accuracy: 0.001)
        XCTAssertEqual(frame(.middleRight).origin.x, 1440 - 220 - 26, accuracy: 0.001)
        XCTAssertEqual(frame(.middleRight).origin.y, 875 / 2 - 40, accuracy: 0.001)

        // Bottom row: 26pt above the bottom of the visible area.
        XCTAssertEqual(frame(.bottomLeft).origin.x, 26, accuracy: 0.001)
        XCTAssertEqual(frame(.bottomLeft).origin.y, 26, accuracy: 0.001)
        XCTAssertEqual(frame(.bottomCenter).origin.x, 720 - 110, accuracy: 0.001)
        XCTAssertEqual(frame(.bottomCenter).origin.y, 26, accuracy: 0.001)
        XCTAssertEqual(frame(.bottomRight).origin.x, 1440 - 220 - 26, accuracy: 0.001)
        XCTAssertEqual(frame(.bottomRight).origin.y, 26, accuracy: 0.001)
    }

    func testAllNineFramesAreDistinctAndInsideVisibleFrame() {
        let frames = ClockScreenAnchor.allCases.map {
            ClockPositionGeometry.frame(for: $0, size: size, in: primaryVisible)
        }
        XCTAssertEqual(frames.count, 9)
        XCTAssertEqual(Set(frames.map { "\($0.origin.x),\($0.origin.y)" }).count, 9)
        for frame in frames {
            XCTAssertTrue(primaryVisible.contains(frame), "frame \(frame) escapes \(primaryVisible)")
            XCTAssertEqual(frame.size, size)
        }
    }

    func testSecondaryDisplayAnchorsAreRelativeToThatDisplay() {
        // A second display to the left of the primary one: negative x origin and a
        // visible area that starts above the Dock.
        let secondary = CGRect(x: -1920, y: 100, width: 1920, height: 1040)
        let clock = CGSize(width: 240, height: 90)
        let topLeft = ClockPositionGeometry.frame(for: .topLeft, size: clock, in: secondary)
        XCTAssertEqual(topLeft.origin.x, -1920 + 26, accuracy: 0.001)
        XCTAssertEqual(topLeft.origin.y, 100 + 1040 - 90 - 26, accuracy: 0.001)

        let bottomRight = ClockPositionGeometry.frame(for: .bottomRight, size: clock, in: secondary)
        XCTAssertEqual(bottomRight.maxX, secondary.maxX - 26, accuracy: 0.001)
        XCTAssertEqual(bottomRight.origin.y, 100 + 26, accuracy: 0.001)

        let center = ClockPositionGeometry.frame(for: .center, size: clock, in: secondary)
        XCTAssertEqual(center.midX, secondary.midX, accuracy: 0.001)
        XCTAssertEqual(center.midY, secondary.midY, accuracy: 0.001)
    }

    func testMiddleAnchorsAreExactCentres() {
        let visible = CGRect(x: 37, y: 53, width: 1913, height: 1031)
        let center = ClockPositionGeometry.frame(for: .center, size: size, in: visible)
        XCTAssertEqual(center.midX, visible.midX, accuracy: 0.001)
        XCTAssertEqual(center.midY, visible.midY, accuracy: 0.001)

        let topCenter = ClockPositionGeometry.frame(for: .topCenter, size: size, in: visible)
        XCTAssertEqual(topCenter.midX, visible.midX, accuracy: 0.001)

        let middleLeft = ClockPositionGeometry.frame(for: .middleLeft, size: size, in: visible)
        XCTAssertEqual(middleLeft.midY, visible.midY, accuracy: 0.001)

        let bottomCenter = ClockPositionGeometry.frame(for: .bottomCenter, size: size, in: visible)
        XCTAssertEqual(bottomCenter.midX, visible.midX, accuracy: 0.001)
    }

    func testZeroMarginPlacesEdgeAnchorsFlush() {
        let topLeft = ClockPositionGeometry.frame(for: .topLeft, size: size, in: primaryVisible, margin: 0)
        XCTAssertEqual(topLeft.minX, primaryVisible.minX, accuracy: 0.001)
        XCTAssertEqual(topLeft.maxY, primaryVisible.maxY, accuracy: 0.001)

        let bottomRight = ClockPositionGeometry.frame(for: .bottomRight, size: size, in: primaryVisible, margin: 0)
        XCTAssertEqual(bottomRight.maxX, primaryVisible.maxX, accuracy: 0.001)
        XCTAssertEqual(bottomRight.minY, primaryVisible.minY, accuracy: 0.001)
    }

    func testOversizedClockStaysInsideVisibleFrame() {
        let wide = CGSize(width: 1600, height: 200)
        for anchor in ClockScreenAnchor.allCases {
            let frame = ClockPositionGeometry.frame(for: anchor, size: wide, in: primaryVisible)
            XCTAssertEqual(frame.width, primaryVisible.width, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(frame.minX, primaryVisible.minX - 0.001)
            XCTAssertLessThanOrEqual(frame.maxX, primaryVisible.maxX + 0.001)
            XCTAssertGreaterThanOrEqual(frame.minY, primaryVisible.minY - 0.001)
            XCTAssertLessThanOrEqual(frame.maxY, primaryVisible.maxY + 0.001)
        }

        let huge = CGSize(width: 4000, height: 3000)
        let filled = ClockPositionGeometry.frame(for: .center, size: huge, in: primaryVisible)
        XCTAssertEqual(filled, primaryVisible)
    }

    func testAnchorGridCoordinatesAndOrder() {
        XCTAssertEqual(ClockScreenAnchor.allCases.count, 9)
        let grid = ClockScreenAnchor.allCases.map { "\($0.row),\($0.column)" }
        XCTAssertEqual(grid, ["0,0", "0,1", "0,2", "1,0", "1,1", "1,2", "2,0", "2,1", "2,2"])

        for anchor in ClockScreenAnchor.allCases {
            XCTAssertEqual(ClockScreenAnchor(row: anchor.row, column: anchor.column), anchor)
        }
        XCTAssertNil(ClockScreenAnchor(row: -1, column: 0))
        XCTAssertNil(ClockScreenAnchor(row: 3, column: 0))
        XCTAssertNil(ClockScreenAnchor(row: 0, column: 3))
    }

    func testAnchorNamesExistAndAreUniqueInBothLanguages() {
        for language in AppLanguage.allCases {
            let l10n = L10n(language)
            let names = ClockScreenAnchor.allCases.map { l10n.positionName($0) }
            XCTAssertTrue(names.allSatisfy { !$0.isEmpty })
            XCTAssertEqual(Set(names).count, 9, "duplicate names for \(language)")
            for anchor in ClockScreenAnchor.allCases {
                XCTAssertTrue(l10n.moveToPosition(anchor).contains(l10n.positionName(anchor)))
            }
        }
        XCTAssertEqual(L10n(.english).positionName(.bottomRight), "Bottom-Right")
        XCTAssertEqual(L10n(.simplifiedChinese).positionName(.bottomRight), "右下")
        XCTAssertEqual(L10n(.simplifiedChinese).moveToPosition(.center), "移动到中间")
    }
}
