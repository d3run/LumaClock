import SwiftUI

/// Hand-drawn line icons for the Settings sidebar.
///
/// They follow the rounded-stroke language of the LumaClock brand mark and each
/// carries a "浮光" note: sunlight floating on water for Appearance, a drawn
/// letterform for Typography, a flowing stopwatch for Time, and sliders whose rails
/// echo the flow lines for General.
struct SettingsGlyph: View {
    enum Kind: Hashable {
        case appearance
        case typography
        case time
        case general
    }

    let kind: Kind
    var color: Color

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 18
            // Draw in an 18 pt square with y pointing up, matching the design grid.
            context.translateBy(x: 0, y: size.height)
            context.scaleBy(x: scale, y: -scale)
            let style = StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
            for path in Self.paths(for: kind) {
                context.stroke(Path(path), with: .color(color), style: style)
            }
        }
        .frame(width: 18, height: 18)
        .accessibilityHidden(true)
    }

    /// Stroke paths in an 18 × 18 grid with the origin at the bottom-left. Internal
    /// so tests can verify the glyphs stay inside their grid.
    static func paths(for kind: Kind) -> [CGPath] {
        var paths: [CGPath] = []

        func line(_ from: CGPoint, _ to: CGPoint) {
            let path = CGMutablePath()
            path.move(to: from)
            path.addLine(to: to)
            paths.append(path)
        }

        func arc(center: CGPoint, radius: CGFloat, from start: CGFloat, to end: CGFloat) {
            let path = CGMutablePath()
            path.addArc(center: center, radius: radius, startAngle: start * .pi / 180, endAngle: end * .pi / 180, clockwise: false)
            paths.append(path)
        }

        func circle(center: CGPoint, radius: CGFloat) {
            paths.append(CGPath(
                ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2),
                transform: nil
            ))
        }

        switch kind {
        case .appearance:
            // Sun rising over water: light floating on the surface ("浮光跃金").
            line(CGPoint(x: 2.2, y: 7.6), CGPoint(x: 15.8, y: 7.6))
            arc(center: CGPoint(x: 9, y: 7.6), radius: 3.3, from: 25, to: 155)
            for degrees in [45.0, 90.0, 135.0] {
                let angle = CGFloat(degrees) * .pi / 180
                let direction = CGPoint(x: cos(angle), y: sin(angle))
                line(
                    CGPoint(x: 9 + direction.x * 4.9, y: 7.6 + direction.y * 4.9),
                    CGPoint(x: 9 + direction.x * 6.2, y: 7.6 + direction.y * 6.2)
                )
            }
            line(CGPoint(x: 5.2, y: 4.9), CGPoint(x: 12.8, y: 4.9))
            line(CGPoint(x: 7.0, y: 2.4), CGPoint(x: 11.0, y: 2.4))

        case .typography:
            // A drawn capital A, no font involved.
            line(CGPoint(x: 4.0, y: 2.8), CGPoint(x: 9, y: 15.4))
            line(CGPoint(x: 14.0, y: 2.8), CGPoint(x: 9, y: 15.4))
            line(CGPoint(x: 5.9, y: 7.4), CGPoint(x: 12.1, y: 7.4))

        case .time:
            // Mini stopwatch with the same flowing line as the brand mark.
            circle(center: CGPoint(x: 10.2, y: 8.2), radius: 5.0)
            line(CGPoint(x: 10.2, y: 13.2), CGPoint(x: 10.2, y: 14.5))
            let cap = CGMutablePath()
            cap.addRoundedRect(in: CGRect(x: 7.9, y: 14.3, width: 4.6, height: 2.0), cornerWidth: 0.8, cornerHeight: 0.8)
            paths.append(cap)
            line(CGPoint(x: 10.2, y: 8.2), CGPoint(x: 10.2, y: 11.1))
            line(CGPoint(x: 10.2, y: 8.2), CGPoint(x: 7.5, y: 8.2))
            line(CGPoint(x: 1.0, y: 8.2), CGPoint(x: 3.2, y: 8.2))

        case .general:
            // Three sliders: horizontal rails with round knobs.
            for (y, knobX) in [(13.2, 11.6), (9.0, 6.2), (4.8, 12.4)] {
                line(CGPoint(x: 2.4, y: CGFloat(y)), CGPoint(x: 15.6, y: CGFloat(y)))
                circle(center: CGPoint(x: CGFloat(knobX), y: CGFloat(y)), radius: 1.9)
            }
        }

        return paths
    }
}
