import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Renders the LumaClock app icon: the violet-to-blue flowing stopwatch mark from
/// `ClockBrandMark`, centred on a transparent canvas with no card behind it.
///
/// The artwork lives in the app (not in a separate drawing script) so the icon in
/// the Dock, the brand mark inside Settings and the menu bar glyph all share one
/// geometry definition.
public enum BrandIconRenderer {
    public static let designCanvas: CGFloat = 1024

    /// Violet → indigo → blue → cyan gradient of the mark, bottom-left to top-right.
    public static let gradientHex: [UInt32] = [0xC214FF, 0x8B45FF, 0x6A7BFF, 0x46B3FF, 0x3FD0FF]
    public static let gradientLocations: [CGFloat] = [0, 0.3, 0.55, 0.8, 1]

    /// Dial radius and stroke width in 1024 pt design coordinates. The mark's outer
    /// bounds (including half the stroke) fill about 79% of the canvas width, which
    /// reads well in the Dock at small sizes now that there is no squircle behind it.
    public static let dialRadius: CGFloat = 300
    public static let strokeWidth: CGFloat = 36
    /// Dial centre, placed so the mark's optical centre sits exactly at the canvas centre.
    public static let dialCenter = CGPoint(
        x: designCanvas / 2 - ClockBrandMark.centerOffsetX * dialRadius,
        y: designCanvas / 2 - ClockBrandMark.centerOffsetY * dialRadius
    )

    public static func makeImage(canvas: CGFloat = designCanvas) -> CGImage? {
        let side = Int(canvas)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil,
                  width: side,
                  height: side,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: space,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }

        context.clear(CGRect(x: 0, y: 0, width: canvas, height: canvas))
        context.saveGState()
        context.scaleBy(x: canvas / designCanvas, y: canvas / designCanvas)
        drawIcon(in: context, colorSpace: space)
        context.restoreGState()
        return context.makeImage()
    }

    public static func pngData(canvas: CGFloat = designCanvas) -> Data? {
        guard let image = makeImage(canvas: canvas) else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data as CFMutableData,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    @discardableResult
    public static func writePNG(to path: String, canvas: CGFloat = designCanvas) -> Bool {
        guard let data = pngData(canvas: canvas) else { return false }
        return (try? data.write(to: URL(fileURLWithPath: path))) != nil
    }

    // MARK: - Drawing

    private static func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    private static func linearGradient(
        in context: CGContext,
        space: CGColorSpace,
        colors: [CGColor],
        locations: [CGFloat],
        from start: CGPoint,
        to end: CGPoint
    ) {
        guard let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations) else { return }
        context.drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    private static func drawIcon(in context: CGContext, colorSpace: CGColorSpace) {
        // No background card: the mark is drawn straight onto the transparent canvas.
        drawMark(in: context, colorSpace: colorSpace)
    }

    private static func drawMark(in context: CGContext, colorSpace: CGColorSpace) {
        let r = dialRadius
        let sw = strokeWidth
        // The mark is stroked in a context translated to the dial centre, so the
        // gradient runs diagonally from bottom-left to top-right around the origin.
        let start = CGPoint(x: -r * 1.5, y: -r * 0.95)
        let end = CGPoint(x: r * 0.95, y: r * 0.95)
        let colors = gradientHex.map { rgb($0) }
        // Keep the soft violet halo proportional when the mark is scaled up.
        let glowScale = r / 250

        func stroke(_ path: CGPath, width: CGFloat, glow: Bool) {
            context.saveGState()
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.setLineWidth(width)
            context.addPath(path)
            context.replacePathWithStrokedPath()
            context.clip()
            if glow {
                context.setShadow(
                    offset: CGSize(width: 0, height: -4 * glowScale),
                    blur: 22 * glowScale,
                    color: rgb(0x7A5BFF, 0.55)
                )
            }
            linearGradient(
                in: context,
                space: colorSpace,
                colors: colors,
                locations: gradientLocations,
                from: start,
                to: end
            )
            context.restoreGState()
        }

        let geometry = ClockBrandMark.geometry(radius: r)
        context.saveGState()
        context.translateBy(x: dialCenter.x, y: dialCenter.y)

        stroke(geometry.innerArc, width: sw * 0.82, glow: false)
        stroke(geometry.main, width: sw, glow: true)
        let middleRipple = geometry.speedLines.count / 2
        for (index, line) in geometry.speedLines.enumerated() {
            // Ripple lines are a touch finer than the dial ring so seven of them
            // still breathe inside the opening.
            stroke(line, width: sw * 0.86, glow: index == middleRipple)
        }
        stroke(geometry.crownStem, width: sw * 0.9, glow: false)
        stroke(geometry.crownCap, width: sw * 0.9, glow: false)
        for button in geometry.buttons {
            stroke(button, width: sw * 0.86, glow: false)
        }
        stroke(geometry.minuteHand, width: sw * 0.9, glow: false)
        stroke(geometry.hourHand, width: sw * 0.9, glow: false)
        stroke(geometry.hub, width: sw * 0.78, glow: false)

        context.restoreGState()
    }
}
