import CoreGraphics
import Foundation

/// Geometry for the LumaClock brand mark — the "浮光" idea of time flowing away
/// like light: a rounded-line stopwatch whose dial opens on the left and
/// dissolves into five rippling flow lines, like water drifting past the dial.
///
/// Every path is expressed around the dial centre for a given dial radius, so one
/// description drives the 1024 pt app icon, the SwiftUI brand mark in Settings and
/// the 18 pt menu bar template glyph.
public enum ClockBrandMark {
    public struct Geometry {
        /// Open dial: starts as the upper flow line, hooks into the ring at 10:30,
        /// sweeps clockwise and leaves the ring at 7:30 as the lower flow line.
        public let main: CGPath
        /// Five detached ripple lines filling the open side of the dial, centred
        /// vertically within the opening so the top and bottom gaps match (the three
        /// middle lines are longer than the two outer lines). Each undulates like a
        /// water ripple fading out at both ends.
        public let speedLines: [CGPath]
        /// Short highlight arc inside the right half of the dial.
        public let innerArc: CGPath
        public let crownStem: CGPath
        public let crownCap: CGPath
        public let buttons: [CGPath]
        public let minuteHand: CGPath
        public let hourHand: CGPath
        public let hub: CGPath
    }

    /// Mark extents in dial-radius units, relative to the dial centre and excluding
    /// half the stroke width.
    public static let minX: CGFloat = -1.588
    public static let maxX: CGFloat = 1.0
    public static let minY: CGFloat = -0.904
    public static let maxY: CGFloat = 1.366
    /// Horizontal / vertical offset of the mark's optical centre from the dial centre.
    public static let centerOffsetX: CGFloat = (minX + maxX) / 2
    public static let centerOffsetY: CGFloat = (minY + maxY) / 2

    public static func geometry(radius r: CGFloat) -> Geometry {
        let aTop: CGFloat = 135 * .pi / 180
        let aBottom: CGFloat = 225 * .pi / 180
        let pTop = CGPoint(x: r * cos(aTop), y: r * sin(aTop))
        let pBottom = CGPoint(x: r * cos(aBottom), y: r * sin(aBottom))
        let topTailY = r * 0.556
        let bottomTailY = -r * 0.904

        let main = CGMutablePath()
        main.move(to: CGPoint(x: -r * 1.148, y: topTailY))
        main.addLine(to: CGPoint(x: pTop.x - r * 0.184, y: topTailY))
        main.addCurve(
            to: pTop,
            control1: CGPoint(x: pTop.x - r * 0.08, y: topTailY),
            control2: CGPoint(x: pTop.x - r * 0.112, y: pTop.y - r * 0.112)
        )
        main.addArc(center: .zero, radius: r, startAngle: aTop, endAngle: aBottom, clockwise: true)
        main.addCurve(
            to: CGPoint(x: pBottom.x - r * 0.28, y: bottomTailY),
            control1: CGPoint(x: pBottom.x - r * 0.112, y: pBottom.y + r * 0.112),
            control2: CGPoint(x: pBottom.x - r * 0.16, y: bottomTailY)
        )
        main.addLine(to: CGPoint(x: -r * 1.292, y: bottomTailY))

        // Five ripple lines fill the dial's opening with generous, even breathing room:
        // the middle three are longer, the outer two are shorter. The stack is centred
        // on the vertical midpoint between the upper and lower tails (y = -0.174r), so
        // the gaps between lines and at the top and bottom are all roughly equal.
        // Lower-half phases are offset by π so the bottom mirrors the top. Each line is
        // a gentle sine wave whose amplitude tapers to zero at both ends (sin envelope),
        // like a passing current.
        let openingMidY: CGFloat = (topTailY + bottomTailY) / 2
        let spacing: CGFloat = r * 0.250
        let rightEndX: CGFloat = -r * 0.928
        let upperSpecs: [RippleSpec] = [
            RippleSpec(
                y: openingMidY + spacing * 2,
                x0: -r * 1.400,
                x1: rightEndX,
                amplitude: r * 0.025,
                cycles: 1.60,
                phase: -0.40
            ),
            RippleSpec(
                y: openingMidY + spacing,
                x0: -r * 1.588,
                x1: rightEndX,
                amplitude: r * 0.028,
                cycles: 1.90,
                phase: 0.50
            )
        ]
        let centerSpec = RippleSpec(
            y: openingMidY,
            x0: -r * 1.588,
            x1: rightEndX,
            amplitude: r * 0.028,
            cycles: 2.10,
            phase: 0
        )
        var lineSpecs: [RippleSpec] = []
        lineSpecs.reserveCapacity(upperSpecs.count * 2 + 1)
        lineSpecs.append(contentsOf: upperSpecs)
        lineSpecs.append(centerSpec)
        for spec in upperSpecs.reversed() {
            let mirrored = RippleSpec(
                y: openingMidY - (spec.y - openingMidY),
                x0: spec.x0,
                x1: spec.x1,
                amplitude: spec.amplitude,
                cycles: spec.cycles,
                phase: spec.phase + CGFloat.pi
            )
            lineSpecs.append(mirrored)
        }
        let speedLines: [CGPath] = lineSpecs.map { spec in
            rippleLine(
                x0: spec.x0,
                x1: spec.x1,
                baseY: spec.y,
                amplitude: spec.amplitude,
                cycles: spec.cycles,
                phase: spec.phase
            )
        }

        let innerArc = CGMutablePath()
        innerArc.addArc(
            center: .zero,
            radius: r * 0.807,
            startAngle: -50 * .pi / 180,
            endAngle: 46 * .pi / 180,
            clockwise: false
        )

        let stemHalf = r * 0.188
        let stemTop = r + r * 0.106
        let crownStem = CGMutablePath()
        crownStem.move(to: CGPoint(x: -stemHalf, y: r))
        crownStem.addLine(to: CGPoint(x: -stemHalf, y: stemTop))
        crownStem.move(to: CGPoint(x: stemHalf, y: r))
        crownStem.addLine(to: CGPoint(x: stemHalf, y: stemTop))

        let capWidth = r * 0.58
        let capHeight = r * 0.26
        let crownCap = CGPath(
            roundedRect: CGRect(x: -capWidth / 2, y: stemTop, width: capWidth, height: capHeight),
            cornerWidth: r * 0.058,
            cornerHeight: r * 0.058,
            transform: nil
        )

        let buttonWidth = r * 0.43
        let buttonHeight = r * 0.256
        var buttons: [CGPath] = []
        for degrees in [49.0, 131.0] {
            let angle = CGFloat(degrees) * .pi / 180
            let direction = CGPoint(x: cos(angle), y: sin(angle))
            let center = CGPoint(x: direction.x * r * 1.185, y: direction.y * r * 1.185)
            var transform = CGAffineTransform(translationX: center.x, y: center.y)
                .rotated(by: angle - .pi / 2)
            let rect = CGRect(
                x: -buttonWidth / 2,
                y: -buttonHeight / 2,
                width: buttonWidth,
                height: buttonHeight
            )
            buttons.append(CGPath(
                roundedRect: rect,
                cornerWidth: buttonHeight * 0.36,
                cornerHeight: buttonHeight * 0.36,
                transform: &transform
            ))
        }

        let minuteHand = CGMutablePath()
        minuteHand.move(to: .zero)
        minuteHand.addLine(to: CGPoint(x: 0, y: r * 0.568))

        let hourHand = CGMutablePath()
        hourHand.move(to: .zero)
        hourHand.addLine(to: CGPoint(x: -r * 0.50, y: 0))

        let hubRadius = r * 0.092
        let hub = CGPath(
            ellipseIn: CGRect(x: -hubRadius, y: -hubRadius, width: hubRadius * 2, height: hubRadius * 2),
            transform: nil
        )

        return Geometry(
            main: main,
            speedLines: speedLines,
            innerArc: innerArc,
            crownStem: crownStem,
            crownCap: crownCap,
            buttons: buttons,
            minuteHand: minuteHand,
            hourHand: hourHand,
            hub: hub
        )
    }

    /// A simplified three-line ripple set for the 18 pt menu bar template. Seven
    /// lines would fuse into a blob at that size, so the template keeps three
    /// evenly spaced, slightly exaggerated waves that stay distinct with bolder
    /// strokes and still fill the dial's opening symmetrically.
    public static func templateRipples(radius r: CGFloat) -> [CGPath] {
        let openingMidY: CGFloat = (r * 0.556 - r * 0.904) / 2
        let spacing: CGFloat = r * 0.34
        let rightEndX: CGFloat = -r * 0.928
        let specs: [RippleSpec] = [
            RippleSpec(
                y: openingMidY + spacing,
                x0: -r * 1.330,
                x1: rightEndX,
                amplitude: r * 0.026,
                cycles: 1.45,
                phase: 0.35
            ),
            RippleSpec(
                y: openingMidY,
                x0: -r * 1.588,
                x1: rightEndX,
                amplitude: r * 0.026,
                cycles: 1.90,
                phase: 0
            ),
            RippleSpec(
                y: openingMidY - spacing,
                x0: -r * 1.330,
                x1: rightEndX,
                amplitude: r * 0.026,
                cycles: 1.45,
                phase: 0.35 + CGFloat.pi
            )
        ]
        return specs.map { spec in
            rippleLine(
                x0: spec.x0,
                x1: spec.x1,
                baseY: spec.y,
                amplitude: spec.amplitude,
                cycles: spec.cycles,
                phase: spec.phase
            )
        }
    }

    /// Parameters for one horizontal ripple line. Keeping this as a small typed
    /// struct lets the compiler type-check each line's geometry on its own instead
    /// of solving one large tuple expression (older Swift toolchains time out).
    private struct RippleSpec {
        let y: CGFloat
        let x0: CGFloat
        let x1: CGFloat
        let amplitude: CGFloat
        let cycles: CGFloat
        let phase: CGFloat
    }

    /// A smooth horizontal ripple from `x0` to `x1` around `baseY`: a sine wave
    /// modulated by a half-sine envelope so the amplitude is zero at both endpoints
    /// and largest in the middle. Sampled and converted to cubic Béziers with
    /// Catmull-Rom tangents so the curve is C1-continuous.
    private static func rippleLine(
        x0: CGFloat,
        x1: CGFloat,
        baseY: CGFloat,
        amplitude: CGFloat,
        cycles: CGFloat,
        phase: CGFloat
    ) -> CGPath {
        let samples = 32
        var points: [CGPoint] = []
        points.reserveCapacity(samples + 1)
        for index in 0...samples {
            let t = CGFloat(index) / CGFloat(samples)
            let envelope = sin(.pi * t)
            let y = baseY + amplitude * envelope * sin(2 * .pi * cycles * t + phase)
            points.append(CGPoint(x: x0 + (x1 - x0) * t, y: y))
        }

        let path = CGMutablePath()
        path.move(to: points[0])
        let tension: CGFloat = 1.0 / 6.0
        for index in 0..<samples {
            let p0 = points[max(index - 1, 0)]
            let p1 = points[index]
            let p2 = points[index + 1]
            let p3 = points[min(index + 2, samples)]
            let control1 = CGPoint(
                x: p1.x + (p2.x - p0.x) * tension,
                y: p1.y + (p2.y - p0.y) * tension
            )
            let control2 = CGPoint(
                x: p2.x - (p3.x - p1.x) * tension,
                y: p2.y - (p3.y - p1.y) * tension
            )
            path.addCurve(to: p2, control1: control1, control2: control2)
        }
        return path
    }
}
