import Foundation

/// Which color well a recent-color list belongs to.
public enum ClockColorSlot: String, CaseIterable, Sendable {
    case text
    case background
}

/// The built-in swatches shown in Appearance. Custom colors picked with the color
/// well are appended after these (see `ClockStore.rememberRecentColor`).
public enum ColorPalette {
    /// 22 everyday text colors, ordered neutrals → warm → cool → vivid.
    public static let textColors: [RGBAColor] = [
        // Neutrals
        0xFFFFFF, 0xF7F3EA, 0xE5E7EB, 0x9CA3AF, 0x15161A, 0x000000,
        // Warm & vivid
        0xFF3B30, 0xFF9500, 0xFFCC00, 0xFFD38A, 0xFF9E80, 0xFF2D55,
        // Cool & pastel
        0x34C759, 0x63F5C9, 0x00C7BE, 0x32ADE6, 0x8FD3FF, 0x007AFF,
        0x5856D6, 0xC9B6FF, 0xAF52DE, 0xFF6B9A
    ].map { RGBAColor(hex: $0) }

    /// 18 everyday fills: deep neutrals and tinted darks first, then light cards.
    public static let backgroundColors: [RGBAColor] = [
        // Deep neutrals & tinted darks
        0x16181D, 0x000000, 0x0B1416, 0x0F172A, 0x1E293B, 0x241F1B,
        0x3A2E26, 0x7C2D12, 0x14532D, 0x1E3A8A, 0x4C1D95, 0x831843,
        // Light cards
        0xFFFFFF, 0xF2ECE2, 0xE5E7EB, 0xDCFCE7, 0xE0F2FE, 0xFEF3C7
    ].map { RGBAColor(hex: $0) }

    public static func builtInColors(for slot: ClockColorSlot) -> [RGBAColor] {
        switch slot {
        case .text: return textColors
        case .background: return backgroundColors
        }
    }
}
