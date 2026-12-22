import AppKit
import SwiftUI

/// A small, Codable sRGB color value used for every user-customisable color.
public struct RGBAColor: Codable, Equatable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
        self.alpha = min(max(alpha, 0), 1)
    }

    public init(hex: UInt32, alpha: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    public init?(hexString: String) {
        var value = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let number = UInt32(value, radix: 16) else { return nil }
        self.init(hex: number)
    }

    public init(color: Color) {
        let nsColor = NSColor(color).usingColorSpace(.sRGB)
        if let nsColor {
            self.init(
                red: Double(nsColor.redComponent),
                green: Double(nsColor.greenComponent),
                blue: Double(nsColor.blueComponent),
                alpha: Double(nsColor.alphaComponent)
            )
        } else {
            self.init(red: 1, green: 1, blue: 1, alpha: 1)
        }
    }

    public var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    public var nsColor: NSColor {
        NSColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }

    public var hexString: String {
        String(
            format: "#%02X%02X%02X",
            Int((red * 255).rounded()),
            Int((green * 255).rounded()),
            Int((blue * 255).rounded())
        )
    }

    /// Relative luminance (WCAG) in 0...1.
    public var luminance: Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// True for colors that read as "ink" and need a light backdrop behind them.
    public var isDark: Bool { luminance < 0.42 }

    public func withAlpha(_ alpha: Double) -> RGBAColor {
        RGBAColor(red: red, green: green, blue: blue, alpha: alpha)
    }

    public func mixed(with other: RGBAColor, amount: Double) -> RGBAColor {
        let t = min(max(amount, 0), 1)
        return RGBAColor(
            red: red + (other.red - red) * t,
            green: green + (other.green - green) * t,
            blue: blue + (other.blue - blue) * t,
            alpha: alpha + (other.alpha - alpha) * t
        )
    }
}

/// Parses the text typed into the custom color editor. Pure so the RGB / hex input
/// rules can be unit-tested without SwiftUI.
public enum RGBInput {
    /// A single channel value in 0...255, ignoring surrounding whitespace.
    public static func channel(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(trimmed), (0...255).contains(value) else { return nil }
        return value
    }

    /// Builds a color from three 0...255 channel strings. Returns nil while any field
    /// is empty, out of range or not a number, so partial typing never jumps colors.
    public static func color(red: String, green: String, blue: String) -> RGBAColor? {
        guard let r = channel(red), let g = channel(green), let b = channel(blue) else { return nil }
        return RGBAColor(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
    }

    /// Builds a color from `#RRGGBB`, `RRGGBB` or `#RGB` style hex text. Used when
    /// committing an edit, where 3-digit shorthand is unambiguous.
    public static func color(hex: String) -> RGBAColor? {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        if value.count == 3 {
            let expanded = value.map { "\($0)\($0)" }.joined()
            return RGBAColor(hexString: expanded)
        }
        return RGBAColor(hexString: value)
    }

    /// Strict 6-digit hex (`#RRGGBB` or `RRGGBB`), used while the user is still typing
    /// so a 3-character prefix is never mistaken for shorthand and rewritten mid-edit.
    public static func exactColor(hex: String) -> RGBAColor? {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6 else { return nil }
        return RGBAColor(hexString: value)
    }
}
