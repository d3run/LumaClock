import AppKit
import SwiftUI

struct TypographySettingsView: View {
    @ObservedObject var store: ClockStore

    @State private var showingFontPicker = false

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var l10n: L10n { L10n(store.preferences.language) }

    private var availableWeights: [ClockFontWeight] { store.preferences.availableFontWeights }

    private var effectiveFontName: String {
        if let custom = store.preferences.customFontFamily { return custom }
        return l10n.fontFamilyName(store.preferences.fontFamily)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            familyCard
            weightCard
            metricsCard
        }
    }

    private var familyCard: some View {
        SettingsCard {
            CardHeader(title: l10n.typeface)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(ClockFontFamily.allCases) { family in
                    FontFamilyCard(
                        family: family,
                        selected: !store.preferences.usesSystemFont && store.preferences.fontFamily == family,
                        weight: store.preferences.fontWeight,
                        l10n: l10n
                    ) {
                        store.updateAppearance {
                            $0.fontFamily = family
                            $0.customFontFamily = nil
                            $0.fontWeight = family.resolvedWeight($0.fontWeight)
                        }
                    }
                }
            }
            systemFontRow
            recentFontsSection
        }
    }

    /// Saved system fonts, newest last. Like the custom color swatches, a family can
    /// be switched back to with one click or removed with a right-click.
    @ViewBuilder
    private var recentFontsSection: some View {
        let recents = store.recentSystemFonts
        if !recents.isEmpty {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(l10n.recentFonts)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                    Text(l10n.recentFontsHint)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.textTertiary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                ColorFlowLayout(spacing: 6, rowSpacing: 6) {
                    ForEach(recents, id: \.self) { family in
                        RecentFontChip(
                            family: family,
                            selected: store.preferences.customFontFamily == family,
                            l10n: l10n,
                            onSelect: { store.selectSystemFont(family) },
                            onRemove: { store.removeRecentFont(family) }
                        )
                    }
                }
            }
            .padding(.top, 2)
        }
    }

    /// Full-width entry point for any font installed on the Mac. The picker opens in a
    /// popover with live samples and search, and the chosen family takes precedence
    /// over the curated preset until a preset card is clicked again.
    private var systemFontRow: some View {
        let selected = store.preferences.customFontFamily
        let isActive = selected != nil
        let title = selected ?? l10n.systemFontTitle
        let subtitle = selected != nil ? l10n.systemFontSelected : l10n.systemFontSubtitle
        let sampleFont = selected.map {
            SystemFontCatalog.nsFont(family: $0, size: 19, weight: store.preferences.fontWeight)
        } ?? NSFont.systemFont(ofSize: 19, weight: .medium)

        return Button {
            showingFontPicker = true
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isActive ? Palette.accent.opacity(0.16) : Palette.fieldBg)
                        .frame(width: 34, height: 34)
                    Image(systemName: "character.cursor.ibeam")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isActive ? Palette.accentText : Palette.textSecondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Palette.textPrimary)
                            .lineLimit(1)
                        if isActive {
                            Text(l10n.systemFontBadge)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(Palette.accentText)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule(style: .continuous).fill(Palette.accent.opacity(0.14)))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Text("19:22")
                    .font(Font(sampleFont))
                    .foregroundStyle(Palette.textPrimary.opacity(0.9))
                    .fixedSize()
                HStack(spacing: 4) {
                    Text(isActive ? l10n.changeFont : l10n.chooseFont)
                        .font(.system(size: 11.5, weight: .semibold))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                }
                .foregroundStyle(isActive ? Palette.accentText : Palette.textSecondary)
                .padding(.horizontal, 9)
                .frame(height: 26)
                .background(Capsule(style: .continuous).fill(Palette.fieldBg))
                .overlay(Capsule(style: .continuous).stroke(Palette.fieldBorder, lineWidth: 0.8))
                if isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Palette.accent)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isActive ? Palette.accent.opacity(0.09) : Palette.fieldBg.opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isActive ? Palette.accent : Palette.fieldBorder, lineWidth: isActive ? 1.4 : 0.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(subtitle)")
        .popover(isPresented: $showingFontPicker, arrowEdge: .bottom) {
            SystemFontPicker(selected: selected, l10n: l10n) { family in
                store.selectSystemFont(family)
                showingFontPicker = false
            }
        }
    }

    private var weightOptions: [PillSegment<ClockFontWeight>] {
        availableWeights.map {
            PillSegment(value: $0, title: l10n.fontWeightName($0))
        }
    }

    private var weightBinding: Binding<ClockFontWeight> {
        Binding(
            get: { store.preferences.resolvedFontWeight(store.preferences.fontWeight) },
            set: { newValue in store.updateAppearance { $0.fontWeight = newValue } }
        )
    }

    private var weightCard: some View {
        SettingsCard {
            CardHeader(title: l10n.weight)
            if availableWeights.count == 1 {
                HStack(spacing: 8) {
                    Text(l10n.boldBadge)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Palette.accentText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule(style: .continuous).fill(Palette.accent.opacity(0.14)))
                    Text(singleWeightNote)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            } else {
                SegmentedPill(options: weightOptions, selection: weightBinding)
                if availableWeights.count < ClockFontWeight.allCases.count {
                    Text(l10n.partialWeightsNote(effectiveFontName))
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var singleWeightNote: String {
        if let custom = store.preferences.customFontFamily {
            return l10n.singleWeightNote(custom)
        }
        return l10n.dinSingleWeightNote(l10n.fontFamilyName(store.preferences.fontFamily))
    }

    private var metricsCard: some View {
        SettingsCard {
            CardHeader(title: l10n.sizeAndTracking)
            LumaSlider(
                title: l10n.fontSize,
                value: store.appearanceBinding(\.fontSize),
                range: ClockLimits.fontSize,
                valueText: l10n.pointValue(store.preferences.fontSize)
            )
            LumaSlider(
                title: l10n.tracking,
                value: store.appearanceBinding(\.letterSpacing),
                range: ClockLimits.letterSpacing,
                valueText: l10n.trackingValue(store.preferences.letterSpacing)
            )
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.top, 1)
                Text(l10n.typographyTip)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.system(size: 11))
            .foregroundStyle(Palette.textSecondary)
        }
    }
}

// MARK: - Recent font chip

private struct RecentFontChip: View {
    let family: String
    let selected: Bool
    let l10n: L10n
    let onSelect: () -> Void
    let onRemove: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 5) {
                Text(family)
                    .font(Font(SystemFontCatalog.nsFont(family: family, size: 12.5, weight: .regular)))
                    .foregroundStyle(selected ? Palette.accentText : Palette.textPrimary)
                    .lineLimit(1)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Palette.accent)
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? Palette.accent.opacity(0.13) : (hovering ? Palette.fieldBg : Palette.fieldBg.opacity(0.55)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(selected ? Palette.accent : Palette.fieldBorder, lineWidth: selected ? 1.2 : 0.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .animation(.easeOut(duration: 0.15), value: selected)
        .contextMenu {
            Button(role: .destructive, action: onRemove) {
                Label(l10n.removeRecentFont, systemImage: "trash")
            }
        }
        .help(family)
        .accessibilityLabel(family)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - System font picker

private struct SystemFontPicker: View {
    let selected: String?
    let l10n: L10n
    let onSelect: (String) -> Void

    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var matches: [String] { SystemFontCatalog.families(matching: query) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                TextField(l10n.searchFonts, text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Palette.textPrimary)
                    .focused($searchFocused)
            }
            .padding(.horizontal, 9)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Palette.fieldBg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Palette.fieldBorder, lineWidth: 0.8)
            )

            if matches.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "textformat")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Palette.textTertiary)
                    Text(l10n.noMatchingFonts(query))
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    LazyVStack(spacing: 2) {
                        ForEach(matches, id: \.self) { family in
                            Button {
                                onSelect(family)
                            } label: {
                                row(family)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxHeight: .infinity)
            }

            HStack {
                Text(l10n.fontCount(matches.count))
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
            }
        }
        .padding(12)
        .frame(width: 340, height: 420)
        .onAppear {
            searchFocused = true
        }
    }

    private func row(_ family: String) -> some View {
        let isSelected = family == selected
        let sample = SystemFontCatalog.nsFont(family: family, size: 14, weight: .regular)
        return HStack(spacing: 8) {
            Text(family)
                .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text("19:22")
                .font(Font(sample))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize()
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Palette.accent)
                .opacity(isSelected ? 1 : 0)
        }
        .padding(.horizontal, 9)
        .frame(height: 32)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isSelected ? Palette.accent.opacity(0.14) : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

private struct FontFamilyCard: View {
    let family: ClockFontFamily
    let selected: Bool
    let weight: ClockFontWeight
    let l10n: L10n
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        let name = l10n.fontFamilyName(family)
        let tagline = l10n.fontFamilyTagline(family)

        Button(action: action) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    Text(tagline)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Text("19:22")
                    .font(Font(family.nsFont(size: 19, weight: family.resolvedWeight(weight))))
                    .foregroundStyle(Palette.textPrimary.opacity(0.9))
                    .fixedSize()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Palette.accent)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? Palette.accent.opacity(0.09) : (hovering ? Palette.fieldBg : Palette.fieldBg.opacity(0.55)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(selected ? Palette.accent : Palette.fieldBorder, lineWidth: selected ? 1.4 : 0.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.14), value: hovering)
        .animation(.easeOut(duration: 0.16), value: selected)
        .accessibilityLabel("\(name), \(tagline)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
