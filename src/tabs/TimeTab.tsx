import { Card, CardHeader, Hairline, SegmentedPill, ToggleRow } from "../components";
import { useApp } from "../state";

export function TimeTab() {
  const { prefs, l10n, run } = useApp();

  return (
    <div className="tab-content">
      <Card>
        <CardHeader title={l10n.timeFormat} />
        <SegmentedPill
          options={[
            { value: true, label: l10n.format24 },
            { value: false, label: l10n.format12 },
          ]}
          value={prefs.use24Hour}
          ariaLabel={l10n.timeFormat}
          onChange={(enabled) => {
            void run("set_use_24_hour", { enabled });
          }}
        />
        <p className="hint-text small">
          {prefs.use24Hour ? l10n.format24Description : l10n.format12Description}
        </p>
      </Card>

      <Card>
        <CardHeader title={l10n.whatToShow} />
        <ToggleRow
          title={l10n.showSeconds}
          subtitle={l10n.showSecondsSubtitle}
          checked={prefs.showSeconds}
          onChange={(enabled) => {
            void run("set_show_seconds", { enabled });
          }}
        />
        <Hairline />
        <ToggleRow
          title={l10n.blinkColon}
          subtitle={l10n.blinkColonSubtitle}
          checked={prefs.blinkColon}
          onChange={(enabled) => {
            void run("set_blink_colon", { enabled });
          }}
        />
        <Hairline />
        <ToggleRow
          title={l10n.showDate}
          subtitle={l10n.showDateSubtitle}
          checked={prefs.showDate}
          onChange={(enabled) => {
            void run("set_show_date", { enabled });
          }}
        />
        <Hairline />
        <ToggleRow
          title={l10n.showWeekday}
          subtitle={l10n.showWeekdaySubtitle}
          checked={prefs.showWeekday}
          disabled={!prefs.showDate}
          onChange={(enabled) => {
            void run("set_show_weekday", { enabled });
          }}
        />
      </Card>
    </div>
  );
}
