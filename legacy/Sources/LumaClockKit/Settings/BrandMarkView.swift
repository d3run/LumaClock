import SwiftUI

/// Vector version of the app icon: the violet-to-blue flowing stopwatch mark on a
/// transparent background. Shares its geometry with the Dock icon
/// (`BrandIconRenderer`) and the menu bar glyph (`StatusItemIcon`) through
/// `ClockBrandMark`.
struct BrandMarkView: View {
    var size: CGFloat = 38

    var body: some View {
        markCanvas
            .frame(width: size, height: size)
            .compositingGroup()
            .shadow(color: Color(hex: 0x7A5BFF).opacity(0.30), radius: size * 0.055, x: 0, y: size * 0.02)
            .accessibilityHidden(true)
    }

    /// Draws the mark in the icon's 1024 pt design space so it lines up exactly with
    /// the exported app icon. At sidebar sizes the stroke is given a floor of about
    /// 1.55 pt so the line art stays crisp instead of dissolving into hairlines.
    private var markCanvas: some View {
        Canvas { context, canvasSize in
            let scale = canvasSize.width / BrandIconRenderer.designCanvas
            let c = BrandIconRenderer.dialCenter
            let r = BrandIconRenderer.dialRadius
            let sw = max(BrandIconRenderer.strokeWidth, 1.55 / scale)
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(colors: BrandIconRenderer.gradientHex.map { Color(hex: $0) }),
                startPoint: CGPoint(x: -r * 1.5, y: -r * 0.95),
                endPoint: CGPoint(x: r * 0.95, y: r * 0.95)
            )
            let style = StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round)
            let geometry = ClockBrandMark.geometry(radius: r)

            context.translateBy(x: c.x * scale, y: (BrandIconRenderer.designCanvas - c.y) * scale)
            context.scaleBy(x: scale, y: -scale)

            func stroke(_ path: CGPath, width: CGFloat) {
                var strokeStyle = style
                strokeStyle.lineWidth = width
                context.stroke(Path(path), with: shading, style: strokeStyle)
            }

            stroke(geometry.innerArc, width: sw * 0.82)
            stroke(geometry.main, width: sw)
            for line in geometry.speedLines { stroke(line, width: sw * 0.86) }
            stroke(geometry.crownStem, width: sw * 0.9)
            stroke(geometry.crownCap, width: sw * 0.9)
            for button in geometry.buttons { stroke(button, width: sw * 0.86) }
            stroke(geometry.minuteHand, width: sw * 0.9)
            stroke(geometry.hourHand, width: sw * 0.9)
            stroke(geometry.hub, width: sw * 0.78)
        }
    }
}
