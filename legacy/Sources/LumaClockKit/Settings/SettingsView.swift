import SwiftUI

enum SettingsLayout {
    static let width: CGFloat = 880
    static let sidebarWidth: CGFloat = 208

    /// True while `--render` is producing documentation snapshots. Animations are
    /// skipped in that mode so off-screen captures are deterministic.
    static let isRendering = ProcessInfo.processInfo.arguments.contains("--render")

    /// Snapshot QA can request a taller canvas to inspect below-the-fold content.
    private static let tallRenderHeight: CGFloat? = {
        guard isRendering,
              let raw = ProcessInfo.processInfo.environment["LUMACLOCK_RENDER_ROOT_HEIGHT"],
              let value = Double(raw) else { return nil }
        return CGFloat(value)
    }()

    /// SwiftUI content height, drawn under the transparent title bar.
    static var rootHeight: CGFloat { tallRenderHeight ?? 660 }
    /// AppKit window frame height: rootHeight plus the 28 pt title-bar safe area that
    /// NSHostingView adds when the root ignores the safe area.
    static var windowHeight: CGFloat { rootHeight + 28 }
}

public enum SettingsTab: String, CaseIterable, Identifiable {
    case appearance
    case typography
    case time
    case general

    public var id: String { rawValue }

    func title(_ l10n: L10n) -> String {
        switch self {
        case .appearance: return l10n.tabAppearance
        case .typography: return l10n.tabTypography
        case .time: return l10n.tabTime
        case .general: return l10n.tabGeneral
        }
    }

    func subtitle(_ l10n: L10n) -> String {
        switch self {
        case .appearance: return l10n.subtitleAppearance
        case .typography: return l10n.subtitleTypography
        case .time: return l10n.subtitleTime
        case .general: return l10n.subtitleGeneral
        }
    }

    /// Custom line-art glyph, drawn in the same rounded-stroke language as the app mark.
    var glyph: SettingsGlyph.Kind {
        switch self {
        case .appearance: return .appearance
        case .typography: return .typography
        case .time: return .time
        case .general: return .general
        }
    }

    public init?(argument: String) {
        let normalized = argument.lowercased()
        switch normalized {
        case "appearance", "外观": self = .appearance
        case "typography", "font", "字体": self = .typography
        case "time", "时间": self = .time
        case "general", "通用": self = .general
        default: return nil
        }
    }
}

/// Observable tab selection shared between the settings window, deep links and diagnostics.
@MainActor
public final class SettingsNavigation: ObservableObject {
    @Published public var selectedTab: SettingsTab
    /// Drives the live preview. It starts stopped and is only run while the settings
    /// window is actually visible, so a closed window costs no timer wakeups.
    public let previewTicker: ClockTicker

    public init(initialTab: SettingsTab = .appearance) {
        selectedTab = initialTab
        previewTicker = ClockTicker(autostart: false)
    }
}

public struct SettingsView: View {
    @ObservedObject private var store: ClockStore
    @ObservedObject private var launchAtLogin: LaunchAtLoginManager
    @ObservedObject private var navigation: SettingsNavigation
    private let panelController: ClockPanelController
    private let onMovePosition: (ClockScreenAnchor) -> Void
    private let onQuit: () -> Void

    @State private var previewBackdrop: PreviewBackdrop
    /// True until the user (or a preset click) picks a backdrop explicitly. While it
    /// holds, the preview keeps following the system appearance; the switcher always
    /// starts on the current system setting whenever Settings opens.
    @State private var backdropFollowsSystem = true
    @Environment(\.colorScheme) private var colorScheme

    public init(
        store: ClockStore,
        launchAtLogin: LaunchAtLoginManager,
        navigation: SettingsNavigation,
        panelController: ClockPanelController,
        onMovePosition: @escaping (ClockScreenAnchor) -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.store = store
        self.launchAtLogin = launchAtLogin
        self.navigation = navigation
        self.panelController = panelController
        self.onMovePosition = onMovePosition
        self.onQuit = onQuit
        _previewBackdrop = State(initialValue: PreviewBackdrop.system)
    }

    private var l10n: L10n { L10n(store.preferences.language) }

    /// Saved styles carry no preview backdrop of their own: saving one or switching to
    /// one returns the Dark / Light switcher to the current system appearance and
    /// resumes following system changes, just like opening Settings.
    private func followSystemBackdrop() {
        backdropFollowsSystem = true
        let target = PreviewBackdrop(colorScheme: colorScheme)
        if SettingsLayout.isRendering {
            previewBackdrop = target
        } else {
            withAnimation(.easeOut(duration: 0.25)) {
                previewBackdrop = target
            }
        }
    }

    public var body: some View {
        let l10n = self.l10n
        HStack(spacing: 0) {
            SidebarView(selection: $navigation.selectedTab, l10n: l10n)
                .frame(width: SettingsLayout.sidebarWidth)

            Rectangle()
                .fill(Palette.sidebarBorder)
                .frame(width: 1)

            detailPane(l10n)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: SettingsLayout.width, height: SettingsLayout.rootHeight)
        .background(Palette.contentBg)
        .ignoresSafeArea()
        .onAppear {
            if backdropFollowsSystem {
                previewBackdrop = PreviewBackdrop(colorScheme: colorScheme)
            }
        }
        .onChange(of: colorScheme) { _, newValue in
            guard backdropFollowsSystem else { return }
            previewBackdrop = PreviewBackdrop(colorScheme: newValue)
        }
        .onChange(of: store.preferences.presetID) { _, newValue in
            guard let preset = ClockPreset.preset(id: newValue ?? "") else { return }
            backdropFollowsSystem = false
            let target: PreviewBackdrop = preset.usesLightBackdrop ? .light : .dark
            if SettingsLayout.isRendering {
                previewBackdrop = target
            } else {
                withAnimation(.easeOut(duration: 0.25)) {
                    previewBackdrop = target
                }
            }
        }
        .onChange(of: store.preferences.activeStyleID) { _, newValue in
            // Covers saved styles picked outside the Appearance tab (quick menu, etc.).
            guard newValue != nil else { return }
            followSystemBackdrop()
        }
    }

    // MARK: - Detail pane

    private func detailPane(_ l10n: L10n) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header(l10n)

            PreviewCardView(
                preferences: store.preferences,
                l10n: l10n,
                ticker: navigation.previewTicker,
                backdrop: Binding(
                    get: { previewBackdrop },
                    set: { newValue in
                        backdropFollowsSystem = false
                        previewBackdrop = newValue
                    }
                )
            )
            .padding(.horizontal, 28)
            .padding(.top, 2)
            .padding(.bottom, 14)

            ScrollView(.vertical, showsIndicators: false) {
                tabContent
                    .padding(.horizontal, 28)
                    .padding(.top, 2)
                    .padding(.bottom, 30)
            }
            .id(navigation.selectedTab)
        }
        .background(Palette.contentBg)
    }

    private func header(_ l10n: L10n) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(navigation.selectedTab.title(l10n))
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            Text(navigation.selectedTab.subtitle(l10n))
                .font(.system(size: 12.5))
                .foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28)
        .padding(.top, 26)
        .padding(.bottom, 14)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch navigation.selectedTab {
        case .appearance:
            AppearanceSettingsView(
                store: store,
                onPresetSelected: { preset in
                    store.apply(preset)
                },
                currentPosition: { panelController.currentClockOrigin },
                onStyleSaved: {
                    followSystemBackdrop()
                },
                onStyleSelected: { style in
                    store.apply(style)
                    if let position = style.position {
                        panelController.restorePosition(position)
                    }
                    followSystemBackdrop()
                }
            )
        case .typography:
            TypographySettingsView(store: store)
        case .time:
            TimeSettingsView(store: store)
        case .general:
            GeneralSettingsView(
                store: store,
                launchAtLogin: launchAtLogin,
                panelController: panelController,
                onMovePosition: onMovePosition,
                onQuit: onQuit
            )
        }
    }
}

// MARK: - Sidebar

private struct SidebarView: View {
    @Binding var selection: SettingsTab
    let l10n: L10n

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            brandHeader
            Spacer().frame(height: 26)

            VStack(spacing: 4) {
                ForEach(SettingsTab.allCases) { tab in
                    SidebarTabButton(
                        glyph: tab.glyph,
                        title: tab.title(l10n),
                        selected: selection == tab
                    ) {
                        selection = tab
                    }
                }
            }
            .padding(.horizontal, 12)

            Spacer(minLength: 12)

            hintCard
                .padding(.horizontal, 14)

            footer
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.sidebarBg)
    }

    private var brandHeader: some View {
        HStack(spacing: 11) {
            BrandMarkView(size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(AppInfo.displayName)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.textPrimary)
                Text(l10n.brandTagline)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.top, 50)
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.accent)
                Text(l10n.desktopControls)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
            }
            hintRow(icon: "arrow.up.and.down.and.arrow.left.and.right", text: l10n.hintMove)
            hintRow(icon: "arrow.up.left.and.arrow.down.right", text: l10n.hintResize)
            hintRow(icon: "cursorarrow.click", text: l10n.hintMenu)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Palette.card.opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(Palette.cardBorder, lineWidth: 1)
        )
    }

    private func hintRow(icon: String, text: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(Palette.textTertiary)
                .frame(width: 15)
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Circle()
                    .fill(Palette.success)
                    .frame(width: 6, height: 6)
                Text(l10n.statusRunning)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            HStack {
                Text(l10n.versionLabel(AppInfo.version))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Palette.textTertiary)
                Spacer()
                Text(l10n.macOSLabel)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
    }
}

private struct SidebarTabButton: View {
    let glyph: SettingsGlyph.Kind
    let title: String
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                SettingsGlyph(
                    kind: glyph,
                    color: selected ? Palette.accent : Palette.textSecondary
                )
                .frame(width: 18)
                Text(title)
                    .font(.system(size: 13.5, weight: selected ? .semibold : .medium))
                    .foregroundStyle(selected ? Palette.textPrimary : Palette.textSecondary)
                Spacer(minLength: 0)
                if selected {
                    Circle()
                        .fill(Palette.accent)
                        .frame(width: 5, height: 5)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(selected ? Palette.accent.opacity(0.15) : (hovering ? Palette.hoverBg : Color.clear))
            )
            .overlay(alignment: .leading) {
                if selected {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(Palette.accent)
                        .frame(width: 3, height: 16)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.14), value: hovering)
        .animation(.easeOut(duration: 0.16), value: selected)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
