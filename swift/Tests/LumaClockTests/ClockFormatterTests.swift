import XCTest
@testable import LumaClockKit

final class ClockFormatterTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return calendar
    }

    private func preferences(_ configure: (inout ClockPreferences) -> Void = { _ in }) -> ClockPreferences {
        var preferences = ClockPreferences.standard
        configure(&preferences)
        return preferences
    }

    private func date(hour: Int, minute: Int, second: Int, day: Int = 21) -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = second
        return calendar.date(from: components)!
    }

    func testDefaultSampleIs24HourWithSeconds() {
        let prefs = preferences()
        XCTAssertTrue(prefs.use24Hour)
        XCTAssertTrue(prefs.showSeconds)
        XCTAssertFalse(prefs.showDate)

        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(calendar: calendar), preferences: prefs, calendar: calendar)
        XCTAssertEqual(display.hour, "19")
        XCTAssertEqual(display.minute, "22")
        XCTAssertEqual(display.second, "27")
        XCTAssertNil(display.meridiem)
        XCTAssertNil(display.dateText)
        XCTAssertEqual(display.accessibilityText, "19:22:27")
    }

    func testTwelveHourFormatting() {
        let prefs = preferences { $0.use24Hour = false }

        let evening = ClockFormatter.display(for: date(hour: 19, minute: 22, second: 27), preferences: prefs, calendar: calendar)
        XCTAssertEqual(evening.hour, "7")
        XCTAssertEqual(evening.minute, "22")
        XCTAssertEqual(evening.second, "27")
        XCTAssertEqual(evening.meridiem, "PM")

        let midnight = ClockFormatter.display(for: date(hour: 0, minute: 5, second: 9), preferences: prefs, calendar: calendar)
        XCTAssertEqual(midnight.hour, "12")
        XCTAssertEqual(midnight.minute, "05")
        XCTAssertEqual(midnight.meridiem, "AM")

        let noon = ClockFormatter.display(for: date(hour: 12, minute: 30, second: 0), preferences: prefs, calendar: calendar)
        XCTAssertEqual(noon.hour, "12")
        XCTAssertEqual(noon.meridiem, "PM")
    }

    func testTwentyFourHourMidnightUsesDoubleDigits() {
        let prefs = preferences()
        let display = ClockFormatter.display(for: date(hour: 0, minute: 5, second: 9), preferences: prefs, calendar: calendar)
        XCTAssertEqual(display.hour, "00")
        XCTAssertEqual(display.minute, "05")
        XCTAssertEqual(display.second, "09")
        XCTAssertNil(display.meridiem)
    }

    func testEnglishIsDefaultDateAndAccessibilityLanguage() {
        let prefs = preferences {
            $0.showDate = true
            $0.showWeekday = true
        }
        XCTAssertEqual(prefs.language, .english)

        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(calendar: calendar), preferences: prefs, calendar: calendar)
        XCTAssertEqual(display.dateText, "Dec 21 · Mon")
        XCTAssertEqual(display.accessibilityText, "19:22:27, Dec 21, Mon")
    }

    func testChineseDateAndAccessibility() {
        let prefs = preferences {
            $0.language = .simplifiedChinese
            $0.showDate = true
            $0.showWeekday = true
        }
        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(calendar: calendar), preferences: prefs, calendar: calendar)
        XCTAssertEqual(display.dateText, "12月21日 · 周一")
        XCTAssertEqual(display.accessibilityText, "19点22分27秒，12月21日 · 周一")

        var twelveHour = prefs
        twelveHour.use24Hour = false
        let afternoon = ClockFormatter.display(for: ClockFormatter.sampleDate(calendar: calendar), preferences: twelveHour, calendar: calendar)
        XCTAssertEqual(afternoon.meridiem, "PM")
        XCTAssertTrue(afternoon.accessibilityText.hasPrefix("下午 7点22分27秒"))
    }

    func testDateWithoutWeekday() {
        let prefs = preferences {
            $0.showDate = true
            $0.showWeekday = false
        }
        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(calendar: calendar), preferences: prefs, calendar: calendar)
        XCTAssertEqual(display.dateText, "Dec 21")
    }

    func testDateFormattingFollowsLanguageSwitch() {
        var prefs = preferences {
            $0.showDate = true
            $0.showWeekday = true
        }
        XCTAssertEqual(ClockFormatter.display(for: date(hour: 9, minute: 5, second: 3), preferences: prefs, calendar: calendar).dateText, "Dec 21 · Mon")
        prefs.language = .simplifiedChinese
        XCTAssertEqual(ClockFormatter.display(for: date(hour: 9, minute: 5, second: 3), preferences: prefs, calendar: calendar).dateText, "12月21日 · 周一")
    }

    func testSecondsToggleOnlyAffectsSpokenDescription() {
        let prefs = preferences { $0.showSeconds = false }
        let display = ClockFormatter.display(for: ClockFormatter.sampleDate(calendar: calendar), preferences: prefs, calendar: calendar)
        // The view hides the seconds column; the formatter keeps the raw value for it.
        XCTAssertEqual(display.second, "27")
        XCTAssertEqual(display.accessibilityText, "19:22")
    }
}
