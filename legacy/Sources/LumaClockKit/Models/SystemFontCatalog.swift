import AppKit

/// Every font family installed on the Mac, used when the user picks a system font
/// instead of one of the curated presets. Family lists and face metadata are cached
/// because the clock re-renders every second and weight resolution runs on every edit.
public enum SystemFontCatalog {
    private struct Face {
        let postScriptName: String
        let weight: Int
    }

    private static var cachedFamilies: [String]?
    private static var cachedFaces: [String: [Face]] = [:]

    /// Sorted, visible font families available to the app.
    public static var families: [String] {
        if let cachedFamilies { return cachedFamilies }
        let names = NSFontManager.shared.availableFontFamilies
            .filter { !$0.isEmpty && !$0.hasPrefix(".") && !$0.hasPrefix("_") }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        cachedFamilies = names
        return names
    }

    /// Families whose names contain `query`, case-insensitively. An empty query
    /// returns every installed family.
    public static func families(matching query: String) -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return families }
        return families.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }

    /// Checks a single family without enumerating every installed font. Preference
    /// normalization runs at launch, and building the full sorted family list just to
    /// validate one saved system font costs several megabytes of font metadata.
    public static func isAvailable(_ family: String) -> Bool {
        if let cachedFamilies { return cachedFamilies.contains(family) }
        guard !family.isEmpty else { return false }
        if cachedFaces[family] != nil { return true }
        guard let members = NSFontManager.shared.availableMembers(ofFontFamily: family) else { return false }
        return !members.isEmpty
    }

    /// Weight buckets the family actually ships with, in `ClockFontWeight` order.
    public static func availableWeights(for family: String) -> [ClockFontWeight] {
        let faces = uprightFaces(for: family)
        guard !faces.isEmpty else { return ClockFontWeight.allCases }
        let buckets = Set(faces.map { bucket(forManagerWeight: $0.weight) })
        let ordered = ClockFontWeight.allCases.filter { buckets.contains($0) }
        return ordered.isEmpty ? ClockFontWeight.allCases : ordered
    }

    public static func isSingleWeight(_ family: String) -> Bool {
        availableWeights(for: family).count == 1
    }

    /// Picks the closest weight the family actually ships with.
    public static func resolvedWeight(_ weight: ClockFontWeight, for family: String) -> ClockFontWeight {
        let weights = availableWeights(for: family)
        if weights.contains(weight) { return weight }
        return weights.min { abs($0.order - weight.order) < abs($1.order - weight.order) } ?? .regular
    }

    /// Resolves a concrete font for the family, falling back gracefully if the font
    /// was uninstalled or has no usable face.
    public static func nsFont(family: String, size: CGFloat, weight: ClockFontWeight) -> NSFont {
        let resolved = resolvedWeight(weight, for: family)
        let faces = uprightFaces(for: family)
        if let face = bestFace(for: resolved, in: faces), let font = NSFont(name: face.postScriptName, size: size) {
            return font
        }
        if let font = NSFontManager.shared.font(
            withFamily: family,
            traits: [],
            weight: managerWeight(for: resolved),
            size: size
        ) {
            return font
        }
        return NSFont.systemFont(ofSize: size, weight: resolved.nsWeight)
    }

    /// Drops cached metadata so newly installed fonts show up without a relaunch.
    public static func reload() {
        cachedFamilies = nil
        cachedFaces.removeAll()
    }

    // MARK: - Face metadata

    private static func uprightFaces(for family: String) -> [Face] {
        if let cached = cachedFaces[family] { return cached }
        guard let members = NSFontManager.shared.availableMembers(ofFontFamily: family) else {
            cachedFaces[family] = []
            return []
        }
        var upright: [Face] = []
        var all: [Face] = []
        for member in members {
            guard let name = member.first as? String else { continue }
            let weight = (member.count > 2 ? member[2] as? Int : nil) ?? 5
            let italic = (member.count > 3 ? member[3] as? Bool : nil) ?? false
            let face = Face(postScriptName: name, weight: weight)
            all.append(face)
            if !italic { upright.append(face) }
        }
        // Families that only ship italic faces still need to be selectable.
        let result = upright.isEmpty ? all : upright
        cachedFaces[family] = result
        return result
    }

    private static func bestFace(for weight: ClockFontWeight, in faces: [Face]) -> Face? {
        let target = managerWeight(for: weight)
        let matching = faces.filter { bucket(forManagerWeight: $0.weight) == weight }
        let pool = matching.isEmpty ? faces : matching
        return pool.min { abs($0.weight - target) < abs($1.weight - target) }
    }

    /// Maps NSFontManager's 0–15 weight scale onto our five weight buckets.
    private static func bucket(forManagerWeight weight: Int) -> ClockFontWeight {
        switch weight {
        case ...3: return .light
        case 4...5: return .regular
        case 6: return .medium
        case 7...8: return .semibold
        default: return .bold
        }
    }

    private static func managerWeight(for weight: ClockFontWeight) -> Int {
        switch weight {
        case .light: return 3
        case .regular: return 5
        case .medium: return 6
        case .semibold: return 8
        case .bold: return 9
        }
    }
}
