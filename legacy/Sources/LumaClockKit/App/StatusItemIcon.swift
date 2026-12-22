import AppKit

/// Draws the template glyph that sits in the macOS menu bar.
///
/// It reuses the app logo's motif from `ClockBrandMark` — a rounded stopwatch whose
/// dial opens on the left and dissolves into rippling flow lines — reduced to
/// a single-weight line drawing. Compared with the thin stock `clock` SF Symbol it
/// fills the 18 pt status item slot, so it no longer reads as tiny next to its
/// neighbours.
///
/// The image is a template, so AppKit tints it for light and dark menu bars and
/// inverts it automatically while the status item is highlighted.
enum StatusItemIcon {
    static let pointSize: CGFloat = 18

    /// Dial radius and stroke width in design units; the whole mark is scaled to
    /// fit `pointSize`. Internal so tests can probe exact pixels.
    static let dialRadius: CGFloat = 5.3
    static let stroke: CGFloat = 1.65
    /// Breathing room kept inside the 18 pt slot so anti-aliased edges are not clipped.
    static let edgeInset: CGFloat = 0.8

    static func make(accessibilityDescription: String = AppInfo.displayName) -> NSImage {
        let side = pointSize
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            draw(in: context, side: side)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = accessibilityDescription
        return image
    }

    /// Draws the glyph centred in a `side` × `side` square. Internal so tests and
    /// previews can render the exact same artwork at any scale.
    static func draw(in context: CGContext, side: CGFloat) {
        let r = dialRadius
        let sw = stroke
        let spanX = (ClockBrandMark.maxX - ClockBrandMark.minX) * r + sw
        let spanY = (ClockBrandMark.maxY - ClockBrandMark.minY) * r + sw
        let scale = (side - edgeInset) / max(spanX, spanY)

        context.saveGState()
        context.translateBy(
            x: side / 2 - scale * ClockBrandMark.centerOffsetX * r,
            y: side / 2 - scale * ClockBrandMark.centerOffsetY * r
        )
        context.scaleBy(x: scale, y: scale)
        context.setAllowsAntialiasing(true)
        context.setShouldAntialias(true)
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.setLineCap(.round)
        context.setLineJoin(.round)

        func fillStroke(_ path: CGPath, width: CGFloat) {
            context.addPath(path)
            context.setLineWidth(width)
            context.replacePathWithStrokedPath()
            context.fillPath()
        }

        let geometry = ClockBrandMark.geometry(radius: r)
        fillStroke(geometry.main, width: sw)
        // Seven fine ripples would fuse into a blob in an 18 pt slot, so the template
        // glyph uses a simplified three-wave set with slightly finer strokes; the
        // flow still reads at menu-bar size without touching the dial or its tails.
        for line in ClockBrandMark.templateRipples(radius: r) {
            fillStroke(line, width: sw * 0.68)
        }
        fillStroke(geometry.crownStem, width: sw * 0.9)
        fillStroke(geometry.crownCap, width: sw * 0.9)
        for button in geometry.buttons {
            fillStroke(button, width: sw * 0.86)
        }
        fillStroke(geometry.minuteHand, width: sw * 0.9)
        fillStroke(geometry.hourHand, width: sw * 0.9)
        fillStroke(geometry.hub, width: sw * 0.78)

        context.restoreGState()
    }
}
