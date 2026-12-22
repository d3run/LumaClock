import Foundation
import SwiftUI

/// Single source of truth for every preference. Persists to UserDefaults as JSON.
@MainActor
public final class ClockStore: ObservableObject {
    nonisolated public static let defaultsKey = "LumaClock.preferences.v1"

    @Published public var preferences: ClockPreferences {
        didSet {
            if preferences != oldValue { save() }
        }
    }

    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = ClockStore.defaultsKey) {
        self.defaults = defaults
        self.key = key
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ClockPreferences.self, from: data) {
            preferences = decoded
        } else {
            preferences = .standard
        }
    }

    public var activePreset: ClockPreset? {
        guard let id = preferences.presetID else { return nil }
        return ClockPreset.preset(id: id)
    }

    public var savedStyles: [SavedStyle] { preferences.savedStyles }

    public var activeSavedStyle: SavedStyle? {
        guard let id = preferences.activeStyleID else { return nil }
        return preferences.savedStyles.first { $0.id == id }
    }

    public func save() {
        if let data = try? JSONEncoder().encode(preferences) {
            defaults.set(data, forKey: key)
        }
    }

    /// Changes an appearance field. Any manual tweak turns the look into a custom one.
    public func updateAppearance(_ mutate: (inout ClockPreferences) -> Void) {
        var updated = preferences
        mutate(&updated)
        updated.normalize()
        guard updated != preferences else { return }
        updated.presetID = nil
        updated.activeStyleID = nil
        preferences = updated
    }

    /// Applies a preset's appearance without touching time or behaviour settings.
    public func apply(_ preset: ClockPreset) {
        var updated = preferences
        preset.apply(to: &updated)
        guard updated != preferences else { return }
        preferences = updated
    }

    /// Applies a user-saved style's appearance without touching time or behaviour
    /// settings. The saved style becomes the selected look.
    public func apply(_ style: SavedStyle) {
        var updated = preferences
        style.apply(to: &updated)
        guard updated != preferences else { return }
        preferences = updated
    }

    // MARK: - Saved styles

    /// Captures the current look — and optionally the clock's position — as a new
    /// saved style and selects it. Returns nil when the name is blank.
    @discardableResult
    public func saveCurrentAsStyle(name: String, position: SavedStylePosition? = nil) -> SavedStyle? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let style = SavedStyle(name: trimmed, preferences: preferences, position: position)
        guard !style.name.isEmpty else { return nil }

        var updated = preferences
        updated.savedStyles.append(style)
        if updated.savedStyles.count > ClockLimits.savedStyles {
            updated.savedStyles.removeFirst(updated.savedStyles.count - ClockLimits.savedStyles)
        }
        updated.activeStyleID = style.id
        updated.presetID = nil
        updated.normalize()
        guard updated != preferences else { return style }
        preferences = updated
        return style
    }

    /// Overwrites a saved style with the current look — and the clock's current
    /// position — keeping its id and name, and selects it again. Useful after tweaking
    /// a style you already saved. Returns false when the style is gone.
    @discardableResult
    public func updateStyle(id: String, position: SavedStylePosition? = nil) -> Bool {
        guard let index = preferences.savedStyles.firstIndex(where: { $0.id == id }) else { return false }
        let existing = preferences.savedStyles[index]
        let refreshed = SavedStyle(id: existing.id, name: existing.name, preferences: preferences, position: position)
        var updated = preferences
        updated.savedStyles[index] = refreshed
        updated.activeStyleID = refreshed.id
        updated.presetID = nil
        updated.normalize()
        guard updated != preferences else { return true }
        preferences = updated
        return true
    }

    /// Renames a saved style. Returns false when the name is blank or the style is gone.
    @discardableResult
    public func renameStyle(id: String, to name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = preferences.savedStyles.firstIndex(where: { $0.id == id }) else {
            return false
        }
        guard preferences.savedStyles[index].name != trimmed else { return true }
        var updated = preferences
        updated.savedStyles[index].name = trimmed
        preferences = updated
        return true
    }

    /// Deletes a saved style. If it was the active look, the clock keeps its current
    /// appearance and simply stops showing a style as selected.
    public func deleteStyle(id: String) {
        guard preferences.savedStyles.contains(where: { $0.id == id }) else { return }
        var updated = preferences
        updated.savedStyles.removeAll { $0.id == id }
        if updated.activeStyleID == id { updated.activeStyleID = nil }
        preferences = updated
    }

    /// Changes time formatting. Keeps the active appearance preset selected.
    public func updateTiming(_ mutate: (inout ClockPreferences) -> Void) {
        var updated = preferences
        mutate(&updated)
        updated.normalize()
        guard updated != preferences else { return }
        preferences = updated
    }

    /// Changes behaviour such as opacity or position lock. Keeps the active preset.
    public func updateBehavior(_ mutate: (inout ClockPreferences) -> Void) {
        var updated = preferences
        mutate(&updated)
        updated.normalize()
        guard updated != preferences else { return }
        preferences = updated
    }

    public func setFontSize(_ size: Double) {
        updateAppearance { $0.fontSize = size }
    }

    /// Switches the clock to any font family installed on the Mac and remembers it in
    /// the recent-font history. Selecting a curated preset later clears the system
    /// font override but keeps the history.
    public func selectSystemFont(_ familyName: String) {
        let trimmed = familyName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard SystemFontCatalog.isAvailable(trimmed) else { return }
        var updated = preferences
        updated.customFontFamily = trimmed
        updated.fontWeight = SystemFontCatalog.resolvedWeight(updated.fontWeight, for: trimmed)
        updated.normalize()
        updated.presetID = nil
        updated.activeStyleID = nil
        updated.recentSystemFonts = Self.appendingRecentFont(trimmed, to: updated.recentSystemFonts)
        guard updated != preferences else { return }
        preferences = updated
    }

    /// Recently used system fonts, newest last. Families that are no longer installed
    /// are hidden so every chip stays selectable.
    public var recentSystemFonts: [String] {
        preferences.recentSystemFonts.filter { SystemFontCatalog.isAvailable($0) }
    }

    /// Records a font family in the recent-font history without changing the active
    /// font. Re-picking a saved family moves it to the end of the list.
    public func rememberRecentFont(_ familyName: String) {
        let trimmed = familyName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard SystemFontCatalog.isAvailable(trimmed) else { return }
        let recents = Self.appendingRecentFont(trimmed, to: preferences.recentSystemFonts)
        guard recents != preferences.recentSystemFonts else { return }
        var updated = preferences
        updated.recentSystemFonts = recents
        preferences = updated
    }

    /// Removes a family from the recent-font history. The clock's current font is
    /// left untouched.
    public func removeRecentFont(_ familyName: String) {
        guard preferences.recentSystemFonts.contains(familyName) else { return }
        var updated = preferences
        updated.recentSystemFonts.removeAll { $0 == familyName }
        preferences = updated
    }

    private static func appendingRecentFont(_ family: String, to existing: [String]) -> [String] {
        var recents = existing.filter { $0 != family }
        recents.append(family)
        if recents.count > ClockLimits.recentFonts {
            recents.removeFirst(recents.count - ClockLimits.recentFonts)
        }
        return recents
    }

    /// Drops the system font override and returns to the curated preset family.
    public func clearSystemFont() {
        updateAppearance { preferences in
            preferences.customFontFamily = nil
            preferences.fontWeight = preferences.fontFamily.resolvedWeight(preferences.fontWeight)
        }
    }

    // MARK: - Recent custom colors

    public func recentColors(for slot: ClockColorSlot) -> [RGBAColor] {
        switch slot {
        case .text: return preferences.recentTextColors
        case .background: return preferences.recentBackgroundColors
        }
    }

    /// Appends a custom color to the matching swatch row, keeping the most recent
    /// `ClockLimits.recentColors` entries. Built-in swatches are skipped (they are
    /// already one click away) and re-picking a saved color moves it to the end.
    /// History is UI metadata, so the active preset is left untouched.
    public func rememberRecentColor(_ color: RGBAColor, for slot: ClockColorSlot) {
        let key = color.hexString
        let builtIns = ColorPalette.builtInColors(for: slot)
        guard !builtIns.contains(where: { $0.hexString == key }) else { return }

        var recents = recentColors(for: slot)
        recents.removeAll { $0.hexString == key }
        recents.append(color)
        if recents.count > ClockLimits.recentColors {
            recents.removeFirst(recents.count - ClockLimits.recentColors)
        }

        var updated = preferences
        switch slot {
        case .text: updated.recentTextColors = recents
        case .background: updated.recentBackgroundColors = recents
        }
        guard updated != preferences else { return }
        preferences = updated
    }

    /// Removes a saved custom color from the matching swatch row. Built-in swatches
    /// are never stored here, so they cannot be removed, and the color currently in
    /// use stays pinned so its swatch is never left blank. The active preset is left
    /// untouched.
    public func removeRecentColor(_ color: RGBAColor, for slot: ClockColorSlot) {
        let key = color.hexString
        let active: RGBAColor
        switch slot {
        case .text: active = preferences.textColor
        case .background: active = preferences.backgroundColor
        }
        guard key != active.hexString else { return }
        var recents = recentColors(for: slot)
        let before = recents.count
        recents.removeAll { $0.hexString == key }
        guard recents.count != before else { return }

        var updated = preferences
        switch slot {
        case .text: updated.recentTextColors = recents
        case .background: updated.recentBackgroundColors = recents
        }
        preferences = updated
    }

    /// Restores every preference to its factory value while keeping the chosen
    /// interface language and the saved color, font and style collections, so the
    /// confirmation prompt never flips languages mid-click and saved items are not lost.
    public func resetToDefaults() {
        let language = preferences.language
        let textRecents = preferences.recentTextColors
        let backgroundRecents = preferences.recentBackgroundColors
        let fontRecents = preferences.recentSystemFonts
        let styles = preferences.savedStyles
        var restored = ClockPreferences.standard
        restored.language = language
        restored.recentTextColors = textRecents
        restored.recentBackgroundColors = backgroundRecents
        restored.recentSystemFonts = fontRecents
        restored.savedStyles = styles
        preferences = restored
    }

    // MARK: - SwiftUI bindings

    public func appearanceBinding<Value>(_ keyPath: WritableKeyPath<ClockPreferences, Value>) -> Binding<Value> {
        Binding(
            get: { self.preferences[keyPath: keyPath] },
            set: { newValue in self.updateAppearance { $0[keyPath: keyPath] = newValue } }
        )
    }

    public func timingBinding<Value>(_ keyPath: WritableKeyPath<ClockPreferences, Value>) -> Binding<Value> {
        Binding(
            get: { self.preferences[keyPath: keyPath] },
            set: { newValue in self.updateTiming { $0[keyPath: keyPath] = newValue } }
        )
    }

    public func behaviorBinding<Value>(_ keyPath: WritableKeyPath<ClockPreferences, Value>) -> Binding<Value> {
        Binding(
            get: { self.preferences[keyPath: keyPath] },
            set: { newValue in self.updateBehavior { $0[keyPath: keyPath] = newValue } }
        )
    }
}
