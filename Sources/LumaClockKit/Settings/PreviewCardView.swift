import Combine
import SwiftUI

/// Live preview shown at the top of every settings tab. It renders the exact same
/// `ClockFaceView` as the floating panel, scaled to a comfortable preview size.
struct PreviewCardView: View {
    let preferences: ClockPreferences
    let l10n: L10n
    let ticker: ClockTicker
    @Binding var backdrop: PreviewBackdrop

    var body: some View {
        let sample = previewPreferences

        ZStack {
            DesktopBackdrop(backdrop: backdrop)

            // The ticker updates the AppKit face directly instead of publishing to
            // SwiftUI, so a running preview never re-evaluates the settings body.
            LivePreviewFace(preferences: sample, ticker: ticker)
                .fixedSize()
        }
        .frame(maxWidth: .infinity)
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(backdrop == .dark ? Color.white.opacity(0.10) : Color.white.opacity(0.65), lineWidth: 1)
        )
        .overlay(alignment: .topLeading) {
            liveBadge.padding(14)
        }
        .overlay(alignment: .topTrailing) {
            backdropSwitcher.padding(12)
        }
        .shadow(color: Color.black.opacity(0.20), radius: 14, x: 0, y: 8)
    }

    private var previewPreferences: ClockPreferences {
        var sample = preferences
        let scaled = 28 + (preferences.fontSize - 32) * 0.18
        sample.fontSize = min(42, max(24, scaled))
        sample.normalize()
        return sample
    }

    private var liveBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color(hex: 0x7BE495))
                .frame(width: 6, height: 6)
                .shadow(color: Color(hex: 0x7BE495).opacity(0.8), radius: 3)
            Text(l10n.livePreview)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(backdrop.labelColor.opacity(0.92))
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Capsule(style: .continuous).fill(backdrop.pillBackground))
        .overlay(Capsule(style: .continuous).stroke(backdrop.labelColor.opacity(0.12), lineWidth: 0.8))
    }

    private var backdropSwitcher: some View {
        HStack(spacing: 2) {
            ForEach(PreviewBackdrop.allCases) { option in
                backdropButton(option)
            }
        }
        .padding(3)
        .background(Capsule(style: .continuous).fill(backdrop.pillBackground))
        .overlay(Capsule(style: .continuous).stroke(backdrop.labelColor.opacity(0.14), lineWidth: 0.8))
    }

    private func backdropButton(_ option: PreviewBackdrop) -> some View {
        let selected = backdrop == option
        return Button {
            withAnimation(.easeOut(duration: 0.2)) {
                backdrop = option
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: option.icon)
                    .font(.system(size: 9.5, weight: .semibold))
                Text(backdropName(option))
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(selected ? backdrop.activeLabelColor : backdrop.labelColor.opacity(0.62))
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background {
                if selected {
                    Capsule(style: .continuous).fill(backdrop.activePillBackground)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(l10n.previewAccessibility(backdropName(option)))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func backdropName(_ option: PreviewBackdrop) -> String {
        switch option {
        case .dark: return l10n.dark
        case .light: return l10n.light
        }
    }
}

/// Live preview clock that subscribes to the preview ticker itself. Only the AppKit
/// face view is refreshed each second; the surrounding SwiftUI card stays untouched.
struct LivePreviewFace: NSViewRepresentable {
    let preferences: ClockPreferences
    let ticker: ClockTicker

    @MainActor
    final class Coordinator {
        let faceView = ClockFaceNSView(context: .preview)
        private var cancellable: AnyCancellable?
        private var preferences: ClockPreferences?

        init(ticker: ClockTicker) {
            cancellable = ticker.$now
                .removeDuplicates()
                .sink { [weak self] date in
                    MainActor.assumeIsolated {
                        self?.render(at: date)
                    }
                }
        }

        func update(preferences: ClockPreferences, date: Date) {
            self.preferences = preferences
            render(at: date)
        }

        private func render(at date: Date) {
            guard let preferences else { return }
            let display = ClockFormatter.display(for: date, preferences: preferences)
            let dimmed = preferences.blinkColon && (Int(floor(date.timeIntervalSince1970)) % 2 == 1)
            faceView.update(preferences: preferences, display: display, colonDimmed: dimmed)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(ticker: ticker)
    }

    func makeNSView(context: Context) -> ClockFaceNSView {
        context.coordinator.faceView
    }

    func updateNSView(_ nsView: ClockFaceNSView, context: Context) {
        context.coordinator.update(preferences: preferences, date: ticker.now)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: ClockFaceNSView, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }
}
