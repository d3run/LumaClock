import AppKit
import Combine

/// Owns the floating clock panel: positioning, persistence, live resizing and the
/// borderless window behaviour (always on top, all Spaces, full-screen auxiliary).
@MainActor
public final class ClockPanelController: NSObject, NSWindowDelegate, ObservableObject {
    private struct ResizeSession {
        let edge: ClockResizeEdge
        let initialFrame: CGRect
        let initialFontSize: Double
        let startMouse: CGPoint
    }

    private let store: ClockStore
    private let ticker: ClockTicker
    private let defaults: UserDefaults
    private let panel: ClockPanel
    private let canvas: ClockCanvasView
    private let faceView: ClockFaceNSView
    private var pendingTick: (date: Date, display: ClockDisplay, dimmed: Bool)?

    private var cancellables = Set<AnyCancellable>()
    private var resizeSession: ResizeSession?
    private var isInteractiveResize = false

    private let originXKey = "LumaClock.clockOriginX.v1"
    private let originYKey = "LumaClock.clockOriginY.v1"

    /// The preset spot the clock currently sits at, or nil when it has been dragged
    /// somewhere else. Observed by the settings position grid.
    @Published public private(set) var currentAnchor: ClockScreenAnchor?
    /// Name of the display the clock currently occupies, e.g. "Built-in Retina Display".
    @Published public private(set) var currentDisplayName: String?

    /// Supplies the right-click / Control-click menu. Injected by the app delegate so
    /// menu actions can live on the delegate.
    public var menuBuilder: (() -> NSMenu)?

    public init(store: ClockStore, ticker: ClockTicker? = nil, defaults: UserDefaults = .standard) {
        let ticker = ticker ?? ClockTicker()
        self.store = store
        self.ticker = ticker
        self.defaults = defaults

        let face = ClockFaceNSView(context: .panel)
        let canvas = ClockCanvasView(faceView: face)
        self.faceView = face
        self.canvas = canvas
        self.panel = ClockPanel(contentRect: NSRect(x: 0, y: 0, width: 240, height: 90))

        super.init()

        // Only redraw when something visible actually changes: hiding seconds (with
        // the colon blink off) reduces the panel to one redraw per minute. The gate
        // also caches the formatted display so the tick handler never formats twice.
        ticker.tickKey = { [weak self] date in
            guard let self else { return "" }
            let preferences = self.store.preferences
            let display = ClockFormatter.display(for: date, preferences: preferences)
            let dimmed = preferences.blinkColon && (Int(floor(date.timeIntervalSince1970)) % 2 == 1)
            self.pendingTick = (date, display, dimmed)
            return "\(display.hour)\(display.minute)\(display.second)|\(display.meridiem ?? "")|\(display.dateText ?? "")|\(dimmed)"
        }

        panel.delegate = self
        panel.contentView = canvas

        canvas.menuProvider = { [weak self] in self?.menuBuilder?() ?? NSMenu() }
        canvas.onResizeBegin = { [weak self] edge, point in self?.beginResize(edge: edge, at: point) }
        canvas.onResizeDrag = { [weak self] edge, point in self?.dragResize(edge: edge, to: point) }
        canvas.onResizeEnd = { [weak self] edge in self?.endResize(edge: edge) }

        canvas.setDragEnabled(!store.preferences.lockPosition)
        canvas.setResizeEnabled(!store.preferences.lockPosition)

        observePreferences()
        observeTicker()
        updateTickerCadence()
        refreshFace()
        applyInitialFrame()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged(_:)),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(activeSpaceChanged(_:)),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screensDidSleep(_:)),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screensDidWake(_:)),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidHide(_:)),
            name: NSApplication.didHideNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidUnhide(_:)),
            name: NSApplication.didUnhideNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    // MARK: - Public control

    public func show() {
        panel.orderFrontRegardless()
    }

    public func hide() {
        panel.orderOut(nil)
    }

    /// Moves the clock to one of the nine preset spots on the display it currently
    /// occupies, so with multiple displays it never jumps to another screen.
    public func move(to anchor: ClockScreenAnchor) {
        let size = measuredSize()
        let target = screen(for: panel.frame)
        guard let visible = target?.visibleFrame ?? NSScreen.main?.visibleFrame else { return }
        let frame = ClockPositionGeometry.frame(
            for: anchor,
            size: size,
            in: visible,
            margin: ClockPositionGeometry.defaultMargin
        )
        setPanelFrame(clampedFrame(frame, preferredScreen: target))
    }

    /// Moves the clock to the top-right spot on the display it currently occupies.
    public func resetPosition() {
        move(to: .topRight)
    }

    /// Current frame origin in screen coordinates, captured when saving a style.
    public var currentClockOrigin: SavedStylePosition {
        SavedStylePosition(x: Double(panel.frame.minX), y: Double(panel.frame.minY))
    }

    /// Moves the clock back to a saved style's position. The frame is clamped to the
    /// visible area of the display it lands on, and the face is refreshed first so
    /// the size matches the style's font size before positioning.
    public func restorePosition(_ saved: SavedStylePosition) {
        refreshFace()
        let size = measuredSize()
        let frame = CGRect(x: saved.x, y: saved.y, width: size.width, height: size.height)
        let target = screenWithLargestIntersection(frame) ?? screen(for: panel.frame)
        setPanelFrame(clampedFrame(frame, preferredScreen: target))
    }

    public var clockWindow: NSWindow { panel }

    // MARK: - Preference observation

    private func observePreferences() {
        store.$preferences
            .removeDuplicates()
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.preferencesDidChange()
                }
            }
            .store(in: &cancellables)
    }

    private func observeTicker() {
        ticker.$now
            .removeDuplicates()
            .sink { [weak self] date in
                MainActor.assumeIsolated {
                    self?.tickerDidTick(date)
                }
            }
            .store(in: &cancellables)
    }

    /// A single tick produces one CoreText scene update. The display cached by the
    /// ticker's gate is reused when the date matches, so formatting runs once a second.
    private func tickerDidTick(_ date: Date) {
        let state: (display: ClockDisplay, dimmed: Bool)
        if let pending = pendingTick, pending.date == date {
            state = (pending.display, pending.dimmed)
            pendingTick = nil
        } else {
            state = displayState(for: date)
        }
        faceView.update(preferences: store.preferences, display: state.display, colonDimmed: state.dimmed)
    }

    private func displayState(for date: Date) -> (display: ClockDisplay, dimmed: Bool) {
        let preferences = store.preferences
        let display = ClockFormatter.display(for: date, preferences: preferences)
        let dimmed = preferences.blinkColon && (Int(floor(date.timeIntervalSince1970)) % 2 == 1)
        return (display, dimmed)
    }

    /// Re-renders the face for the current preferences without waiting for the next tick.
    private func refreshFace() {
        pendingTick = nil
        let state = displayState(for: ticker.now)
        faceView.update(preferences: store.preferences, display: state.display, colonDimmed: state.dimmed)
    }

    /// Seconds visible or colon blinking needs a one-second cadence; a clock that only
    /// changes once a minute sleeps between minute boundaries instead.
    private func updateTickerCadence() {
        let preferences = store.preferences
        let needsEverySecond = preferences.showSeconds || preferences.blinkColon
        ticker.interval = needsEverySecond ? 1 : 60
    }

    private func preferencesDidChange() {
        let preferences = store.preferences
        let unlocked = !preferences.lockPosition
        canvas.setDragEnabled(unlocked)
        canvas.setResizeEnabled(unlocked)

        let previousInterval = ticker.interval
        updateTickerCadence()
        let cadenceChanged = ticker.interval != previousInterval
        if cadenceChanged, ticker.isRunning {
            // Refreshing updates the cached display and the face in one pass, which
            // also matters when showing/hiding seconds changes the panel width.
            ticker.refresh()
        } else {
            refreshFace()
        }

        guard !isInteractiveResize else { return }

        let measured = measuredSize()
        let current = panel.frame
        if abs(measured.width - current.width) > 0.5 || abs(measured.height - current.height) > 0.5 {
            layoutClock(size: measured)
        }
    }

    // MARK: - Sizing & positioning

    private func measuredSize() -> CGSize {
        let size = faceView.intrinsicContentSize
        guard size.width > 4, size.height > 4 else {
            return CGSize(width: 220, height: 80)
        }
        return CGSize(width: ceil(size.width), height: ceil(size.height))
    }

    private func applyInitialFrame() {
        let size = measuredSize()
        var frame: CGRect
        if let origin = restoredOrigin(for: size) {
            frame = clampedFrame(CGRect(origin: origin, size: size), preferredScreen: screen(for: CGRect(origin: origin, size: size)))
        } else {
            frame = defaultFrame(for: size)
        }
        panel.setFrame(frame, display: false)
        canvas.needsLayout = true
        canvas.layoutSubtreeIfNeeded()
        saveOrigin()
        updateCurrentPosition()
    }

    private func defaultFrame(for size: CGSize) -> CGRect {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let screen else {
            return CGRect(x: 100, y: 100, width: size.width, height: size.height)
        }
        let frame = ClockPositionGeometry.frame(
            for: .topRight,
            size: size,
            in: screen.visibleFrame,
            margin: ClockPositionGeometry.defaultMargin
        )
        return clampedFrame(frame, preferredScreen: screen)
    }

    private func restoredOrigin(for size: CGSize) -> CGPoint? {
        guard defaults.object(forKey: originXKey) != nil, defaults.object(forKey: originYKey) != nil else {
            return nil
        }
        let frame = CGRect(
            x: defaults.double(forKey: originXKey),
            y: defaults.double(forKey: originYKey),
            width: size.width,
            height: size.height
        )
        guard let target = screenWithLargestIntersection(frame) else { return nil }
        return clampedFrame(frame, preferredScreen: target).origin
    }

    /// Keeps the top-left corner fixed when the clock's intrinsic size changes, then
    /// nudges the frame back inside the visible screen area if it would overflow.
    private func layoutClock(size: CGSize) {
        let current = panel.frame
        let topLeft = CGPoint(x: current.minX, y: current.maxY)
        var frame = CGRect(x: topLeft.x, y: topLeft.y - size.height, width: size.width, height: size.height)
        frame = clampedFrame(frame, preferredScreen: screen(for: current))
        setPanelFrame(frame)
    }

    private func setPanelFrame(_ frame: CGRect) {
        panel.setFrame(frame, display: true)
        canvas.needsLayout = true
        canvas.layoutSubtreeIfNeeded()
        saveOrigin()
        updateCurrentPosition()
    }

    /// Recomputes which preset spot (if any) and which display the clock now occupies.
    /// Only publishes when something actually changed, so dragging across the screen
    /// does not spam SwiftUI updates.
    private func updateCurrentPosition() {
        let frame = panel.frame
        let size = measuredSize()
        let target = screen(for: frame)
        let anchor = target.flatMap { screen -> ClockScreenAnchor? in
            ClockScreenAnchor.allCases.first { candidate in
                let expected = ClockPositionGeometry.frame(
                    for: candidate,
                    size: size,
                    in: screen.visibleFrame,
                    margin: ClockPositionGeometry.defaultMargin
                )
                return abs(expected.minX - frame.minX) < 1.5 && abs(expected.minY - frame.minY) < 1.5
            }
        }
        let displayName = target?.localizedName
        if currentAnchor != anchor { currentAnchor = anchor }
        if currentDisplayName != displayName { currentDisplayName = displayName }
    }

    private func saveOrigin() {
        let origin = panel.frame.origin
        defaults.set(Double(origin.x), forKey: originXKey)
        defaults.set(Double(origin.y), forKey: originYKey)
    }

    // MARK: - Screen helpers

    private func screenWithLargestIntersection(_ frame: CGRect) -> NSScreen? {
        var best: (screen: NSScreen, area: CGFloat)?
        for screen in NSScreen.screens {
            let intersection = frame.intersection(screen.frame)
            let area = intersection.isNull ? 0 : intersection.width * intersection.height
            if area > 0, area > (best?.area ?? 0) {
                best = (screen, area)
            }
        }
        return best?.screen
    }

    private func screen(for frame: CGRect) -> NSScreen? {
        if let best = screenWithLargestIntersection(frame) { return best }
        let mouse = NSEvent.mouseLocation
        if let hovered = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) { return hovered }
        return NSScreen.main ?? NSScreen.screens.first
    }

    private func clampedFrame(_ frame: CGRect, preferredScreen: NSScreen?) -> CGRect {
        guard let target = preferredScreen ?? screen(for: frame) else { return frame }
        let visible = target.visibleFrame
        var result = frame
        result.size.width = min(result.size.width, visible.width)
        result.size.height = min(result.size.height, visible.height)
        result.origin.x = min(max(result.origin.x, visible.minX), visible.maxX - result.width)
        result.origin.y = min(max(result.origin.y, visible.minY), visible.maxY - result.height)
        return result
    }

    // MARK: - Interactive edge resizing

    private func beginResize(edge: ClockResizeEdge, at mouse: CGPoint) {
        guard !store.preferences.lockPosition else { return }
        isInteractiveResize = true
        resizeSession = ResizeSession(
            edge: edge,
            initialFrame: panel.frame,
            initialFontSize: store.preferences.fontSize,
            startMouse: mouse
        )
    }

    private func dragResize(edge: ClockResizeEdge, to mouse: CGPoint) {
        guard let session = resizeSession, session.edge == edge else { return }
        let delta = CGSize(width: mouse.x - session.startMouse.x, height: mouse.y - session.startMouse.y)
        let target = ClockResizeGeometry.targetFontSize(
            initialFontSize: session.initialFontSize,
            edge: edge,
            delta: delta,
            initialSize: session.initialFrame.size
        )
        guard abs(target - store.preferences.fontSize) > 0.001 else { return }

        var frame = ClockResizeGeometry.proportionalFrame(
            initialFrame: session.initialFrame,
            initialFontSize: session.initialFontSize,
            targetFontSize: target,
            edge: edge
        )
        frame = clampedFrame(frame, preferredScreen: screen(for: session.initialFrame))
        panel.setFrame(frame, display: true)
        canvas.needsLayout = true
        canvas.layoutSubtreeIfNeeded()
        store.setFontSize(target)
    }

    private func endResize(edge: ClockResizeEdge) {
        guard let session = resizeSession, session.edge == edge else { return }
        resizeSession = nil
        isInteractiveResize = false

        let measured = measuredSize()
        let current = panel.frame
        if abs(measured.width - current.width) > 0.5 || abs(measured.height - current.height) > 0.5 {
            layoutClock(size: measured)
        } else {
            saveOrigin()
        }
    }

    // MARK: - Diagnostics support

    /// Drives the same begin/drag/end path used by the invisible resize handles.
    func debugSimulateResize(edge: ClockResizeEdge, delta: CGSize) {
        let start = CGPoint(x: 500, y: 500)
        beginResize(edge: edge, at: start)
        dragResize(edge: edge, to: CGPoint(x: start.x + delta.width, y: start.y + delta.height))
        endResize(edge: edge)
    }

    var debugCanvas: NSView { canvas }

    var debugFaceView: ClockFaceNSView { faceView }

    var debugTickerInterval: TimeInterval { ticker.interval }

    // MARK: - Window & system notifications

    public func windowDidMove(_ notification: Notification) {
        saveOrigin()
        updateCurrentPosition()
    }

    @objc private func screenParametersChanged(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.ensureOnScreen()
        }
    }

    private func ensureOnScreen() {
        var frame = panel.frame
        frame.size = measuredSize()
        frame = clampedFrame(frame, preferredScreen: screen(for: frame))
        if !frame.equalTo(panel.frame) {
            setPanelFrame(frame)
        }
    }

    @objc private func activeSpaceChanged(_ notification: Notification) {
        // The panel already joins every Space and every app's set, so the WindowServer
        // keeps it visible across Space switches on its own. Re-ordering the window
        // synchronously while the swipe / Mission Control transition was still running
        // made the clock blink out, so only re-assert once the transition has settled
        // and only if the panel is somehow no longer on screen.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self, !self.panel.isVisible else { return }
            self.panel.orderFrontRegardless()
        }
    }

    // MARK: - Power & visibility

    private var isTickerSuspended: Bool = false

    @objc private func screensDidSleep(_ notification: Notification) {
        suspendTicker()
    }

    @objc private func screensDidWake(_ notification: Notification) {
        resumeTicker()
    }

    @objc private func appDidHide(_ notification: Notification) {
        suspendTicker()
    }

    @objc private func appDidUnhide(_ notification: Notification) {
        resumeTicker()
    }

    /// Stops the one-second timer while nothing can see the clock (display asleep or
    /// app hidden) so it produces zero wakeups in those states.
    private func suspendTicker() {
        guard !isTickerSuspended else { return }
        isTickerSuspended = true
        ticker.stop()
    }

    private func resumeTicker() {
        guard isTickerSuspended else { return }
        isTickerSuspended = false
        ticker.refresh()
        ticker.start()
    }
}
