import AppKit

/// Borderless, buttonless, non-activating panel that floats above every window,
/// joins every Space and stays visible over other apps' full-screen windows.
public final class ClockPanel: NSPanel {
    public init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .statusBar
        // `canJoinAllApplications` marks the panel as a system-overlay style window that
        // can join every app's set and full-screen space. Without it the WindowServer
        // swept the panel into the outgoing Space during a trackpad three-finger swipe
        // (Mission Control / Space switch), so the clock blinked out for a moment.
        collectionBehavior = [.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isMovableByWindowBackground = false
        animationBehavior = .none
        isReleasedWhenClosed = false
        isExcludedFromWindowsMenu = true
        // Hover cursor tracking lives in ClockCanvasView's always-active tracking area;
        // mouse-moved events let it switch between resize and open-hand cursors as the
        // pointer moves across the panel without requiring a click first.
        acceptsMouseMovedEvents = true
    }

    public override var canBecomeKey: Bool { false }
    public override var canBecomeMain: Bool { false }
}

enum ResizeCursorProvider {
    static func cursor(for edge: ClockResizeEdge) -> NSCursor {
        if #available(macOS 15.0, *) {
            let position: NSCursor.FrameResizePosition
            switch edge {
            case .top: position = .top
            case .bottom: position = .bottom
            case .left: position = .left
            case .right: position = .right
            case .topLeft: position = .topLeft
            case .topRight: position = .topRight
            case .bottomLeft: position = .bottomLeft
            case .bottomRight: position = .bottomRight
            }
            return NSCursor.frameResize(position: position, directions: .all)
        }

        switch edge {
        case .left, .right:
            return .resizeLeftRight
        case .top, .bottom, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return .resizeUpDown
        }
    }
}
