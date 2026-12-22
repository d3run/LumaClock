import Foundation

public struct ClockDisplay: Equatable, Sendable {
    public let hour: String
    public let minute: String
    public let second: String
    public let meridiem: String?
    public let dateText: String?
    public let accessibilityText: String

    public init(hour: String, minute: String, second: String, meridiem: String?, dateText: String?, accessibilityText: String) {
        self.hour = hour
        self.minute = minute
        self.second = second
        self.meridiem = meridiem
        self.dateText = dateText
        self.accessibilityText = accessibilityText
    }
}

public enum ClockFormatter {
    private static let weekdaysChinese = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
    private static let weekdaysEnglish = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private static let monthsEnglish = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    /// Pre-built two-digit strings avoid the relatively costly `String(format:)` on every tick.
    private static let twoDigitTable: [String] = (0..<60).map { $0 < 10 ? "0\($0)" : "\($0)" }

    private static func twoDigit(_ value: Int) -> String {
        if value >= 0, value < twoDigitTable.count { return twoDigitTable[value] }
        return String(format: "%02d", value)
    }

    /// Formats a date according to the user's time and language preferences. Pure and
    /// deterministic so it can be unit-tested with a fixed calendar and time zone.
    ///
    /// The hot path (hours, minutes, seconds) uses plain integer arithmetic on the
    /// calendar's time zone offset instead of asking `Calendar` for components every
    /// second; date text still goes through `Calendar` so weekday and month names stay
    /// correct for every calendar and locale.
    public static func display(
        for date: Date,
        preferences: ClockPreferences,
        calendar: Calendar = .current
    ) -> ClockDisplay {
        let secondsSinceEpoch = Int(floor(date.timeIntervalSince1970))
        let localSeconds = secondsSinceEpoch + calendar.timeZone.secondsFromGMT(for: date)
        let secondOfDay = ((localSeconds % 86_400) + 86_400) % 86_400
        let hour24 = secondOfDay / 3_600
        let minute = (secondOfDay % 3_600) / 60
        let second = secondOfDay % 60

        let hourText: String
        let meridiem: String?
        if preferences.use24Hour {
            hourText = twoDigit(hour24)
            meridiem = nil
        } else {
            let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
            hourText = String(hour12)
            meridiem = hour24 < 12 ? "AM" : "PM"
        }
        let minuteText = twoDigit(minute)
        let secondText = twoDigit(second)

        var dateText: String?
        if preferences.showDate {
            let components = calendar.dateComponents([.month, .day, .weekday], from: date)
            let month = components.month ?? 1
            let day = components.day ?? 1
            let weekday = components.weekday ?? 1
            let weekdayIndex = (weekday - 1 + 7) % 7
            let dateBase: String
            let weekdayText: String
            switch preferences.language {
            case .english:
                dateBase = "\(monthsEnglish[(month - 1 + 12) % 12]) \(day)"
                weekdayText = weekdaysEnglish[weekdayIndex]
            case .simplifiedChinese:
                dateBase = "\(month)月\(day)日"
                weekdayText = weekdaysChinese[weekdayIndex]
            }
            dateText = preferences.showWeekday ? "\(dateBase) · \(weekdayText)" : dateBase
        }

        let spoken: String
        switch preferences.language {
        case .english:
            var value = "\(hourText):\(minuteText)"
            if preferences.showSeconds {
                value += ":\(secondText)"
            }
            if let meridiem {
                value += " \(meridiem)"
            }
            if let dateText {
                value += ", " + dateText.replacingOccurrences(of: " · ", with: ", ")
            }
            spoken = value
        case .simplifiedChinese:
            var value = ""
            if let meridiem {
                value += (meridiem == "AM" ? "上午 " : "下午 ")
            }
            value += "\(Int(hourText) ?? 0)点\(minute)分"
            if preferences.showSeconds {
                value += "\(second)秒"
            }
            if let dateText {
                value += "，\(dateText)"
            }
            spoken = value
        }

        return ClockDisplay(
            hour: hourText,
            minute: minuteText,
            second: secondText,
            meridiem: meridiem,
            dateText: dateText,
            accessibilityText: spoken
        )
    }

    /// A stable, attractive time used by preset thumbnails: 19:22:27.
    public static func sampleDate(calendar: Calendar = .current) -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 21
        components.hour = 19
        components.minute = 22
        components.second = 27
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 1_797_861_747)
    }
}
