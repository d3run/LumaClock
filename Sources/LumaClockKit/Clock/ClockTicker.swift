import Foundation
import Combine

/// A wall-clock heartbeat aligned to second (or minute) boundaries. The timer lives in
/// the common run-loop mode so the clock keeps ticking while dragging or tracking menus.
@MainActor
public final class ClockTicker: NSObject, ObservableObject {
    @Published public private(set) var now: Date
    /// Optional gate that returns a key describing what would be drawn at a given
    /// date. Ticks whose key matches the last published one are skipped, so hidden
    /// seconds or a stopped colon do not trigger pointless view re-renders.
    public var tickKey: ((Date) -> String)?
    private var lastPublishedKey: String?
    private var timer: Timer?
    private var _interval: TimeInterval = 1

    /// How often the timer fires, aligned to wall-clock boundaries. One second while
    /// seconds or a blinking colon are visible; sixty seconds when the clock only
    /// changes once a minute, cutting idle wakeups by 60x in that configuration.
    public var interval: TimeInterval {
        get { _interval }
        set {
            let clamped = max(1, newValue)
            guard clamped != _interval else { return }
            _interval = clamped
            if timer != nil { reschedule() }
        }
    }

    public init(now: Date = Date(), autostart: Bool = true) {
        self.now = now
        super.init()
        if autostart { start() }
    }

    deinit {
        timer?.invalidate()
    }

    public func start() {
        guard timer == nil else { return }
        let step = max(1, _interval)
        let next = Self.nextFireDate(after: Date(), interval: step)
        let timer = Timer(
            fireAt: next,
            interval: step,
            target: self,
            selector: #selector(handleTick(_:)),
            userInfo: nil,
            repeats: true
        )
        // A small tolerance lets the system coalesce our wakeup with other timers;
        // 50 ms is imperceptible on a clock that shows whole seconds.
        timer.tolerance = min(0.1, step * 0.05)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
        lastPublishedKey = nil
    }

    public func refresh() {
        let date = Date()
        lastPublishedKey = tickKey?(date)
        now = date
    }

    public var isRunning: Bool { timer != nil }

    /// First wall-clock boundary strictly after `date` for the given interval.
    nonisolated static func nextFireDate(after date: Date, interval: TimeInterval) -> Date {
        let step = max(1, interval)
        let seconds = date.timeIntervalSince1970
        let next = (floor(seconds / step) + 1) * step
        return Date(timeIntervalSince1970: next)
    }

    private func reschedule() {
        timer?.invalidate()
        timer = nil
        start()
    }

    @objc private func handleTick(_ timer: Timer) {
        processTick(at: Date())
    }

    /// Advances the clock to `date`, skipping the publish when the tick gate reports
    /// that nothing visible changed. Exposed for unit tests.
    func processTick(at date: Date) {
        if let tickKey {
            let key = tickKey(date)
            guard key != lastPublishedKey else { return }
            lastPublishedKey = key
        }
        now = date
    }
}
