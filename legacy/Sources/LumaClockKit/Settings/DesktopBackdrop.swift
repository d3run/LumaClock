import AppKit
import SwiftUI

enum PreviewBackdrop: String, CaseIterable, Identifiable {
    case dark
    case light

    var id: String { rawValue }

    /// The backdrop that matches the Mac's current appearance: dark mode → Dark,
    /// light mode → Light. Used as the default selection every time Settings opens.
    static var system: PreviewBackdrop {
        let match = NSApp?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
        return match == .darkAqua ? .dark : .light
    }

    init(colorScheme: ColorScheme) {
        self = colorScheme == .dark ? .dark : .light
    }

    var icon: String {
        switch self {
        case .dark: return "moon.stars.fill"
        case .light: return "sun.max.fill"
        }
    }

    /// Primary text color drawn on top of the backdrop.
    var labelColor: Color {
        switch self {
        case .dark: return Color.white
        case .light: return Color(hex: 0x2A241D)
        }
    }

    /// Translucent capsule background for badges on top of the backdrop.
    var pillBackground: Color {
        switch self {
        case .dark: return Color.black.opacity(0.28)
        case .light: return Color.white.opacity(0.55)
        }
    }

    /// Background of the selected segment inside the backdrop switcher.
    var activePillBackground: Color {
        switch self {
        case .dark: return Color.white.opacity(0.18)
        case .light: return Color.white.opacity(0.94)
        }
    }

    var activeLabelColor: Color {
        switch self {
        case .dark: return Color.white
        case .light: return Color(hex: 0x2A241D)
        }
    }
}

/// An abstract "desktop wallpaper" used behind the live preview and preset thumbnails.
/// Soft radial light pools keep it smooth at every size without relying on blur filters.
struct DesktopBackdrop: View {
    let backdrop: PreviewBackdrop

    var body: some View {
        GeometryReader { proxy in
            let unit = max(proxy.size.width, proxy.size.height)

            ZStack {
                switch backdrop {
                case .dark:
                    LinearGradient(
                        colors: [Color(hex: 0x0C0F16), Color(hex: 0x171C2C), Color(hex: 0x2A1D29)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    glow(color: Color(hex: 0xF2A65A).opacity(0.56), center: UnitPoint(x: 0.86, y: 0.0), radius: unit * 0.58)
                    glow(color: Color(hex: 0x4B5CD6).opacity(0.54), center: UnitPoint(x: 0.06, y: 1.02), radius: unit * 0.64)
                    glow(color: Color(hex: 0xD65C8A).opacity(0.28), center: UnitPoint(x: 0.50, y: 0.74), radius: unit * 0.38)
                    LinearGradient(
                        colors: [Color.white.opacity(0.07), Color.clear, Color.black.opacity(0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottom
                    )
                case .light:
                    LinearGradient(
                        colors: [Color(hex: 0xF6F0E6), Color(hex: 0xE8EFF4), Color(hex: 0xF6E2D1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    glow(color: Color(hex: 0xFFC27A).opacity(0.60), center: UnitPoint(x: 0.86, y: 0.0), radius: unit * 0.58)
                    glow(color: Color(hex: 0x8FBDEB).opacity(0.56), center: UnitPoint(x: 0.06, y: 1.02), radius: unit * 0.64)
                    glow(color: Color(hex: 0xF5A6A0).opacity(0.38), center: UnitPoint(x: 0.50, y: 0.74), radius: unit * 0.38)
                    LinearGradient(
                        colors: [Color.white.opacity(0.25), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
    }

    private func glow(color: Color, center: UnitPoint, radius: CGFloat) -> some View {
        RadialGradient(
            gradient: Gradient(colors: [color, color.opacity(0)]),
            center: center,
            startRadius: 0,
            endRadius: radius
        )
    }
}
