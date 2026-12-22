import Combine
import XCTest
@testable import LumaClockKit

@MainActor
final class ClockPreferencesTests: XCTestCase {
    private func makeDefaults() -> (UserDefaults, String) {
        let suiteName = "LumaClockTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    func testFactoryDefaults() {
        let preferences = ClockPreferences.standard
        XCTAssertEqual(preferences.presetID, "mist")
        XCTAssertEqual(preferences.fontSize, 32)
        XCTAssertEqual(preferences.fontFamily, .rounded)
        XCTAssertEqual(preferences.fontWeight, .semibold)
        XCTAssertEqual(preferences.backgroundStyle, .glass)
        XCTAssertTrue(preferences.use24Hour)
        XCTAssertTrue(preferences.showSeconds)
        XCTAssertTrue(preferences.blinkColon)
        XCTAssertFalse(preferences.showDate)
        XCTAssertTrue(preferences.showWeekday)
        XCTAssertEqual(preferences.clockOpacity, 1)
        XCTAssertFalse(preferences.lockPosition)
        XCTAssertEqual(preferences.language, .english, "English must be the default language")
    }

    func testCodableRoundTripPreservesEverythingIncludingCustomPreset() throws {
        var preferences = ClockPreferences.standard
        preferences.presetID = nil
        preferences.fontSize = 77.5
        preferences.language = .simplifiedChinese
        preferences.textColor = RGBAColor(hex: 0x63F5C9)
        preferences.showDate = true
        preferences.lockPosition = true
        preferences.clockOpacity = 0.6

        let data = try JSONEncoder().encode(preferences)
        let decoded = try JSONDecoder().decode(ClockPreferences.self, from: data)
        XCTAssertEqual(decoded, preferences)
        XCTAssertNil(decoded.presetID)
        XCTAssertEqual(decoded.language, .simplifiedChinese)
    }

    func testDecodingLegacyPayloadWithoutLanguageDefaultsToEnglish() throws {
        var preferences = ClockPreferences.standard
        preferences.language = .simplifiedChinese
        let data = try JSONEncoder().encode(preferences)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "language")
        let legacyData = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(ClockPreferences.self, from: legacyData)
        XCTAssertEqual(decoded.language, .english)
    }

    func testNormalizationClampsRangesAndResolvesWeights() {
        var preferences = ClockPreferences.standard
        preferences.fontSize = 999
        preferences.letterSpacing = -99
        preferences.backgroundOpacity = 5
        preferences.cornerRadius = 100
        preferences.dropShadow = -1
        preferences.glow = 3
        preferences.clockOpacity = 0.01
        preferences.fontFamily = .dinAlternate
        preferences.fontWeight = .light
        preferences.presetID = "does-not-exist"
        preferences.normalize()

        XCTAssertEqual(preferences.fontSize, ClockLimits.fontSize.upperBound)
        XCTAssertEqual(preferences.letterSpacing, ClockLimits.letterSpacing.lowerBound)
        XCTAssertEqual(preferences.backgroundOpacity, ClockLimits.backgroundOpacity.upperBound)
        XCTAssertEqual(preferences.cornerRadius, ClockLimits.cornerRadius.upperBound)
        XCTAssertEqual(preferences.dropShadow, ClockLimits.shadowStrength.lowerBound)
        XCTAssertEqual(preferences.glow, ClockLimits.shadowStrength.upperBound)
        XCTAssertEqual(preferences.clockOpacity, ClockLimits.clockOpacity.lowerBound)
        XCTAssertEqual(preferences.fontWeight, .bold, "DIN Alternate only ships with Bold")
        XCTAssertNil(preferences.presetID)
    }

    func testFontFamiliesResolveOnlyAvailableWeights() {
        for family in ClockFontFamily.allCases {
            for weight in ClockFontWeight.allCases {
                let resolved = family.resolvedWeight(weight)
                XCTAssertTrue(family.availableWeights.contains(resolved), "\(family) \(weight) -> \(resolved)")
            }
        }
        XCTAssertEqual(ClockFontFamily.dinAlternate.availableWeights, [.bold])
        XCTAssertEqual(ClockFontFamily.futura.availableWeights, [.medium, .bold])
        XCTAssertEqual(ClockFontFamily.georgia.resolvedWeight(.light), .regular)
        XCTAssertEqual(ClockFontFamily.georgia.resolvedWeight(.semibold), .bold)
    }

    func testPresetApplicationOnlyTouchesAppearance() {
        var preferences = ClockPreferences.standard
        preferences.language = .simplifiedChinese
        preferences.use24Hour = false
        preferences.showSeconds = false
        preferences.showDate = true
        preferences.blinkColon = false
        preferences.clockOpacity = 0.7
        preferences.lockPosition = true

        let neon = ClockPreset.preset(id: "neon")!
        neon.apply(to: &preferences)

        XCTAssertEqual(preferences.presetID, "neon")
        XCTAssertEqual(preferences.textColor, RGBAColor(hex: 0x63F5C9))
        XCTAssertEqual(preferences.backgroundStyle, .transparent)
        XCTAssertEqual(preferences.glow, 0.75)
        // Untouched:
        XCTAssertEqual(preferences.language, .simplifiedChinese)
        XCTAssertFalse(preferences.use24Hour)
        XCTAssertFalse(preferences.showSeconds)
        XCTAssertTrue(preferences.showDate)
        XCTAssertFalse(preferences.blinkColon)
        XCTAssertEqual(preferences.clockOpacity, 0.7)
        XCTAssertTrue(preferences.lockPosition)
    }

    func testAllPresetsAreValidAndLocalized() {
        XCTAssertEqual(ClockPreset.all.count, 6)
        for preset in ClockPreset.all {
            XCTAssertNotNil(ClockPreset.preset(id: preset.id))
            XCTAssertEqual(preset.template.presetID, nil)
            for language in AppLanguage.allCases {
                let l10n = L10n(language)
                XCTAssertFalse(preset.name(l10n).isEmpty)
                XCTAssertFalse(preset.blurb(l10n).isEmpty)
            }
            var preferences = ClockPreferences.standard
            preset.apply(to: &preferences)
            XCTAssertTrue(preferences.matchesAppearance(of: preset), "\(preset.id) should match itself")
        }
        XCTAssertEqual(ClockPreset.preset(id: "mist")!.name(L10n(.english)), "Mist")
        XCTAssertEqual(ClockPreset.preset(id: "mist")!.name(L10n(.simplifiedChinese)), "晨雾")
        XCTAssertEqual(ClockPreset.preset(id: "ink")!.name(L10n(.english)), "Ink")
    }

    // MARK: - Store

    func testStoreManualAppearanceTweakClearsPresetButTimingAndBehaviourKeepIt() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertEqual(store.activePreset?.id, "mist")

        store.updateTiming { $0.showSeconds = false }
        XCTAssertEqual(store.preferences.presetID, "mist")
        XCTAssertFalse(store.preferences.showSeconds)

        store.updateBehavior { $0.clockOpacity = 0.8 }
        XCTAssertEqual(store.preferences.presetID, "mist")
        XCTAssertEqual(store.preferences.clockOpacity, 0.8)

        store.updateBehavior { $0.language = .simplifiedChinese }
        XCTAssertEqual(store.preferences.presetID, "mist")
        XCTAssertEqual(store.preferences.language, .simplifiedChinese)

        store.setFontSize(48)
        XCTAssertNil(store.preferences.presetID)
        XCTAssertNil(store.activePreset)
        XCTAssertEqual(store.preferences.fontSize, 48)

        // A no-op edit must not clear an active preset.
        store.apply(ClockPreset.preset(id: "neon")!)
        XCTAssertEqual(store.preferences.presetID, "neon")
        store.updateAppearance { $0.fontSize = store.preferences.fontSize }
        XCTAssertEqual(store.preferences.presetID, "neon")
    }

    func testStorePersistsAcrossInstances() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let first = ClockStore(defaults: defaults, key: "prefs")
        first.apply(ClockPreset.preset(id: "paper")!)
        first.updateBehavior { $0.language = .simplifiedChinese }
        first.setFontSize(54)

        let second = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertEqual(second.preferences.fontFamily, .georgia)
        XCTAssertEqual(second.preferences.fontSize, 54)
        XCTAssertEqual(second.preferences.language, .simplifiedChinese)
        XCTAssertNil(second.preferences.presetID)
    }

    func testResetToDefaultsKeepsLanguage() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        store.updateBehavior { $0.language = .simplifiedChinese }
        store.apply(ClockPreset.preset(id: "neon")!)
        store.setFontSize(90)
        store.updateTiming { $0.showDate = true }

        store.resetToDefaults()

        XCTAssertEqual(store.preferences.language, .simplifiedChinese)
        XCTAssertEqual(store.preferences.presetID, "mist")
        XCTAssertEqual(store.preferences.fontSize, 32)
        XCTAssertEqual(store.preferences.fontFamily, .rounded)
        XCTAssertFalse(store.preferences.showDate)
        XCTAssertFalse(store.preferences.lockPosition)
    }

    func testBuiltInPalettesAreUniqueAndCoverCorePresetColors() {
        for slot in ClockColorSlot.allCases {
            let colors = ColorPalette.builtInColors(for: slot)
            let keys = colors.map(\.hexString)
            XCTAssertEqual(Set(keys).count, keys.count, "\(slot) swatches must be unique")
            XCTAssertGreaterThanOrEqual(colors.count, 18, "\(slot) should offer a generous everyday palette")
        }
        let textKeys = Set(ColorPalette.textColors.map(\.hexString))
        XCTAssertTrue(textKeys.contains("#FFFFFF"), "Minimal text")
        XCTAssertTrue(textKeys.contains("#F7F3EA"), "Mist text")
        XCTAssertTrue(textKeys.contains("#FFD38A"), "Amber text")
        XCTAssertTrue(textKeys.contains("#63F5C9"), "Neon text")
        XCTAssertTrue(textKeys.contains("#15161A"), "Ink text")
        XCTAssertTrue(textKeys.contains("#FF3B30"), "red")
        XCTAssertTrue(textKeys.contains("#007AFF"), "blue")

        let fillKeys = Set(ColorPalette.backgroundColors.map(\.hexString))
        XCTAssertTrue(fillKeys.contains("#16181D"), "Mist fill")
        XCTAssertTrue(fillKeys.contains("#0B1416"), "Neon fill")
        XCTAssertTrue(fillKeys.contains("#241F1B"), "Paper fill")
        XCTAssertTrue(fillKeys.contains("#FFFFFF"), "Ink fill")
    }

    // MARK: - Recent custom colors

    func testRecentColorsAppendDedupeAndCapAtTwenty() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertTrue(store.preferences.recentTextColors.isEmpty)
        XCTAssertTrue(store.preferences.recentBackgroundColors.isEmpty)

        let custom = RGBAColor(hex: 0x12AB34)
        store.updateAppearance { $0.textColor = custom }
        store.rememberRecentColor(custom, for: .text)
        XCTAssertEqual(store.preferences.recentTextColors, [custom])

        // Built-in swatches are never duplicated into the recent list.
        for builtIn in ColorPalette.textColors {
            store.rememberRecentColor(builtIn, for: .text)
        }
        XCTAssertEqual(store.preferences.recentTextColors, [custom])

        // Text and background rows keep independent histories.
        let customBackground = RGBAColor(hex: 0x203040)
        store.rememberRecentColor(customBackground, for: .background)
        XCTAssertEqual(store.preferences.recentTextColors, [custom])
        XCTAssertEqual(store.preferences.recentBackgroundColors, [customBackground])

        // Only the 20 most recent colors are kept, oldest first.
        var generated: [RGBAColor] = []
        for index in 0..<25 {
            let color = RGBAColor(hex: UInt32(0x100000 + index * 0x010101))
            generated.append(color)
            store.rememberRecentColor(color, for: .text)
        }
        XCTAssertEqual(store.preferences.recentTextColors, Array(generated.suffix(20)))
        XCTAssertEqual(store.preferences.recentTextColors.count, ClockLimits.recentColors)

        // Re-picking a saved color moves it to the end instead of duplicating it.
        let revived = generated[8]
        store.rememberRecentColor(revived, for: .text)
        XCTAssertEqual(store.preferences.recentTextColors.count, 20)
        XCTAssertEqual(store.preferences.recentTextColors.last, revived)
        XCTAssertEqual(store.preferences.recentTextColors.filter { $0 == revived }.count, 1)

        // Saving history is not an appearance edit, so it must not clear the preset.
        store.apply(ClockPreset.preset(id: "neon")!)
        store.rememberRecentColor(RGBAColor(hex: 0x445566), for: .text)
        XCTAssertEqual(store.preferences.presetID, "neon")

        // History survives a restart and a reset to defaults.
        let recents = store.preferences.recentTextColors
        let backgroundRecents = store.preferences.recentBackgroundColors
        let reloaded = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertEqual(reloaded.preferences.recentTextColors, recents)
        XCTAssertEqual(reloaded.preferences.recentBackgroundColors, backgroundRecents)

        reloaded.updateBehavior { $0.language = .simplifiedChinese }
        reloaded.resetToDefaults()
        XCTAssertEqual(reloaded.preferences.language, .simplifiedChinese)
        XCTAssertEqual(reloaded.preferences.recentTextColors, recents)
        XCTAssertEqual(reloaded.preferences.recentBackgroundColors, backgroundRecents)
        XCTAssertEqual(reloaded.preferences.presetID, "mist")
    }

    func testNormalizationTrimsRecentColorHistory() {
        var preferences = ClockPreferences.standard
        preferences.recentTextColors = (0..<30).map { RGBAColor(hex: UInt32(0x100000 + $0 * 0x010101)) }
        preferences.recentTextColors.append(preferences.recentTextColors[25])
        preferences.recentBackgroundColors = [RGBAColor(hex: 0x111111), RGBAColor(hex: 0x111111), RGBAColor(hex: 0x222222)]
        preferences.normalize()

        XCTAssertEqual(preferences.recentTextColors.count, ClockLimits.recentColors)
        XCTAssertEqual(preferences.recentTextColors.last?.hexString, "#291919")
        XCTAssertEqual(Set(preferences.recentTextColors.map(\.hexString)).count, ClockLimits.recentColors)
        XCTAssertEqual(preferences.recentBackgroundColors.map(\.hexString), ["#111111", "#222222"])
    }

    func testDecodingLegacyPayloadWithoutRecentColorsDefaultsToEmpty() throws {
        var preferences = ClockPreferences.standard
        preferences.recentTextColors = [RGBAColor(hex: 0x123456)]
        let data = try JSONEncoder().encode(preferences)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "recentTextColors")
        object.removeValue(forKey: "recentBackgroundColors")
        let legacyData = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(ClockPreferences.self, from: legacyData)
        XCTAssertTrue(decoded.recentTextColors.isEmpty)
        XCTAssertTrue(decoded.recentBackgroundColors.isEmpty)
    }

    func testRecentColorCanBeRemovedWithoutTouchingCurrentColorOrPreset() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        let first = RGBAColor(hex: 0x112233)
        let second = RGBAColor(hex: 0x445566)
        let third = RGBAColor(hex: 0x778899)
        for color in [first, second, third] {
            store.rememberRecentColor(color, for: .text)
        }
        let background = RGBAColor(hex: 0x0A0B0C)
        store.rememberRecentColor(background, for: .background)

        store.updateAppearance { $0.textColor = second }
        // The color currently in use stays pinned in its swatch row.
        store.removeRecentColor(second, for: .text)
        XCTAssertEqual(store.preferences.recentTextColors, [first, second, third])
        XCTAssertEqual(store.preferences.textColor, second)

        store.updateAppearance { $0.textColor = first }
        store.removeRecentColor(second, for: .text)
        XCTAssertEqual(store.preferences.recentTextColors, [first, third])
        XCTAssertEqual(store.preferences.textColor, first, "removing a swatch must not change the clock's color")
        XCTAssertEqual(store.preferences.recentBackgroundColors, [background], "background history is unaffected")
        XCTAssertNil(store.preferences.presetID)

        // Built-in colors are never stored in history, so removal is a no-op for them.
        store.removeRecentColor(ColorPalette.textColors[0], for: .text)
        XCTAssertEqual(store.preferences.recentTextColors, [first, third])

        // Saved colors can still be picked and re-added after removal.
        store.rememberRecentColor(second, for: .text)
        XCTAssertEqual(store.preferences.recentTextColors, [first, third, second])
    }

    func testRGBAndHexInputParsing() {
        let color = RGBInput.color(red: "255", green: "128", blue: "0")
        XCTAssertNotNil(color)
        XCTAssertEqual(color?.hexString, "#FF8000")
        XCTAssertEqual(color?.red ?? 0, 1, accuracy: 0.0001)
        XCTAssertEqual(color?.green ?? 0, 128.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(color?.blue ?? 1, 0, accuracy: 0.0001)

        // Whitespace is tolerated, partial or out-of-range input is rejected.
        XCTAssertEqual(RGBInput.channel(" 64 "), 64)
        XCTAssertNil(RGBInput.channel("256"))
        XCTAssertNil(RGBInput.channel("-1"))
        XCTAssertNil(RGBInput.channel(""))
        XCTAssertNil(RGBInput.channel("12a"))
        XCTAssertNil(RGBInput.color(red: "12", green: "", blue: "34"))

        // Hex accepts with/without '#' and 3-digit shorthand.
        XCTAssertEqual(RGBInput.color(hex: "#FF8000")?.hexString, "#FF8000")
        XCTAssertEqual(RGBInput.color(hex: "ff8000")?.hexString, "#FF8000")
        XCTAssertEqual(RGBInput.color(hex: " f80 ")?.hexString, "#FF8800")
        XCTAssertNil(RGBInput.color(hex: "#12345"))
        XCTAssertNil(RGBInput.color(hex: "GGGGGG"))

        // While typing, only a complete 6-digit value is applied, so prefixes such as
        // "f80" or "FF0" are not treated as shorthand and rewritten mid-edit.
        XCTAssertNil(RGBInput.exactColor(hex: "f80"))
        XCTAssertNil(RGBInput.exactColor(hex: "FF0"))
        XCTAssertNil(RGBInput.exactColor(hex: "#FF5"))
        XCTAssertNil(RGBInput.exactColor(hex: "FF5A5F0"))
        XCTAssertEqual(RGBInput.exactColor(hex: "ff5a5f")?.hexString, "#FF5A5F")
        XCTAssertEqual(RGBInput.exactColor(hex: "#FF5A5F")?.hexString, "#FF5A5F")
        XCTAssertEqual(RGBInput.exactColor(hex: " FF5A5F ")?.hexString, "#FF5A5F")
        // Typing "FF5A5F" one character at a time only produces a color on the last key.
        let typed = "FF5A5F"
        let applied = (1...typed.count).compactMap { RGBInput.exactColor(hex: String(typed.prefix($0))) }
        XCTAssertEqual(applied.count, 1)
        XCTAssertEqual(applied.first?.hexString, "#FF5A5F")
    }

    // MARK: - System fonts

    func testSystemFontCatalogResolvesInstalledFamilies() {
        let families = SystemFontCatalog.families
        XCTAssertGreaterThan(families.count, 20, "macOS always ships dozens of font families")
        XCTAssertEqual(families, families.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        XCTAssertEqual(SystemFontCatalog.families(matching: ""), families)
        XCTAssertTrue(SystemFontCatalog.families(matching: "zzzz-no-such-font").isEmpty)

        let family = SystemFontCatalog.isAvailable("Menlo") ? "Menlo" : families[0]
        XCTAssertTrue(SystemFontCatalog.isAvailable(family))
        let weights = SystemFontCatalog.availableWeights(for: family)
        XCTAssertFalse(weights.isEmpty)
        for weight in ClockFontWeight.allCases {
            XCTAssertTrue(weights.contains(SystemFontCatalog.resolvedWeight(weight, for: family)), "\(family) \(weight)")
        }
        let font = SystemFontCatalog.nsFont(family: family, size: 24, weight: .bold)
        XCTAssertEqual(font.familyName, family)

        if SystemFontCatalog.isAvailable("Menlo") {
            XCTAssertEqual(SystemFontCatalog.availableWeights(for: "Menlo"), [.regular, .bold])
            XCTAssertEqual(SystemFontCatalog.resolvedWeight(.light, for: "Menlo"), .regular)
            XCTAssertEqual(SystemFontCatalog.resolvedWeight(.semibold, for: "Menlo"), .bold)
            XCTAssertTrue(SystemFontCatalog.families(matching: "men").contains("Menlo"))
            XCTAssertTrue(SystemFontCatalog.families(matching: "MENLO").contains("Menlo"))
        }
        if SystemFontCatalog.isAvailable("DIN Alternate") {
            XCTAssertTrue(SystemFontCatalog.isSingleWeight("DIN Alternate"))
            XCTAssertEqual(SystemFontCatalog.resolvedWeight(.light, for: "DIN Alternate"), .bold)
        }
    }

    func testSelectingSystemFontOverridesPresetAndPersists() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let family = SystemFontCatalog.isAvailable("Menlo") ? "Menlo" : SystemFontCatalog.families[0]
        let store = ClockStore(defaults: defaults, key: "prefs")
        store.selectSystemFont(family)

        XCTAssertEqual(store.preferences.customFontFamily, family)
        XCTAssertTrue(store.preferences.usesSystemFont)
        XCTAssertNil(store.preferences.presetID, "a system font is a custom look")
        XCTAssertTrue(SystemFontCatalog.availableWeights(for: family).contains(store.preferences.fontWeight))
        XCTAssertEqual(store.preferences.availableFontWeights, SystemFontCatalog.availableWeights(for: family))
        XCTAssertEqual(store.preferences.font(size: 24).familyName, family)

        // The override survives a restart.
        let reloaded = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertEqual(reloaded.preferences.customFontFamily, family)
        XCTAssertEqual(reloaded.preferences.font(size: 24).familyName, family)

        // Unknown family names are ignored instead of breaking the clock font.
        reloaded.selectSystemFont("Definitely Not An Installed Font")
        XCTAssertEqual(reloaded.preferences.customFontFamily, family)

        // Applying a curated preset clears the system font override.
        reloaded.apply(ClockPreset.preset(id: "neon")!)
        XCTAssertNil(reloaded.preferences.customFontFamily)
        XCTAssertFalse(reloaded.preferences.usesSystemFont)
        XCTAssertEqual(reloaded.preferences.fontFamily, .rounded)
        XCTAssertEqual(reloaded.preferences.font(size: 24).familyName, reloaded.preferences.fontFamily.nsFont(size: 24, weight: reloaded.preferences.fontWeight).familyName)

        // Clearing the override returns to the preset family (the look stays custom).
        reloaded.selectSystemFont(family)
        reloaded.clearSystemFont()
        XCTAssertNil(reloaded.preferences.customFontFamily)
        XCTAssertEqual(reloaded.preferences.fontFamily, .rounded)
        XCTAssertNil(reloaded.preferences.presetID)
    }

    func testNormalizationDropsUninstalledSystemFontAndTrimsNames() {
        var preferences = ClockPreferences.standard
        preferences.customFontFamily = "Definitely Not An Installed Font"
        preferences.normalize()
        XCTAssertNil(preferences.customFontFamily)
        XCTAssertEqual(preferences.fontWeight, .semibold, "falls back to the preset family's weights")

        if SystemFontCatalog.isAvailable("Menlo") {
            var trimmed = ClockPreferences.standard
            trimmed.customFontFamily = "  Menlo  "
            trimmed.normalize()
            XCTAssertEqual(trimmed.customFontFamily, "Menlo")
            XCTAssertEqual(trimmed.availableFontWeights, [.regular, .bold])
        }

        var blank = ClockPreferences.standard
        blank.customFontFamily = "   "
        blank.normalize()
        XCTAssertNil(blank.customFontFamily)
    }

    // MARK: - Recent system fonts

    func testRecentSystemFontsRecordDedupeRemoveAndSurviveReset() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let families = Array(SystemFontCatalog.families.prefix(3))
        XCTAssertEqual(families.count, 3)

        let store = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertTrue(store.recentSystemFonts.isEmpty)

        store.selectSystemFont(families[0])
        store.selectSystemFont(families[1])
        store.selectSystemFont(families[2])
        XCTAssertEqual(store.preferences.recentSystemFonts, families, "oldest first, newest last")
        XCTAssertEqual(store.recentSystemFonts, families)

        // Picking a saved font again moves it to the end instead of duplicating it.
        store.selectSystemFont(families[0])
        XCTAssertEqual(store.preferences.recentSystemFonts, [families[1], families[2], families[0]])
        XCTAssertEqual(store.preferences.customFontFamily, families[0])

        // Curated presets drop the system font override but keep the history.
        store.apply(ClockPreset.preset(id: "mist")!)
        XCTAssertNil(store.preferences.customFontFamily)
        XCTAssertEqual(store.preferences.recentSystemFonts, [families[1], families[2], families[0]])

        // Removing a chip only edits the history, never the active font.
        store.selectSystemFont(families[1])
        store.removeRecentFont(families[2])
        XCTAssertEqual(store.preferences.recentSystemFonts, [families[0], families[1]])
        XCTAssertEqual(store.preferences.customFontFamily, families[1])

        // Unknown families never enter the history.
        store.selectSystemFont("Definitely Not An Installed Font")
        XCTAssertEqual(store.preferences.recentSystemFonts, [families[0], families[1]])

        // History survives a restart and a factory reset.
        let reloaded = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertEqual(reloaded.recentSystemFonts, [families[0], families[1]])
        reloaded.resetToDefaults()
        XCTAssertEqual(reloaded.recentSystemFonts, [families[0], families[1]])
        XCTAssertNil(reloaded.preferences.customFontFamily)
    }

    func testRecentSystemFontsCapAtTwentyKeepingNewest() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let families = Array(SystemFontCatalog.families.prefix(ClockLimits.recentFonts + 3))
        XCTAssertGreaterThan(families.count, ClockLimits.recentFonts, "macOS ships well over 20 families")

        let store = ClockStore(defaults: defaults, key: "prefs")
        for family in families { store.rememberRecentFont(family) }
        XCTAssertEqual(store.preferences.recentSystemFonts.count, ClockLimits.recentFonts)
        XCTAssertEqual(store.preferences.recentSystemFonts, Array(families.suffix(ClockLimits.recentFonts)))
        XCTAssertNil(store.preferences.customFontFamily, "remembering history never changes the active font")
        XCTAssertEqual(store.preferences.presetID, "mist", "history is metadata and keeps the active preset")
    }

    func testNormalizationSanitizesRecentFonts() {
        var preferences = ClockPreferences.standard
        var names = (0..<25).map { "Font \($0)" }
        names.append("  Font 12  ")
        preferences.recentSystemFonts = names
        preferences.normalize()
        XCTAssertEqual(preferences.recentSystemFonts.count, ClockLimits.recentFonts)
        XCTAssertEqual(preferences.recentSystemFonts.last, "Font 12", "trimmed duplicate moves to the end")
        XCTAssertEqual(Set(preferences.recentSystemFonts).count, ClockLimits.recentFonts)
        XCTAssertEqual(preferences.recentSystemFonts.first, "Font 5")
    }

    func testDecodingLegacyPayloadWithoutRecentFontsDefaultsToEmpty() throws {
        var preferences = ClockPreferences.standard
        preferences.recentSystemFonts = ["Menlo"]
        let data = try JSONEncoder().encode(preferences)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "recentSystemFonts")
        let legacyData = try JSONSerialization.data(withJSONObject: object)
        let decoded = try JSONDecoder().decode(ClockPreferences.self, from: legacyData)
        XCTAssertTrue(decoded.recentSystemFonts.isEmpty)
    }

    // MARK: - Saved styles

    func testSaveCurrentAsStyleCapturesLookAndSwitchesBack() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        store.updateBehavior { $0.language = .simplifiedChinese }
        store.updateTiming { $0.showDate = true }
        store.updateBehavior { $0.clockOpacity = 0.8 }
        store.updateAppearance {
            $0.textColor = RGBAColor(hex: 0xFF8A3D)
            $0.fontFamily = .georgia
            $0.fontWeight = .bold
            $0.fontSize = 44
            $0.letterSpacing = 1.2
            $0.backgroundStyle = .solid
            $0.backgroundColor = RGBAColor(hex: 0x1F2A36)
            $0.backgroundOpacity = 0.9
            $0.cornerRadius = 20
            $0.glow = 0.4
        }
        let systemPick = SystemFontCatalog.isAvailable("Menlo") ? "Menlo" : SystemFontCatalog.families[0]
        store.selectSystemFont(systemPick)

        let position = SavedStylePosition(x: 120, y: 240)
        let style = store.saveCurrentAsStyle(name: "  Sunset  ", position: position)
        XCTAssertEqual(style?.name, "Sunset", "names are trimmed")
        XCTAssertEqual(store.preferences.savedStyles.count, 1)
        XCTAssertEqual(store.preferences.activeStyleID, style?.id)
        XCTAssertEqual(store.activeSavedStyle?.id, style?.id)
        XCTAssertNil(store.preferences.presetID)
        XCTAssertEqual(style?.position, position)
        XCTAssertEqual(style?.textColor, RGBAColor(hex: 0xFF8A3D))
        XCTAssertEqual(style?.fontFamily, .georgia)
        XCTAssertEqual(style?.customFontFamily, systemPick)
        XCTAssertEqual(style?.fontSize, 44)
        XCTAssertEqual(style?.glow, 0.4)

        // Blank names never create a style.
        XCTAssertNil(store.saveCurrentAsStyle(name: "   "))
        XCTAssertEqual(store.preferences.savedStyles.count, 1)

        // Switching to a curated preset deselects the saved style...
        store.apply(ClockPreset.preset(id: "neon")!)
        XCTAssertEqual(store.preferences.presetID, "neon")
        XCTAssertNil(store.preferences.activeStyleID)
        XCTAssertEqual(store.preferences.fontFamily, .rounded)
        XCTAssertNil(store.preferences.customFontFamily)

        // ...and applying the saved style brings the whole look back.
        store.apply(style!)
        XCTAssertEqual(store.preferences.activeStyleID, style?.id)
        XCTAssertNil(store.preferences.presetID)
        XCTAssertEqual(store.preferences.textColor, RGBAColor(hex: 0xFF8A3D))
        XCTAssertEqual(store.preferences.fontFamily, .georgia)
        XCTAssertEqual(store.preferences.customFontFamily, systemPick)
        XCTAssertEqual(store.preferences.fontWeight, .bold)
        XCTAssertEqual(store.preferences.fontSize, 44)
        XCTAssertEqual(store.preferences.letterSpacing, 1.2)
        XCTAssertEqual(store.preferences.backgroundStyle, .solid)
        XCTAssertEqual(store.preferences.backgroundColor, RGBAColor(hex: 0x1F2A36))
        XCTAssertEqual(store.preferences.backgroundOpacity, 0.9)
        XCTAssertEqual(store.preferences.cornerRadius, 20)
        XCTAssertEqual(store.preferences.glow, 0.4)
        // Time, behaviour and language are never touched by a style.
        XCTAssertEqual(store.preferences.language, .simplifiedChinese)
        XCTAssertTrue(store.preferences.showDate)
        XCTAssertEqual(store.preferences.clockOpacity, 0.8)

        // Saved styles, the active selection and the captured position survive a restart.
        let reloaded = ClockStore(defaults: defaults, key: "prefs")
        XCTAssertEqual(reloaded.preferences.savedStyles, store.preferences.savedStyles)
        XCTAssertEqual(reloaded.preferences.activeStyleID, style?.id)
        XCTAssertEqual(reloaded.activeSavedStyle?.position, position)
        XCTAssertEqual(reloaded.preferences.fontSize, 44)
    }

    func testEditingOrSelectingPresetClearsActiveSavedStyle() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        store.updateAppearance { $0.textColor = RGBAColor(hex: 0x12AB34) }
        let style = store.saveCurrentAsStyle(name: "Green")!
        XCTAssertEqual(store.preferences.activeStyleID, style.id)

        // A no-op edit keeps the style selected.
        store.updateAppearance { $0.fontSize = store.preferences.fontSize }
        XCTAssertEqual(store.preferences.activeStyleID, style.id)

        store.setFontSize(50)
        XCTAssertNil(store.preferences.activeStyleID)
        XCTAssertNil(store.preferences.presetID)

        store.apply(style)
        XCTAssertEqual(store.preferences.activeStyleID, style.id)
        store.selectSystemFont(SystemFontCatalog.isAvailable("Menlo") ? "Menlo" : SystemFontCatalog.families[0])
        XCTAssertNil(store.preferences.activeStyleID, "picking a system font is a custom look")

        store.apply(style)
        store.apply(ClockPreset.preset(id: "mist")!)
        XCTAssertNil(store.preferences.activeStyleID)
        XCTAssertEqual(store.preferences.presetID, "mist")
    }

    func testUpdateStyleReplacesLookInPlace() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        store.updateAppearance {
            $0.textColor = RGBAColor(hex: 0x224466)
            $0.fontSize = 30
        }
        let style = store.saveCurrentAsStyle(name: "Dusk", position: SavedStylePosition(x: 40, y: 60))!
        store.apply(ClockPreset.preset(id: "neon")!)
        store.updateAppearance {
            $0.textColor = RGBAColor(hex: 0xAA3300)
            $0.fontSize = 44
            $0.glow = 0.7
        }

        let newPosition = SavedStylePosition(x: 120, y: 80)
        XCTAssertTrue(store.updateStyle(id: style.id, position: newPosition))
        XCTAssertEqual(store.preferences.savedStyles.count, 1, "updating never adds a second style")
        let updated = store.preferences.savedStyles[0]
        XCTAssertEqual(updated.id, style.id, "the style keeps its id")
        XCTAssertEqual(updated.name, "Dusk", "the style keeps its name")
        XCTAssertEqual(updated.textColor, RGBAColor(hex: 0xAA3300))
        XCTAssertEqual(updated.fontSize, 44)
        XCTAssertEqual(updated.glow, 0.7, accuracy: 0.0001)
        XCTAssertEqual(updated.position, newPosition)
        XCTAssertEqual(store.preferences.activeStyleID, style.id, "updating selects the style")
        XCTAssertNil(store.preferences.presetID)

        // The refreshed look is what comes back when the style is applied again.
        store.apply(ClockPreset.preset(id: "mist")!)
        store.apply(updated)
        XCTAssertEqual(store.preferences.textColor, RGBAColor(hex: 0xAA3300))
        XCTAssertEqual(store.preferences.fontSize, 44)

        XCTAssertFalse(store.updateStyle(id: "missing"))
        XCTAssertEqual(store.preferences.savedStyles.count, 1)
        XCTAssertTrue(store.updateStyle(id: style.id, position: nil))
        XCTAssertNil(store.preferences.savedStyles[0].position, "a nil position clears the saved spot")
    }

    func testRenameDeleteAndCapSavedStyles() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        var lastStyle: SavedStyle?
        for index in 0..<(ClockLimits.savedStyles + 2) {
            store.updateAppearance { $0.textColor = RGBAColor(hex: UInt32(0x100000 + index * 0x010101)) }
            lastStyle = store.saveCurrentAsStyle(name: "Style \(index)")
        }
        XCTAssertEqual(store.preferences.savedStyles.count, ClockLimits.savedStyles)
        XCTAssertEqual(store.preferences.savedStyles.first?.name, "Style 2", "oldest styles are dropped first")
        XCTAssertEqual(store.preferences.savedStyles.last?.name, "Style \(ClockLimits.savedStyles + 1)")
        XCTAssertEqual(store.preferences.activeStyleID, lastStyle?.id)

        XCTAssertTrue(store.renameStyle(id: lastStyle!.id, to: "  Renamed  "))
        XCTAssertEqual(store.preferences.savedStyles.last?.name, "Renamed")
        XCTAssertFalse(store.renameStyle(id: lastStyle!.id, to: "   "), "blank names are rejected")
        XCTAssertFalse(store.renameStyle(id: "missing", to: "Nope"))
        XCTAssertEqual(store.preferences.savedStyles.last?.name, "Renamed")

        let activeColor = store.preferences.textColor
        store.deleteStyle(id: lastStyle!.id)
        XCTAssertEqual(store.preferences.savedStyles.count, ClockLimits.savedStyles - 1)
        XCTAssertNil(store.preferences.activeStyleID, "deleting the active style deselects it")
        XCTAssertEqual(store.preferences.textColor, activeColor, "the clock keeps its current look")
        store.deleteStyle(id: "missing")
        XCTAssertEqual(store.preferences.savedStyles.count, ClockLimits.savedStyles - 1)
    }

    func testNormalizationSanitizesSavedStylesAndActiveID() {
        var preferences = ClockPreferences.standard
        preferences.presetID = nil
        var empty = SavedStyle(name: "  ", preferences: preferences)
        empty.id = "empty"
        var valid = SavedStyle(name: "  Dusk  ", preferences: preferences)
        valid.id = "dusk"
        var duplicate = SavedStyle(name: "  Older Dusk  ", preferences: preferences)
        duplicate.id = "dusk"
        duplicate.fontSize = 999
        duplicate.glow = 5
        preferences.savedStyles = [empty, valid, duplicate]
        preferences.activeStyleID = "missing"
        preferences.normalize()

        XCTAssertEqual(preferences.savedStyles.count, 1, "blank names are dropped and duplicate ids collapse")
        XCTAssertEqual(preferences.savedStyles.first?.name, "Older Dusk", "the newest entry with a duplicate id wins")
        XCTAssertEqual(preferences.savedStyles.first?.fontSize, ClockLimits.fontSize.upperBound)
        XCTAssertEqual(preferences.savedStyles.first?.glow, ClockLimits.shadowStrength.upperBound)
        XCTAssertNil(preferences.activeStyleID, "stale active style ids are cleared")

        preferences.activeStyleID = "dusk"
        preferences.normalize()
        XCTAssertEqual(preferences.activeStyleID, "dusk")

        // A curated preset and a saved style can never both be selected.
        preferences.presetID = "mist"
        preferences.normalize()
        XCTAssertNil(preferences.activeStyleID)
        XCTAssertEqual(preferences.presetID, "mist")
    }

    func testDecodingLegacyPayloadWithoutSavedStylesDefaultsToEmpty() throws {
        var preferences = ClockPreferences.standard
        preferences.savedStyles = [SavedStyle(name: "Dusk", preferences: preferences)]
        let data = try JSONEncoder().encode(preferences)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "savedStyles")
        object.removeValue(forKey: "activeStyleID")
        let legacyData = try JSONSerialization.data(withJSONObject: object)
        let decoded = try JSONDecoder().decode(ClockPreferences.self, from: legacyData)
        XCTAssertTrue(decoded.savedStyles.isEmpty)
        XCTAssertNil(decoded.activeStyleID)
    }

    func testResetKeepsSavedStylesButClearsSelection() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ClockStore(defaults: defaults, key: "prefs")
        store.updateAppearance { $0.textColor = RGBAColor(hex: 0x63F5C9) }
        store.saveCurrentAsStyle(name: "Mint")
        XCTAssertEqual(store.preferences.savedStyles.count, 1)
        XCTAssertNotNil(store.preferences.activeStyleID)

        store.resetToDefaults()
        XCTAssertEqual(store.preferences.savedStyles.map(\.name), ["Mint"])
        XCTAssertNil(store.preferences.activeStyleID)
        XCTAssertEqual(store.preferences.presetID, "mist")
    }

    func testSavedStyleSamplePreferencesAndBackdrop() {
        var source = ClockPreferences.standard
        source.textColor = RGBAColor(hex: 0x15161A)
        source.fontFamily = .didot
        source.fontSize = 52
        source.backgroundStyle = .solid
        let style = SavedStyle(name: "Ink Serif", preferences: source)
        XCTAssertTrue(style.usesLightBackdrop, "dark text pairs with a light preview backdrop")
        XCTAssertEqual(style.blurb(L10n(.english)), "Didot")

        let sample = style.samplePreferences
        XCTAssertEqual(sample.textColor, RGBAColor(hex: 0x15161A))
        XCTAssertEqual(sample.fontFamily, .didot)
        XCTAssertEqual(sample.fontSize, 52)
        XCTAssertTrue(sample.showSeconds)
        XCTAssertFalse(sample.showDate)
        XCTAssertTrue(style.matchesAppearance(of: sample))
        XCTAssertFalse(style.matchesAppearance(of: .standard))
    }

    // MARK: - Ticker gating

    func testTickerSkipsPublishesWhenVisibleOutputIsUnchanged() {
        let ticker = ClockTicker(now: Date(timeIntervalSince1970: 0), autostart: false)
        var published: [Date] = []
        let cancellable = ticker.$now.dropFirst().sink { published.append($0) }
        defer { cancellable.cancel() }

        // Gate: only the displayed minute matters (simulates seconds hidden).
        ticker.tickKey = { date in String(Int(date.timeIntervalSince1970 / 60)) }
        ticker.processTick(at: Date(timeIntervalSince1970: 60))
        ticker.processTick(at: Date(timeIntervalSince1970: 75))
        XCTAssertEqual(published.count, 1, "same minute must not republish")
        ticker.processTick(at: Date(timeIntervalSince1970: 120))
        XCTAssertEqual(published.count, 2, "new minute publishes")

        // Without a gate every tick publishes.
        let ungated = ClockTicker(now: Date(timeIntervalSince1970: 0), autostart: false)
        var ungatedCount = 0
        let ungatedCancellable = ungated.$now.dropFirst().sink { _ in ungatedCount += 1 }
        defer { ungatedCancellable.cancel() }
        ungated.processTick(at: Date(timeIntervalSince1970: 1))
        ungated.processTick(at: Date(timeIntervalSince1970: 2))
        XCTAssertEqual(ungatedCount, 2)
    }

    func testTickerAlignsFiresToWallClockBoundaries() {
        let nextSecond = ClockTicker.nextFireDate(after: Date(timeIntervalSince1970: 100.3), interval: 1)
        XCTAssertEqual(nextSecond.timeIntervalSince1970, 101, accuracy: 0.0001)
        let nextMinute = ClockTicker.nextFireDate(after: Date(timeIntervalSince1970: 100.3), interval: 60)
        XCTAssertEqual(nextMinute.timeIntervalSince1970, 120, accuracy: 0.0001)
        // A clock exactly on a boundary still schedules the following one, never "now".
        let onBoundary = ClockTicker.nextFireDate(after: Date(timeIntervalSince1970: 120), interval: 60)
        XCTAssertEqual(onBoundary.timeIntervalSince1970, 180, accuracy: 0.0001)
    }

    @MainActor
    func testFaceSceneScalesProportionallyWithFontSize() {
        var small = ClockPreferences.standard
        small.fontSize = 32
        var large = small
        large.fontSize = 64
        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(), preferences: small)
        let smallScene = ClockFaceScene(preferences: small, display: display, metrics: ClockMetrics(preferences: small))
        let largeScene = ClockFaceScene(preferences: large, display: display, metrics: ClockMetrics(preferences: large))
        XCTAssertEqual(largeScene.size.width / smallScene.size.width, 2, accuracy: 0.03)
        XCTAssertEqual(largeScene.size.height / smallScene.size.height, 2, accuracy: 0.03)
        XCTAssertEqual(smallScene.digits.count + smallScene.colons.count, 8)
        XCTAssertEqual(smallScene.pillRect.width + smallScene.metrics.margin * 2, smallScene.size.width, accuracy: 0.001)
    }

    // MARK: - Localization

    func testLocalizationDefaultsAndKeyCopy() {
        let en = L10n(.english)
        let zh = L10n(.simplifiedChinese)

        XCTAssertEqual(en.tabAppearance, "Appearance")
        XCTAssertEqual(en.tabTypography, "Typography")
        XCTAssertEqual(en.tabTime, "Time")
        XCTAssertEqual(en.tabGeneral, "General")
        XCTAssertEqual(zh.tabAppearance, "外观")
        XCTAssertEqual(zh.tabGeneral, "通用")

        XCTAssertEqual(en.format24, "24-hour")
        XCTAssertEqual(zh.format24, "24 小时制")
        XCTAssertEqual(en.hintResize, "Drag edges to resize")
        XCTAssertEqual(zh.hintResize, "拖动四边或四角缩放")
        XCTAssertEqual(en.settingsWindowTitle, "LumaClock Settings")
        XCTAssertEqual(zh.settingsWindowTitle, "LumaClock 设置")
    }

    func testFontNamesAndWeightsAreLocalized() {
        let en = L10n(.english)
        let zh = L10n(.simplifiedChinese)
        XCTAssertEqual(en.fontFamilyName(.rounded), "System Rounded")
        XCTAssertEqual(zh.fontFamilyName(.rounded), "系统圆体")
        XCTAssertEqual(en.fontFamilyName(.avenirNext), "Avenir Next")
        XCTAssertEqual(zh.fontFamilyName(.avenirNext), "Avenir Next")
        XCTAssertEqual(en.fontWeightName(.semibold), "Semibold")
        XCTAssertEqual(zh.fontWeightName(.semibold), "半粗")
        XCTAssertEqual(en.percentValue(0.555), "56%")
        XCTAssertEqual(en.pointValue(32.4), "32 pt")
        XCTAssertEqual(en.trackingValue(0.5), "+0.5 pt")
    }
}
