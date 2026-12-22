import CoreGraphics
import Foundation

/// Where the clock sat when a style was saved, in screen coordinates (AppKit
/// bottom-left origin). Optional on `SavedStyle` so older payloads still decode.
public struct SavedStylePosition: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// A user-saved snapshot of the current look: colors, typeface, size, background,
/// light/shadow settings and — optionally — the clock's on-screen position. Saved
/// styles sit alongside the curated presets so a custom look can be recalled with
/// one click after trying something else.
public struct SavedStyle: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var textColor: RGBAColor
    public var fontFamily: ClockFontFamily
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
    public var position: SavedStylePosition?

    public init(
        id: String = UUID().uuidString,
        name: String,
        preferences: ClockPreferences,
        position: SavedStylePosition? = nil
    ) {
        self.id = id
        self.name = name
        textColor = preferences.textColor
        fontFamily = preferences.fontFamily
        customFontFamily = preferences.customFontFamily
        fontWeight = preferences.fontWeight
        fontSize = preferences.fontSize
        letterSpacing = preferences.letterSpacing
        backgroundStyle = preferences.backgroundStyle
        backgroundColor = preferences.backgroundColor
        backgroundOpacity = preferences.backgroundOpacity
        cornerRadius = preferences.cornerRadius
        dropShadow = preferences.dropShadow
        glow = preferences.glow
        self.position = position
        normalize()
    }

    public var usesLightBackdrop: Bool { textColor.isDark }

    /// Clamps numeric fields into their supported ranges, trims the name and drops a
    /// system font that is no longer installed.
    public mutating func normalize() {
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        fontSize = fontSize.clamped(to: ClockLimits.fontSize)
        letterSpacing = letterSpacing.clamped(to: ClockLimits.letterSpacing)
        backgroundOpacity = backgroundOpacity.clamped(to: ClockLimits.backgroundOpacity)
        cornerRadius = cornerRadius.clamped(to: ClockLimits.cornerRadius)
        dropShadow = dropShadow.clamped(to: ClockLimits.shadowStrength)
        glow = glow.clamped(to: ClockLimits.shadowStrength)
        if let custom = customFontFamily {
            let trimmed = custom.trimmingCharacters(in: .whitespacesAndNewlines)
            customFontFamily = trimmed.isEmpty || !SystemFontCatalog.isAvailable(trimmed) ? nil : trimmed
        }
        if let custom = customFontFamily {
            fontWeight = SystemFontCatalog.resolvedWeight(fontWeight, for: custom)
        } else {
            fontWeight = fontFamily.resolvedWeight(fontWeight)
        }
    }

    /// Copies the saved look onto live preferences without touching timing, behaviour
    /// or language settings. The saved style becomes the active look.
    public func apply(to preferences: inout ClockPreferences) {
        preferences.presetID = nil
        preferences.activeStyleID = id
        preferences.textColor = textColor
        preferences.fontFamily = fontFamily
        preferences.customFontFamily = customFontFamily
        preferences.fontWeight = fontWeight
        preferences.fontSize = fontSize
        preferences.letterSpacing = letterSpacing
        preferences.backgroundStyle = backgroundStyle
        preferences.backgroundColor = backgroundColor
        preferences.backgroundOpacity = backgroundOpacity
        preferences.cornerRadius = cornerRadius
        preferences.dropShadow = dropShadow
        preferences.glow = glow
        preferences.normalize()
    }

    /// Short secondary line on the style card: the effective typeface.
    public func blurb(_ l10n: L10n) -> String {
        if let custom = customFontFamily { return custom }
        return l10n.fontFamilyName(fontFamily)
    }

    /// Appearance-only template used to render the miniature preview card.
    public var samplePreferences: ClockPreferences {
        var preferences = ClockPreferences.standard
        apply(to: &preferences)
        preferences.use24Hour = true
        preferences.showSeconds = true
        preferences.blinkColon = false
        preferences.showDate = false
        preferences.showWeekday = false
        preferences.clockOpacity = 1
        preferences.lockPosition = false
        return preferences
    }

    /// True when every appearance field of the given preferences matches this style,
    /// regardless of which preset or style is currently selected.
    public func matchesAppearance(of preferences: ClockPreferences) -> Bool {
        var probe = preferences
        apply(to: &probe)
        probe.presetID = preferences.presetID
        probe.activeStyleID = preferences.activeStyleID
        return probe == preferences
    }
}
