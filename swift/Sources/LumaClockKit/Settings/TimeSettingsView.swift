import SwiftUI

struct TimeSettingsView: View {
    @ObservedObject var store: ClockStore

    private var l10n: L10n { L10n(store.preferences.language) }

    private var formatOptions: [PillSegment<Bool>] {
        [
            PillSegment(value: true, title: l10n.format24),
            PillSegment(value: false, title: l10n.format12)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            formatCard
            contentCard
        }
    }

    private var formatCard: some View {
        SettingsCard {
            CardHeader(title: l10n.timeFormat)
            SegmentedPill(options: formatOptions, selection: store.timingBinding(\.use24Hour))
            Text(store.preferences.use24Hour ? l10n.format24Description : l10n.format12Description)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var contentCard: some View {
        SettingsCard {
            CardHeader(title: l10n.whatToShow)
            ToggleRow(
                title: l10n.showSeconds,
                subtitle: l10n.showSecondsSubtitle,
                isOn: store.timingBinding(\.showSeconds)
            )
            Hairline()
            ToggleRow(
                title: l10n.blinkColon,
                subtitle: l10n.blinkColonSubtitle,
                isOn: store.timingBinding(\.blinkColon)
            )
            Hairline()
            ToggleRow(
                title: l10n.showDate,
                subtitle: l10n.showDateSubtitle,
                isOn: store.timingBinding(\.showDate)
            )
            Hairline()
            ToggleRow(
                title: l10n.showWeekday,
                subtitle: l10n.showWeekdaySubtitle,
                isOn: store.timingBinding(\.showWeekday),
                disabled: !store.preferences.showDate
            )
        }
    }
}
