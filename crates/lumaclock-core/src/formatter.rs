use crate::preferences::{AppLanguage, ClockPreferences};
use chrono::{DateTime, Datelike, TimeZone, Timelike};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClockDisplay {
    pub hour: String,
    pub minute: String,
    pub second: String,
    pub meridiem: Option<String>,
    pub date_text: Option<String>,
    pub accessibility_text: String,
}

const WEEKDAYS_ZH: [&str; 7] = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"];
const WEEKDAYS_EN: [&str; 7] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const MONTHS_EN: [&str; 12] = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];

fn two_digit(value: u32) -> String {
    format!("{value:02}")
}

/// Formats a date according to the user's time and language preferences. Pure and
/// deterministic so it can be unit-tested with a fixed time zone.
pub fn display<Tz: TimeZone>(date: &DateTime<Tz>, preferences: &ClockPreferences) -> ClockDisplay {
    let hour24 = date.hour();
    let minute = date.minute();
    let second = date.second();

    let (hour_text, meridiem) = if preferences.use_24_hour {
        (two_digit(hour24), None)
    } else {
        let hour12 = match hour24 % 12 {
            0 => 12,
            other => other,
        };
        (
            hour12.to_string(),
            Some(if hour24 < 12 { "AM" } else { "PM" }.to_string()),
        )
    };
    let minute_text = two_digit(minute);
    let second_text = two_digit(second);

    let mut date_text = None;
    if preferences.show_date {
        let month = date.month();
        let day = date.day();
        let weekday_index = date.weekday().num_days_from_sunday() as usize;
        let (date_base, weekday_text) = match preferences.language {
            AppLanguage::English => (
                format!("{} {}", MONTHS_EN[((month as usize) + 11) % 12], day),
                WEEKDAYS_EN[weekday_index].to_string(),
            ),
            AppLanguage::SimplifiedChinese => (
                format!("{month}月{day}日"),
                WEEKDAYS_ZH[weekday_index].to_string(),
            ),
        };
        let text = if preferences.show_weekday {
            format!("{date_base} · {weekday_text}")
        } else {
            date_base
        };
        date_text = Some(text);
    }

    let spoken = match preferences.language {
        AppLanguage::English => {
            let mut value = format!("{hour_text}:{minute_text}");
            if preferences.show_seconds {
                value.push_str(&format!(":{second_text}"));
            }
            if let Some(meridiem) = &meridiem {
                value.push(' ');
                value.push_str(meridiem);
            }
            if let Some(date_text) = &date_text {
                value.push_str(", ");
                value.push_str(&date_text.replace(" · ", ", "));
            }
            value
        }
        AppLanguage::SimplifiedChinese => {
            let mut value = String::new();
            if let Some(meridiem) = &meridiem {
                value.push_str(if meridiem == "AM" { "上午 " } else { "下午 " });
            }
            value.push_str(&format!(
                "{}点{}分",
                hour_text.parse::<u32>().unwrap_or(0),
                minute
            ));
            if preferences.show_seconds {
                value.push_str(&format!("{second}秒"));
            }
            if let Some(date_text) = &date_text {
                value.push('，');
                value.push_str(date_text);
            }
            value
        }
    };

    ClockDisplay {
        hour: hour_text,
        minute: minute_text,
        second: second_text,
        meridiem,
        date_text,
        accessibility_text: spoken,
    }
}

/// A stable, attractive time used by preset thumbnails: 19:22:27 on 2026-12-21.
pub fn sample_date() -> DateTime<chrono::FixedOffset> {
    let offset = chrono::FixedOffset::east_opt(0).expect("valid offset");
    offset
        .with_ymd_and_hms(2026, 12, 21, 19, 22, 27)
        .single()
        .expect("valid date")
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::preferences::ClockPreferences;

    fn utc(h: u32, m: u32, s: u32) -> DateTime<chrono::FixedOffset> {
        chrono::FixedOffset::east_opt(0)
            .unwrap()
            .with_ymd_and_hms(2026, 12, 21, h, m, s)
            .single()
            .unwrap()
    }

    #[test]
    fn formats_24_hour_and_12_hour() {
        let mut prefs = ClockPreferences::standard();
        let d = display(&utc(19, 22, 27), &prefs);
        assert_eq!((d.hour.as_str(), d.minute.as_str(), d.second.as_str()), ("19", "22", "27"));
        assert_eq!(d.meridiem, None);
        assert_eq!(d.accessibility_text, "19:22:27");

        prefs.use_24_hour = false;
        let d = display(&utc(0, 5, 9), &prefs);
        assert_eq!(d.hour, "12");
        assert_eq!(d.minute, "05");
        assert_eq!(d.meridiem.as_deref(), Some("AM"));
        let d = display(&utc(12, 0, 0), &prefs);
        assert_eq!(d.hour, "12");
        assert_eq!(d.meridiem.as_deref(), Some("PM"));
    }

    #[test]
    fn formats_dates_in_both_languages() {
        let mut prefs = ClockPreferences::standard();
        prefs.show_date = true;
        prefs.show_weekday = true;
        let d = display(&utc(19, 22, 27), &prefs);
        assert_eq!(d.date_text.as_deref(), Some("Dec 21 · Mon"));

        prefs.language = AppLanguage::SimplifiedChinese;
        let d = display(&utc(19, 22, 27), &prefs);
        assert_eq!(d.date_text.as_deref(), Some("12月21日 · 周一"));
        assert_eq!(d.accessibility_text, "19点22分27秒，12月21日 · 周一");

        prefs.show_weekday = false;
        prefs.show_seconds = false;
        let d = display(&utc(19, 22, 27), &prefs);
        assert_eq!(d.date_text.as_deref(), Some("12月21日"));
        assert_eq!(d.accessibility_text, "19点22分，12月21日");
    }
}
