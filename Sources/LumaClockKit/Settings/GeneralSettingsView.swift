import SwiftUI

struct GeneralSettingsView: View {
    @ObservedObject var store: ClockStore
    @ObservedObject var launchAtLogin: LaunchAtLoginManager
    @ObservedObject var panelController: ClockPanelController
    let onMovePosition: (ClockScreenAnchor) -> Void
    let onQuit: () -> Void

    @State private var showResetConfirmation = false

    private var l10n: L10n { L10n(store.preferences.language) }

    private var languageOptions: [PillSegment<AppLanguage>] {
        AppLanguage.allCases.map { PillSegment(value: $0, title: $0.displayName) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            languageCard
            windowCard
            startupCard
            aboutCard
        }
        .alert(l10n.resetAlertTitle, isPresented: $showResetConfirmation) {
            Button(l10n.cancel, role: .cancel) {}
            Button(l10n.reset, role: .destructive) {
                store.resetToDefaults()
            }
        } message: {
            Text(l10n.resetAlertMessage)
        }
    }

    // MARK: - Language

    private var languageCard: some View {
        SettingsCard {
            CardHeader(title: l10n.languageSection)
            SegmentedPill(options: languageOptions, selection: store.behaviorBinding(\.language))
            Text(l10n.languageSubtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Window

    private var windowCard: some View {
        SettingsCard {
            CardHeader(title: l10n.windowSection)
            LumaSlider(
                title: l10n.opacity,
                value: store.behaviorBinding(\.clockOpacity),
                range: ClockLimits.clockOpacity,
                valueText: l10n.percentValue(store.preferences.clockOpacity)
            )
            Hairline()
            ToggleRow(
                title: l10n.lockPosition,
                subtitle: l10n.lockPositionSubtitle,
                isOn: store.behaviorBinding(\.lockPosition)
            )
            Hairline()
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.position)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.textPrimary)
                    Text(l10n.positionSubtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let display = panelController.currentDisplayName {
                        Text(l10n.positionCurrentDisplay(display))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Palette.textTertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .padding(.top, 1)
                    }
                }
                Spacer(minLength: 12)
                PositionGrid(
                    selected: panelController.currentAnchor,
                    l10n: l10n,
                    onSelect: onMovePosition
                )
            }
        }
    }

    // MARK: - Launch at login

    private var launchBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin.isEnabled },
            set: { launchAtLogin.setEnabled($0) }
        )
    }

    private var startupNotice: (text: String, needsApproval: Bool)? {
        if launchAtLogin.requiresApproval {
            return (l10n.launchNeedsApproval, true)
        }
        if let detail = launchAtLogin.errorDetail {
            return (l10n.launchError(detail), false)
        }
        return nil
    }

    private var startupCard: some View {
        SettingsCard {
            CardHeader(title: l10n.launchSection)
            ToggleRow(
                title: l10n.launchAtLogin,
                subtitle: l10n.launchAtLoginSubtitle,
                isOn: launchBinding
            )
            if let notice = startupNotice {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: notice.needsApproval ? "exclamationmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Palette.accentText)
                            .padding(.top, 1)
                        Text(notice.text)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if notice.needsApproval {
                        LumaButton(title: l10n.openLoginItemsSettings, systemImage: "arrow.up.forward.app", kind: .secondary) {
                            launchAtLogin.openLoginItemsSettings()
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Palette.accent.opacity(0.08))
                )
            }
            Text(l10n.launchTip)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - About

    private var aboutCard: some View {
        SettingsCard {
            HStack(alignment: .center, spacing: 14) {
                BrandMarkView(size: 48)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(AppInfo.displayName)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(Palette.textPrimary)
                        Text("v\(AppInfo.version)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Palette.textTertiary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule(style: .continuous).fill(Palette.fieldBg))
                    }
                    Text(l10n.aboutDescription)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
            }
            Hairline()
            HStack(spacing: 10) {
                LumaButton(title: l10n.resetToDefaults, systemImage: "arrow.counterclockwise", kind: .destructive) {
                    showResetConfirmation = true
                }
                Spacer(minLength: 8)
                LumaButton(title: l10n.quitApp, systemImage: "power", kind: .secondary) {
                    onQuit()
                }
            }
        }
    }
}

// MARK: - Position grid

/// A compact 3 × 3 mirror of the screen. Each cell places a tiny clock pill in the
/// matching corner, edge or centre; clicking one moves the real clock there.
private struct PositionGrid: View {
    let selected: ClockScreenAnchor?
    let l10n: L10n
    let onSelect: (ClockScreenAnchor) -> Void

    var body: some View {
        VStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { column in
                        if let anchor = ClockScreenAnchor(row: row, column: column) {
                            PositionCell(
                                anchor: anchor,
                                isSelected: selected == anchor,
                                title: l10n.moveToPosition(anchor)
                            ) {
                                onSelect(anchor)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct PositionCell: View {
    let anchor: ClockScreenAnchor
    let isSelected: Bool
    let title: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            ZStack(alignment: anchor.alignment) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isSelected ? Palette.accent.opacity(0.10) : Palette.fieldBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: isSelected ? 1.4 : 1)
                    )
                Capsule(style: .continuous)
                    .fill(markerColor)
                    .frame(width: 13, height: 5)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 4)
            }
            .frame(width: 46, height: 28)
            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var borderColor: Color {
        if isSelected { return Palette.accent }
        if isHovering { return Palette.accent.opacity(0.55) }
        return Palette.fieldBorder
    }

    private var markerColor: Color {
        if isSelected { return Palette.accent }
        if isHovering { return Palette.accentText }
        return Palette.textTertiary
    }
}

private extension ClockScreenAnchor {
    var alignment: Alignment {
        switch self {
        case .topLeft: return .topLeading
        case .topCenter: return .top
        case .topRight: return .topTrailing
        case .middleLeft: return .leading
        case .center: return .center
        case .middleRight: return .trailing
        case .bottomLeft: return .bottomLeading
        case .bottomCenter: return .bottom
        case .bottomRight: return .bottomTrailing
        }
    }
}
