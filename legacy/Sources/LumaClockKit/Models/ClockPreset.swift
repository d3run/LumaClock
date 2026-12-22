import Foundation

/// A curated appearance preset. Presets only touch appearance fields; time format,
/// visibility, behaviour and language settings stay exactly as the user left them.
public struct ClockPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let template: ClockPreferences

    public var usesLightBackdrop: Bool { template.textColor.isDark }

    public func name(_ l10n: L10n) -> String { l10n.presetName(id) }
    public func blurb(_ l10n: L10n) -> String { l10n.presetBlurb(id) }

    public func apply(to preferences: inout ClockPreferences) {
        preferences.presetID = id
        preferences.activeStyleID = nil
        preferences.textColor = template.textColor
        preferences.fontFamily = template.fontFamily
        preferences.customFontFamily = nil
        preferences.fontWeight = template.fontWeight
        preferences.fontSize = template.fontSize
        preferences.letterSpacing = template.letterSpacing
        preferences.backgroundStyle = template.backgroundStyle
        preferences.backgroundColor = template.backgroundColor
        preferences.backgroundOpacity = template.backgroundOpacity
        preferences.cornerRadius = template.cornerRadius
        preferences.dropShadow = template.dropShadow
        preferences.glow = template.glow
        preferences.normalize()
    }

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

    public static let all: [ClockPreset] = [
        ClockPreset(
            id: "mist",
            template: make(
                textColor: 0xF7F3EA,
                family: .rounded,
                weight: .semibold,
                fontSize: 32,
                tracking: 0.5,
                background: .glass,
                backgroundColor: 0x16181D,
                backgroundOpacity: 0.55,
                cornerRadius: 16,
                dropShadow: 0.22,
                glow: 0
            )
        ),
        ClockPreset(
            id: "minimal",
            template: make(
                textColor: 0xFFFFFF,
                family: .rounded,
                weight: .medium,
                fontSize: 32,
                tracking: 1.0,
                background: .transparent,
                backgroundColor: 0x16181D,
                backgroundOpacity: 0.55,
                cornerRadius: 16,
                dropShadow: 0.32,
                glow: 0
            )
        ),
        ClockPreset(
            id: "amber",
            template: make(
                textColor: 0xFFD38A,
                family: .avenirNext,
                weight: .semibold,
                fontSize: 32,
                tracking: 0.6,
                background: .transparent,
                backgroundColor: 0x16181D,
                backgroundOpacity: 0.55,
                cornerRadius: 16,
                dropShadow: 0.25,
                glow: 0.18
            )
        ),
        ClockPreset(
            id: "neon",
            template: make(
                textColor: 0x63F5C9,
                family: .rounded,
                weight: .bold,
                fontSize: 32,
                tracking: 1.2,
                background: .transparent,
                backgroundColor: 0x0B1416,
                backgroundOpacity: 0.55,
                cornerRadius: 16,
                dropShadow: 0,
                glow: 0.75
            )
        ),
        ClockPreset(
            id: "paper",
            template: make(
                textColor: 0xF4E7D3,
                family: .georgia,
                weight: .regular,
                fontSize: 33,
                tracking: 0.2,
                background: .solid,
                backgroundColor: 0x241F1B,
                backgroundOpacity: 0.94,
                cornerRadius: 10,
                dropShadow: 0.18,
                glow: 0
            )
        ),
        ClockPreset(
            id: "ink",
            template: make(
                textColor: 0x15161A,
                family: .dinAlternate,
                weight: .bold,
                fontSize: 32,
                tracking: 1.0,
                background: .transparent,
                backgroundColor: 0xFFFFFF,
                backgroundOpacity: 0.6,
                cornerRadius: 16,
                dropShadow: 0,
                glow: 0
            )
        )
    ]

    public static func preset(id: String) -> ClockPreset? {
        all.first { $0.id == id }
    }

    private static func make(
        textColor: UInt32,
        family: ClockFontFamily,
        weight: ClockFontWeight,
        fontSize: Double,
        tracking: Double,
        background: ClockBackgroundStyle,
        backgroundColor: UInt32,
        backgroundOpacity: Double,
        cornerRadius: Double,
        dropShadow: Double,
        glow: Double
    ) -> ClockPreferences {
        var preferences = ClockPreferences.standard
        preferences.presetID = nil
        preferences.textColor = RGBAColor(hex: textColor)
        preferences.fontFamily = family
        preferences.fontWeight = weight
        preferences.fontSize = fontSize
        preferences.letterSpacing = tracking
        preferences.backgroundStyle = background
        preferences.backgroundColor = RGBAColor(hex: backgroundColor)
        preferences.backgroundOpacity = backgroundOpacity
        preferences.cornerRadius = cornerRadius
        preferences.dropShadow = dropShadow
        preferences.glow = glow
        return preferences
    }
}
