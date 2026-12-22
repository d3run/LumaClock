import AppKit
import CoreGraphics
import Foundation

public enum ClockBackgroundStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case transparent
    case glass
    case solid

    public var id: String { rawValue }
}

public enum ClockLimits {
    public static let fontSize: ClosedRange<Double> = 14...160
    public static let letterSpacing: ClosedRange<Double> = -1...6
    public static let backgroundOpacity: ClosedRange<Double> = 0...1
    public static let cornerRadius: ClosedRange<Double> = 0...44
    public static let shadowStrength: ClosedRange<Double> = 0...1
    public static let clockOpacity: ClosedRange<Double> = 0.35...1
    public static let defaultFontSize: Double = 32
    /// How many custom colors each swatch row remembers (most recent kept).
    public static let recentColors: Int = 20
    /// How many recently used system fonts the typography tab remembers.
    public static let recentFonts: Int = 20
    /// How many user-saved styles are kept (oldest dropped first).
    public static let savedStyles: Int = 12
}

public struct ClockPreferences: Codable, Equatable, Sendable {
    // Appearance
    public var presetID: String?
    /// Identifier of the active user-saved style, or nil when a curated preset or a
    /// custom look is active.
    public var activeStyleID: String?
    public var textColor: RGBAColor
    public var fontFamily: ClockFontFamily
    /// Any font family installed on the Mac, chosen from System Fonts. When set it
    /// takes precedence over the curated `fontFamily` preset.
    public var customFontFamily: String?
    public var fontWeight: ClockFontWeight
    public var fontSize: Double
    public var letterSpacing: Double
    public var backgroundStyle: ClockBackgroundStyle
    public var backgroundColor: RGBAColor
    public var backgroundOpacity: Double
    public var cornerRadius: Double
    public var dropShadow: Double
    public var glow: Double

    // Time
    public var use24Hour: Bool
    public var showSeconds: Bool
    public var blinkColon: Bool
    public var showDate: Bool
    public var showWeekday: Bool

    // Behaviour
    public var clockOpacity: Double
    public var lockPosition: Bool

    // Interface
    public var language: AppLanguage

    // Custom color history (oldest first, most recent last, capped at ClockLimits.recentColors)
    public var recentTextColors: [RGBAColor]
    public var recentBackgroundColors: [RGBAColor]
    // Recently used system fonts (oldest first, most recent last, capped at ClockLimits.recentFonts)
    public var recentSystemFonts: [String]
    // User-saved styles (oldest first, newest last, capped at ClockLimits.savedStyles)
    public var savedStyles: [SavedStyle]

    public init() {
        presetID = "mist"
        activeStyleID = nil
        textColor = RGBAColor(hex: 0xF7F3EA)
        fontFamily = .rounded
        customFontFamily = nil
        fontWeight = .semibold
        fontSize = 32
        letterSpacing = 0.5
        backgroundStyle = .glass
        backgroundColor = RGBAColor(hex: 0x16181D)
        backgroundOpacity = 0.55
        cornerRadius = 16
        dropShadow = 0.22
        glow = 0
        use24Hour = true
        showSeconds = true
        blinkColon = true
        showDate = false
        showWeekday = true
        clockOpacity = 1
        lockPosition = false
        language = .english
        recentTextColors = []
        recentBackgroundColors = []
        recentSystemFonts = []
        savedStyles = []
    }

    public static let standard = ClockPreferences()

    private enum CodingKeys: String, CodingKey {
        case presetID, activeStyleID, textColor, fontFamily, customFontFamily, fontWeight, fontSize, letterSpacing
        case backgroundStyle, backgroundColor, backgroundOpacity, cornerRadius, dropShadow, glow
        case use24Hour, showSeconds, blinkColon, showDate, showWeekday
        case clockOpacity, lockPosition, language
        case recentTextColors, recentBackgroundColors, recentSystemFonts, savedStyles
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = ClockPreferences.standard

        if container.contains(.presetID) {
            presetID = try container.decodeIfPresent(String.self, forKey: .presetID)
        } else {
            presetID = fallback.presetID
        }
        activeStyleID = try container.decodeIfPresent(String.self, forKey: .activeStyleID)
        textColor = try container.decodeIfPresent(RGBAColor.self, forKey: .textColor) ?? fallback.textColor
        fontFamily = try container.decodeIfPresent(ClockFontFamily.self, forKey: .fontFamily) ?? fallback.fontFamily
        customFontFamily = try container.decodeIfPresent(String.self, forKey: .customFontFamily)
        fontWeight = try container.decodeIfPresent(ClockFontWeight.self, forKey: .fontWeight) ?? fallback.fontWeight
        fontSize = try container.decodeIfPresent(Double.self, forKey: .fontSize) ?? fallback.fontSize
        letterSpacing = try container.decodeIfPresent(Double.self, forKey: .letterSpacing) ?? fallback.letterSpacing
        backgroundStyle = try container.decodeIfPresent(ClockBackgroundStyle.self, forKey: .backgroundStyle) ?? fallback.backgroundStyle
        backgroundColor = try container.decodeIfPresent(RGBAColor.self, forKey: .backgroundColor) ?? fallback.backgroundColor
        backgroundOpacity = try container.decodeIfPresent(Double.self, forKey: .backgroundOpacity) ?? fallback.backgroundOpacity
        cornerRadius = try container.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? fallback.cornerRadius
        dropShadow = try container.decodeIfPresent(Double.self, forKey: .dropShadow) ?? fallback.dropShadow
        glow = try container.decodeIfPresent(Double.self, forKey: .glow) ?? fallback.glow
        use24Hour = try container.decodeIfPresent(Bool.self, forKey: .use24Hour) ?? fallback.use24Hour
        showSeconds = try container.decodeIfPresent(Bool.self, forKey: .showSeconds) ?? fallback.showSeconds
        blinkColon = try container.decodeIfPresent(Bool.self, forKey: .blinkColon) ?? fallback.blinkColon
        showDate = try container.decodeIfPresent(Bool.self, forKey: .showDate) ?? fallback.showDate
        showWeekday = try container.decodeIfPresent(Bool.self, forKey: .showWeekday) ?? fallback.showWeekday
        clockOpacity = try container.decodeIfPresent(Double.self, forKey: .clockOpacity) ?? fallback.clockOpacity
        lockPosition = try container.decodeIfPresent(Bool.self, forKey: .lockPosition) ?? fallback.lockPosition
        language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? fallback.language
        recentTextColors = try container.decodeIfPresent([RGBAColor].self, forKey: .recentTextColors) ?? []
        recentBackgroundColors = try container.decodeIfPresent([RGBAColor].self, forKey: .recentBackgroundColors) ?? []
        recentSystemFonts = try container.decodeIfPresent([String].self, forKey: .recentSystemFonts) ?? []
        savedStyles = try container.decodeIfPresent([SavedStyle].self, forKey: .savedStyles) ?? []
        normalize()
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(presetID, forKey: .presetID)
        try container.encodeIfPresent(activeStyleID, forKey: .activeStyleID)
        try container.encode(textColor, forKey: .textColor)
        try container.encode(fontFamily, forKey: .fontFamily)
        try container.encodeIfPresent(customFontFamily, forKey: .customFontFamily)
        try container.encode(fontWeight, forKey: .fontWeight)
        try container.encode(fontSize, forKey: .fontSize)
        try container.encode(letterSpacing, forKey: .letterSpacing)
        try container.encode(backgroundStyle, forKey: .backgroundStyle)
        try container.encode(backgroundColor, forKey: .backgroundColor)
        try container.encode(backgroundOpacity, forKey: .backgroundOpacity)
        try container.encode(cornerRadius, forKey: .cornerRadius)
        try container.encode(dropShadow, forKey: .dropShadow)
        try container.encode(glow, forKey: .glow)
        try container.encode(use24Hour, forKey: .use24Hour)
        try container.encode(showSeconds, forKey: .showSeconds)
        try container.encode(blinkColon, forKey: .blinkColon)
        try container.encode(showDate, forKey: .showDate)
        try container.encode(showWeekday, forKey: .showWeekday)
        try container.encode(clockOpacity, forKey: .clockOpacity)
        try container.encode(lockPosition, forKey: .lockPosition)
        try container.encode(language, forKey: .language)
        try container.encode(recentTextColors, forKey: .recentTextColors)
        try container.encode(recentBackgroundColors, forKey: .recentBackgroundColors)
        try container.encode(recentSystemFonts, forKey: .recentSystemFonts)
        try container.encode(savedStyles, forKey: .savedStyles)
    }

    /// Clamps every numeric field into its supported range and drops stale preset ids.
    public mutating func normalize() {
        fontSize = fontSize.clamped(to: ClockLimits.fontSize)
        letterSpacing = letterSpacing.clamped(to: ClockLimits.letterSpacing)
        backgroundOpacity = backgroundOpacity.clamped(to: ClockLimits.backgroundOpacity)
        cornerRadius = cornerRadius.clamped(to: ClockLimits.cornerRadius)
        dropShadow = dropShadow.clamped(to: ClockLimits.shadowStrength)
        glow = glow.clamped(to: ClockLimits.shadowStrength)
        clockOpacity = clockOpacity.clamped(to: ClockLimits.clockOpacity)
        if let custom = customFontFamily {
            let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
            customFontFamily = trimmed.isEmpty || !SystemFontCatalog.isAvailable(trimmed) ? nil : trimmed
        }
        if let custom = customFontFamily {
            fontWeight = SystemFontCatalog.resolvedWeight(fontWeight, for: custom)
        } else {
            fontWeight = fontFamily.resolvedWeight(fontWeight)
        }
        recentTextColors = Self.sanitizedRecents(recentTextColors)
        recentBackgroundColors = Self.sanitizedRecents(recentBackgroundColors)
        recentSystemFonts = Self.sanitizedRecentFonts(recentSystemFonts)
        savedStyles = Self.sanitizedSavedStyles(savedStyles)
        if let presetID, ClockPreset.preset(id: presetID) == nil {
            self.presetID = nil
        }
        if let activeStyleID, !savedStyles.contains(where: { $0.id == activeStyleID }) {
            self.activeStyleID = nil
        }
        // A curated preset and a saved style are mutually exclusive selections.
        if presetID != nil {
            activeStyleID = nil
        }
    }

    /// Keeps the newest unique saved styles (compared by id), trims and sanitizes each
    /// one, drops entries without a name, and caps the list at `ClockLimits.savedStyles`.
    static func sanitizedSavedStyles(_ styles: [SavedStyle]) -> [SavedStyle] {
        var seen = Set<String>()
        var result: [SavedStyle] = []
        for style in styles.reversed() {
            var cleaned = style
            cleaned.normalize()
            guard !cleaned.id.isEmpty, !cleaned.name.isEmpty, !seen.contains(cleaned.id) else { continue }
            seen.insert(cleaned.id)
            result.append(cleaned)
            if result.count >= ClockLimits.savedStyles { break }
        }
        return result.reversed()
    }

    /// Keeps the most recent unique colors (compared by hex) in their original order.
    static func sanitizedRecents(_ colors: [RGBAColor]) -> [RGBAColor] {
        var seen = Set<String>()
        var result: [RGBAColor] = []
        for color in colors.reversed() {
            let key = color.hexString
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(color)
            if result.count >= ClockLimits.recentColors { break }
        }
        return result.reversed()
    }

    /// Keeps the most recent unique font families in their original order, trimmed and
    /// capped. Availability is checked when the list is shown rather than here, so a
    /// temporarily unavailable font does not drop out of the history.
    static func sanitizedRecentFonts(_ fonts: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for font in fonts.reversed() {
            let trimmed = font.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !seen.contains(trimmed) else { continue }
            seen.insert(trimmed)
            result.append(trimmed)
            if result.count >= ClockLimits.recentFonts { break }
        }
        return result.reversed()
    }

    /// True when a font installed on the Mac overrides the curated preset family.
    public var usesSystemFont: Bool { customFontFamily != nil }

    /// Weights offered by the effective typeface: the chosen system font's real
    /// weights, or the preset family's weights when no system font is active.
    public var availableFontWeights: [ClockFontWeight] {
        if let custom = customFontFamily { return SystemFontCatalog.availableWeights(for: custom) }
        return fontFamily.availableWeights
    }

    public func resolvedFontWeight(_ weight: ClockFontWeight) -> ClockFontWeight {
        if let custom = customFontFamily { return SystemFontCatalog.resolvedWeight(weight, for: custom) }
        return fontFamily.resolvedWeight(weight)
    }

    /// Resolves a concrete font for the effective typeface at the given size.
    public func font(size: CGFloat, weight: ClockFontWeight? = nil) -> NSFont {
        let requested = weight ?? fontWeight
        if let custom = customFontFamily {
            return SystemFontCatalog.nsFont(family: custom, size: size, weight: requested)
        }
        return fontFamily.nsFont(size: size, weight: requested)
    }

    /// True when every appearance field still matches the given preset.
    public func matchesAppearance(of preset: ClockPreset) -> Bool {
        var probe = self
        preset.apply(to: &probe)
        return probe == self
    }
}

extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}

extension CGFloat {
    func clamped(to range: ClosedRange<CGFloat>) -> CGFloat {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
