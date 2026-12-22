import SwiftUI

struct AppearanceSettingsView: View {
    @ObservedObject var store: ClockStore
    let onPresetSelected: (ClockPreset) -> Void
    let currentPosition: () -> SavedStylePosition?
    let onStyleSaved: () -> Void
    let onStyleSelected: (SavedStyle) -> Void

    @State private var styleEditor: StyleEditorMode?
    @State private var styleName = ""
    @FocusState private var styleNameFocused: Bool

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    /// Rows of saved styles stay flush with the preset grid: a trailing pair stretches
    /// to fill the row instead of leaving an empty third column.
    private var savedStyleColumns: [GridItem] {
        let count = store.preferences.savedStyles.count % 3 == 2 ? 2 : 3
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    private var l10n: L10n { L10n(store.preferences.language) }

    private var backgroundOptions: [PillSegment<ClockBackgroundStyle>] {
        [
            PillSegment(value: .transparent, title: l10n.transparent),
            PillSegment(value: .glass, title: l10n.glass),
            PillSegment(value: .solid, title: l10n.solid)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            presetSection
            textColorCard
            backgroundCard
            lightCard
        }
        .sheet(item: $styleEditor) { mode in
            styleEditorSheet(mode)
        }
    }

    // MARK: - Presets

    private var presetSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardHeader(
                title: l10n.stylePresets,
                badge: store.activePreset == nil && store.activeSavedStyle == nil ? l10n.custom : nil
            )
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(ClockPreset.all) { preset in
                    PresetCard(
                        preset: preset,
                        selected: store.preferences.presetID == preset.id,
                        l10n: l10n
                    ) {
                        onPresetSelected(preset)
                    }
                }
            }
            savedStylesSection
                .padding(.top, 4)
        }
    }

    // MARK: - Saved styles

    private var savedStylesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(l10n.myStyles)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                Spacer(minLength: 8)
                LumaButton(title: l10n.saveCurrentStyle, systemImage: "plus", kind: .secondary) {
                    beginSavingStyle()
                }
                .accessibilityLabel(l10n.saveCurrentStyle)
            }

            if store.preferences.savedStyles.isEmpty {
                Text(l10n.savedStylesHint)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                LazyVGrid(columns: savedStyleColumns, spacing: 12) {
                    ForEach(store.preferences.savedStyles) { style in
                        SavedStyleCard(
                            style: style,
                            selected: store.preferences.activeStyleID == style.id,
                            l10n: l10n,
                            onSelect: { onStyleSelected(style) },
                            onUpdate: {
                                if store.updateStyle(id: style.id, position: currentPosition()) {
                                    onStyleSaved()
                                }
                            },
                            onRename: { beginRenaming(style) },
                            onDelete: { store.deleteStyle(id: style.id) }
                        )
                    }
                }
                Text(l10n.savedStylesManageHint)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func beginSavingStyle() {
        styleName = suggestedStyleName()
        styleEditor = .create
        DispatchQueue.main.async { styleNameFocused = true }
    }

    private func beginRenaming(_ style: SavedStyle) {
        styleName = style.name
        styleEditor = .rename(style)
        DispatchQueue.main.async { styleNameFocused = true }
    }

    private func suggestedStyleName() -> String {
        let existing = Set(store.preferences.savedStyles.map(\.name))
        var index = 1
        while existing.contains(l10n.defaultStyleName(index)) { index += 1 }
        return l10n.defaultStyleName(index)
    }

    private func commitStyleEditor(_ mode: StyleEditorMode) {
        // The Save button is the sheet's default action, so Return lands here once;
        // the guard keeps a stray second invocation from saving a duplicate style.
        guard styleEditor != nil else { return }
        let trimmed = styleName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        switch mode {
        case .create:
            if store.saveCurrentAsStyle(name: trimmed, position: currentPosition()) != nil {
                onStyleSaved()
            }
        case .rename(let style):
            store.renameStyle(id: style.id, to: trimmed)
        }
        styleEditor = nil
    }

    private func styleEditorSheet(_ mode: StyleEditorMode) -> some View {
        let trimmed = styleName.trimmingCharacters(in: .whitespacesAndNewlines)
        let isCreating = mode == .create
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(isCreating ? l10n.saveCurrentStyle : l10n.renameStyleTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
                Text(isCreating ? l10n.styleEditorHint : l10n.styleNamePlaceholder)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            TextField(l10n.styleNamePlaceholder, text: $styleName)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 13))
                .focused($styleNameFocused)
            HStack(spacing: 8) {
                Spacer()
                Button(l10n.cancel) { styleEditor = nil }
                    .keyboardShortcut(.cancelAction)
                Button(l10n.save) {
                    commitStyleEditor(mode)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmed.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 340)
    }

    // MARK: - Text color

    private var textColorBinding: Binding<RGBAColor> {
        Binding(
            get: { store.preferences.textColor },
            set: { newValue in store.updateAppearance { $0.textColor = newValue } }
        )
    }

    private func isSelected(_ swatch: RGBAColor, current: RGBAColor) -> Bool {
        swatch.hexString == current.hexString
    }

    /// Built-in swatches followed by the most recently picked custom colors.
    private func swatches(for slot: ClockColorSlot) -> [RGBAColor] {
        let builtIns = ColorPalette.builtInColors(for: slot)
        let builtInKeys = Set(builtIns.map(\.hexString))
        let recents = store.recentColors(for: slot).filter { !builtInKeys.contains($0.hexString) }
        return builtIns + recents
    }

    private var textColorCard: some View {
        SettingsCard {
            CardHeader(title: l10n.textColor)
            HStack(alignment: .center, spacing: 10) {
                ColorFlowLayout {
                    ForEach(swatches(for: .text), id: \.self) { swatch in
                        let isSaved = isRemovable(swatch, for: .text, current: store.preferences.textColor)
                        ColorSwatchButton(
                            color: swatch,
                            selected: isSelected(swatch, current: store.preferences.textColor),
                            size: 22,
                            onDelete: isSaved ? { store.removeRecentColor(swatch, for: .text) } : nil,
                            deleteTitle: l10n.removeColor
                        ) {
                            store.updateAppearance { $0.textColor = swatch }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                ColorWellControl(
                    color: textColorBinding,
                    label: l10n.customColor,
                    doneTitle: l10n.done,
                    editHelp: l10n.editRGB,
                    hint: l10n.rgbHint
                ) { picked in
                    store.rememberRecentColor(picked, for: .text)
                }
            }
        }
    }

    private func isRecentColor(_ swatch: RGBAColor, for slot: ClockColorSlot) -> Bool {
        store.recentColors(for: slot).contains { $0.hexString == swatch.hexString }
    }

    /// Saved custom swatches can be removed from the row, except the one that is
    /// currently in use: the active color always keeps its swatch visible.
    private func isRemovable(_ swatch: RGBAColor, for slot: ClockColorSlot, current: RGBAColor) -> Bool {
        isRecentColor(swatch, for: slot) && !isSelected(swatch, current: current)
    }

    // MARK: - Background

    private var backgroundCard: some View {
        SettingsCard {
            CardHeader(title: l10n.background)
            SegmentedPill(options: backgroundOptions, selection: store.appearanceBinding(\.backgroundStyle))
            if store.preferences.backgroundStyle == .transparent {
                Text(l10n.transparentHint)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                backgroundControls
            }
        }
    }

    @ViewBuilder
    private var backgroundControls: some View {
        let backgroundColorBinding = Binding(
            get: { store.preferences.backgroundColor },
            set: { newValue in store.updateAppearance { $0.backgroundColor = newValue } }
        )

        HStack(alignment: .center, spacing: 10) {
            Text(l10n.fill)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Palette.textPrimary)
                .padding(.trailing, 2)
            ColorFlowLayout {
                ForEach(swatches(for: .background), id: \.self) { swatch in
                    let isSaved = isRemovable(swatch, for: .background, current: store.preferences.backgroundColor)
                    ColorSwatchButton(
                        color: swatch,
                        selected: isSelected(swatch, current: store.preferences.backgroundColor),
                        size: 22,
                        onDelete: isSaved ? { store.removeRecentColor(swatch, for: .background) } : nil,
                        deleteTitle: l10n.removeColor
                    ) {
                        store.updateAppearance { $0.backgroundColor = swatch }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ColorWellControl(
                color: backgroundColorBinding,
                label: l10n.fill,
                doneTitle: l10n.done,
                editHelp: l10n.editRGB,
                hint: l10n.rgbHint
            ) { picked in
                store.rememberRecentColor(picked, for: .background)
            }
        }

        LumaSlider(
            title: store.preferences.backgroundStyle == .glass ? l10n.tintStrength : l10n.opacity,
            value: store.appearanceBinding(\.backgroundOpacity),
            range: ClockLimits.backgroundOpacity,
            valueText: l10n.percentValue(store.preferences.backgroundOpacity)
        )

        LumaSlider(
            title: l10n.cornerRadius,
            value: store.appearanceBinding(\.cornerRadius),
            range: ClockLimits.cornerRadius,
            valueText: l10n.pointValue(store.preferences.cornerRadius)
        )
    }

    // MARK: - Light & shadow

    private var lightCard: some View {
        SettingsCard {
            CardHeader(title: l10n.lightAndShadow)
            LumaSlider(
                title: l10n.dropShadow,
                value: store.appearanceBinding(\.dropShadow),
                range: ClockLimits.shadowStrength,
                valueText: l10n.percentValue(store.preferences.dropShadow)
            )
            LumaSlider(
                title: l10n.glow,
                value: store.appearanceBinding(\.glow),
                range: ClockLimits.shadowStrength,
                valueText: l10n.percentValue(store.preferences.glow)
            )
            Text(l10n.lightHint)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Style naming sheet

private enum StyleEditorMode: Identifiable, Equatable {
    case create
    case rename(SavedStyle)

    var id: String {
        switch self {
        case .create: return "create"
        case .rename(let style): return "rename-\(style.id)"
        }
    }
}

// MARK: - Preset thumbnail card

private struct PresetCard: View {
    let preset: ClockPreset
    let selected: Bool
    let l10n: L10n
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        let sample = samplePreferences
        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(), preferences: sample)

        Button(action: action) {
            VStack(spacing: 0) {
                ZStack {
                    DesktopBackdrop(backdrop: preset.usesLightBackdrop ? .light : .dark)
                    ClockFaceView(preferences: sample, display: display, colonDimmed: false)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .clipped()

                HStack(spacing: 6) {
                    Text(preset.name(l10n))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    Text(preset.blurb(l10n))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.accent)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Palette.card)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Palette.accent : Palette.cardBorder, lineWidth: selected ? 1.6 : 1)
            )
            .shadow(color: Color.black.opacity(hovering ? 0.12 : 0.05), radius: hovering ? 8 : 4, x: 0, y: hovering ? 4 : 2)
            .scaleEffect(hovering ? 1.012 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
        .animation(.easeOut(duration: 0.18), value: selected)
        .accessibilityLabel("\(preset.name(l10n)), \(preset.blurb(l10n))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var samplePreferences: ClockPreferences {
        var sample = preset.samplePreferences
        sample.language = l10n.language
        sample.fontSize = 14.5
        return sample
    }
}

// MARK: - Saved style card

private struct SavedStyleCard: View {
    let style: SavedStyle
    let selected: Bool
    let l10n: L10n
    let onSelect: () -> Void
    let onUpdate: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void
    @State private var hovering = false

    var body: some View {
        let sample = samplePreferences
        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(), preferences: sample)

        Button(action: onSelect) {
            VStack(spacing: 0) {
                ZStack {
                    DesktopBackdrop(backdrop: style.usesLightBackdrop ? .light : .dark)
                    ClockFaceView(preferences: sample, display: display, colonDimmed: false)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .clipped()

                HStack(spacing: 6) {
                    Text(style.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    Text(style.blurb(l10n))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.accent)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Palette.card)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Palette.accent : Palette.cardBorder, lineWidth: selected ? 1.6 : 1)
            )
            .shadow(color: Color.black.opacity(hovering ? 0.12 : 0.05), radius: hovering ? 8 : 4, x: 0, y: hovering ? 4 : 2)
            .scaleEffect(hovering ? 1.012 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
        .animation(.easeOut(duration: 0.18), value: selected)
        .contextMenu {
            Button(action: onUpdate) {
                Label(l10n.updateStyle, systemImage: "arrow.triangle.2.circlepath")
            }
            Button(action: onRename) {
                Label(l10n.renameStyle, systemImage: "pencil")
            }
            Button(role: .destructive, action: onDelete) {
                Label(l10n.deleteStyle, systemImage: "trash")
            }
        }
        .accessibilityLabel("\(style.name), \(style.blurb(l10n))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var samplePreferences: ClockPreferences {
        var sample = style.samplePreferences
        sample.language = l10n.language
        sample.fontSize = 14.5
        return sample
    }
}
