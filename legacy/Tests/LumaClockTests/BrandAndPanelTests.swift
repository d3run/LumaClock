import AppKit
import CoreGraphics
import SwiftUI
import XCTest
@testable import LumaClockKit

@MainActor
final class BrandAndPanelTests: XCTestCase {
    // MARK: - Menu bar glyph

    func testMenuBarGlyphIsTemplateAndMenuBarSized() {
        let image = StatusItemIcon.make()
        XCTAssertEqual(image.size, NSSize(width: 18, height: 18))
        XCTAssertTrue(image.isTemplate, "menu bar icons must adapt to light/dark and highlight states")
        XCTAssertEqual(image.accessibilityDescription, AppInfo.displayName)
    }

    func testMenuBarGlyphDrawsBoldClockWithTransparentBackground() {
        let side = 36
        let context = CGContext(
            data: nil,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.clear(CGRect(x: 0, y: 0, width: side, height: side))
        StatusItemIcon.draw(in: context, side: CGFloat(side))

        let data = context.data!.assumingMemoryBound(to: UInt8.self)
        func alpha(_ x: Int, _ yFromTop: Int) -> Int {
            Int(data[(yFromTop * side + x) * 4 + 3])
        }

        // Corners stay empty so the glyph reads as a clean silhouette.
        for (x, y) in [(0, 0), (side - 1, 0), (0, side - 1), (side - 1, side - 1)] {
            XCTAssertEqual(alpha(x, y), 0, "corner (\(x),\(y)) should be transparent")
        }

        // The line drawing covers a substantial share of the slot: much more ink than
        // the old thin SF Symbol, which left most of the square empty.
        var covered = 0
        for y in 0..<side {
            for x in 0..<side where alpha(x, y) > 128 {
                covered += 1
            }
        }
        let coverage = Double(covered) / Double(side * side)
        XCTAssertGreaterThan(coverage, 0.15, "coverage=\(coverage)")
        XCTAssertLessThan(coverage, 0.60, "coverage=\(coverage)")

        // Probe the right edge of the dial ring and the hub: both must be inked.
        let r = StatusItemIcon.dialRadius
        let sw = StatusItemIcon.stroke
        let spanX = (ClockBrandMark.maxX - ClockBrandMark.minX) * r + sw
        let spanY = (ClockBrandMark.maxY - ClockBrandMark.minY) * r + sw
        let scale = (CGFloat(side) - StatusItemIcon.edgeInset) / max(spanX, spanY)
        let centerX = CGFloat(side) / 2 - scale * ClockBrandMark.centerOffsetX * r
        let centerYFromBottom = CGFloat(side) / 2 - scale * ClockBrandMark.centerOffsetY * r
        let centerYFromTop = CGFloat(side) - centerYFromBottom

        XCTAssertGreaterThan(alpha(Int(centerX), Int(centerYFromTop)), 200, "hub should be inked")
        let ringX = Int(centerX + r * scale)
        XCTAssertGreaterThan(alpha(ringX, Int(centerYFromTop)), 200, "dial ring should be inked")
    }

    // MARK: - App icon

    func testAppIconIsTransparentWithVioletToBlueGradient() throws {
        let image = try XCTUnwrap(BrandIconRenderer.makeImage(canvas: 128))
        XCTAssertEqual(image.width, 128)
        XCTAssertEqual(image.height, 128)

        let side = 128
        let context = CGContext(
            data: nil,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        let data = context.data!.assumingMemoryBound(to: UInt8.self)

        func alpha(_ x: Int, _ yFromTop: Int) -> Int {
            Int(data[(yFromTop * side + x) * 4 + 3])
        }

        // No squircle or card: the four corners and the centre of the dial stay clear.
        for (x, y) in [(0, 0), (side - 1, 0), (0, side - 1), (side - 1, side - 1)] {
            XCTAssertEqual(alpha(x, y), 0, "corner (\(x),\(y)) should be transparent")
        }
        XCTAssertEqual(alpha(side / 2, side / 2), 0, "the dial interior should be transparent")

        var violet = 0
        var blue = 0
        var cyan = 0
        var opaque = 0
        for index in stride(from: 0, to: side * side * 4, by: 4) {
            let r = Int(data[index])
            let g = Int(data[index + 1])
            let b = Int(data[index + 2])
            let a = Int(data[index + 3])
            if a > 200 { opaque += 1 }
            if r > 130, b > 200, g < 120 { violet += 1 }
            if b > 200, r < 110, g > 130, g < 200 { blue += 1 }
            if b > 210, r < 110, g >= 200 { cyan += 1 }
        }

        XCTAssertGreaterThan(opaque, 600, "the stopwatch line art should still cover the canvas")
        XCTAssertLessThan(opaque, side * side / 2, "the background should stay transparent, not opaque")
        XCTAssertGreaterThan(violet, 100, "bottom-left of the mark should stay violet")
        XCTAssertGreaterThan(blue, 200, "top-right of the mark should stay blue")
        XCTAssertGreaterThan(cyan, 10, "the gradient should reach cyan at its far end")
    }

    func testAppIconPNGExportProducesValidData() throws {
        let data = try XCTUnwrap(BrandIconRenderer.pngData(canvas: 64))
        XCTAssertEqual(Array(data.prefix(8)), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], "PNG signature")
    }

    // MARK: - Shared geometry

    func testBrandMarkGeometryFitsDeclaredBounds() {
        let r: CGFloat = 100
        let sw: CGFloat = 30
        let geometry = ClockBrandMark.geometry(radius: r)
        var paths: [CGPath] = [geometry.main, geometry.innerArc, geometry.crownStem, geometry.crownCap, geometry.minuteHand, geometry.hourHand, geometry.hub]
        paths.append(contentsOf: geometry.speedLines)
        paths.append(contentsOf: geometry.buttons)

        var bounds = CGRect.null
        for path in paths {
            XCTAssertFalse(path.isEmpty)
            bounds = bounds.union(path.boundingBoxOfPath)
        }
        XCTAssertGreaterThanOrEqual(bounds.minX, ClockBrandMark.minX * r - sw / 2 - 0.5, "bounds=\(bounds)")
        XCTAssertLessThanOrEqual(bounds.maxX, ClockBrandMark.maxX * r + sw / 2 + 0.5, "bounds=\(bounds)")
        XCTAssertGreaterThanOrEqual(bounds.minY, ClockBrandMark.minY * r - sw / 2 - 0.5, "bounds=\(bounds)")
        XCTAssertLessThanOrEqual(bounds.maxY, ClockBrandMark.maxY * r + sw / 2 + 0.5, "bounds=\(bounds)")
    }

    // MARK: - Settings glyphs

    func testSettingsGlyphsStayInsideDesignGrid() {
        for kind in [SettingsGlyph.Kind.appearance, .typography, .time, .general] {
            let paths = SettingsGlyph.paths(for: kind)
            XCTAssertFalse(paths.isEmpty, "\(kind)")
            for path in paths {
                let box = path.boundingBoxOfPath
                XCTAssertGreaterThanOrEqual(box.minX, 0, "\(kind) \(box)")
                XCTAssertLessThanOrEqual(box.maxX, 18, "\(kind) \(box)")
                XCTAssertGreaterThanOrEqual(box.minY, 0, "\(kind) \(box)")
                XCTAssertLessThanOrEqual(box.maxY, 18, "\(kind) \(box)")
            }
        }
    }

    // MARK: - Preview backdrop

    func testPreviewBackdropFollowsSystemColorScheme() {
        XCTAssertEqual(PreviewBackdrop(colorScheme: .dark), .dark)
        XCTAssertEqual(PreviewBackdrop(colorScheme: .light), .light)
        let match = NSApp?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
        XCTAssertEqual(PreviewBackdrop.system, match == .darkAqua ? .dark : .light)
    }

    // MARK: - Floating panel

    func testClockPanelJoinsEveryApplicationAndSpace() {
        let panel = ClockPanel(contentRect: NSRect(x: 0, y: 0, width: 160, height: 60))
        XCTAssertEqual(panel.level, .statusBar)
        XCTAssertTrue(panel.collectionBehavior.contains(.canJoinAllSpaces))
        XCTAssertTrue(panel.collectionBehavior.contains(.canJoinAllApplications), "overlay panels must not be swept away during three-finger swipes")
        XCTAssertTrue(panel.collectionBehavior.contains(.fullScreenAuxiliary))
        XCTAssertTrue(panel.collectionBehavior.contains(.stationary))
        XCTAssertTrue(panel.collectionBehavior.contains(.ignoresCycle))
        XCTAssertFalse(panel.isOpaque)
        XCTAssertFalse(panel.hasShadow)
        panel.close()
    }
}
