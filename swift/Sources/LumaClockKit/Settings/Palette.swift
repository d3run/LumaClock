import AppKit
import SwiftUI

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// A color that resolves differently in light and dark appearance.
    static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.aqua, .darkAqua])
            return match == .darkAqua ? dark : light
        })
    }
}

/// Warm, paper-and-amber palette used across the settings window.
enum Palette {
    static let accent = Color.dynamic(light: NSColor(hex: 0xC0761F), dark: NSColor(hex: 0xF3B45F))
    static let accentText = Color.dynamic(light: NSColor(hex: 0xA96315), dark: NSColor(hex: 0xF6C078))

    static let sidebarBg = Color.dynamic(light: NSColor(hex: 0xF1EEE8), dark: NSColor(hex: 0x121318))
    static let contentBg = Color.dynamic(light: NSColor(hex: 0xFCFBF8), dark: NSColor(hex: 0x1A1C21))
    static let card = Color.dynamic(light: NSColor(hex: 0xFFFFFF), dark: NSColor(hex: 0x22252C))
    static let cardBorder = Color.dynamic(light: NSColor(hex: 0xE8E2D8), dark: NSColor(hex: 0x30343D))
    static let fieldBg = Color.dynamic(light: NSColor(hex: 0xF2EFE9), dark: NSColor(hex: 0x2B2E36))
    static let fieldBorder = Color.dynamic(light: NSColor(hex: 0xE4DED4), dark: NSColor(hex: 0x383C46))

    static let textPrimary = Color.dynamic(light: NSColor(hex: 0x1F1D1A), dark: NSColor(hex: 0xF4F1EB))
    static let textSecondary = Color.dynamic(light: NSColor(hex: 0x79736A), dark: NSColor(hex: 0x9B9FAA))
    static let textTertiary = Color.dynamic(light: NSColor(hex: 0xA49D92), dark: NSColor(hex: 0x6F7480))

    static let separator = Color.dynamic(light: NSColor(hex: 0xE5DFD5), dark: NSColor(hex: 0x2C3038))
    static let sidebarBorder = Color.dynamic(light: NSColor(hex: 0xE2DCD2), dark: NSColor(hex: 0x23262D))
    static let hoverBg = Color.dynamic(
        light: NSColor(white: 0, alpha: 0.045),
        dark: NSColor(white: 1, alpha: 0.06)
    )
    static let success = Color.dynamic(light: NSColor(hex: 0x2F9E58), dark: NSColor(hex: 0x6FDD8B))
    static let destructive = Color.dynamic(light: NSColor(hex: 0xC24B36), dark: NSColor(hex: 0xFF7A66))
    static let onAccent = Color(hex: 0x1D1408)
}
