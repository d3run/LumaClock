import AppKit
import SwiftUI

/// Hosts the SwiftUI settings experience in a fixed-size, chromeless window with
/// full-height sidebar, hidden title and the standard traffic-light buttons.
@MainActor
public final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private let store: ClockStore
    private let launchAtLogin: LaunchAtLoginManager
    private let persistWindowFrame: Bool
    public let navigation: SettingsNavigation
    /// Called after the user closes the window so the owner can release it and give
    /// the memory back until settings are opened again.
    public var onWindowClose: (() -> Void)?

    private static let frameAutosaveName = "LumaClock.SettingsWindow"

    public init(
        store: ClockStore,
        launchAtLogin: LaunchAtLoginManager,
        panelController: ClockPanelController,
        initialTab: SettingsTab = .appearance,
        persistWindowFrame: Bool = true,
        onMovePosition: @escaping (ClockScreenAnchor) -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.store = store
        self.launchAtLogin = launchAtLogin
        self.persistWindowFrame = persistWindowFrame
        self.navigation = SettingsNavigation(initialTab: initialTab)

        super.init(window: nil)

        let rootView = SettingsView(
            store: store,
            launchAtLogin: launchAtLogin,
            navigation: navigation,
            panelController: panelController,
            onMovePosition: onMovePosition,
            onQuit: onQuit
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = NSRect(x: 0, y: 0, width: SettingsLayout.width, height: SettingsLayout.windowHeight)
        hostingView.autoresizingMask = [.width, .height]

        let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        let targetFrame = NSRect(x: 0, y: 0, width: SettingsLayout.width, height: SettingsLayout.windowHeight)
        let contentRect = NSWindow.contentRect(forFrameRect: targetFrame, styleMask: styleMask)
        let window = NSWindow(
            contentRect: contentRect,
            styleMask: styleMask,
            backing: .buffered,
            defer: false
        )
        window.title = L10n(store.preferences.language).settingsWindowTitle
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.backgroundColor = NSColor(hex: 0x1A1C21)
        window.contentView = hostingView
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.delegate = self
        window.setFrame(targetFrame, display: false)
        window.center()
        if persistWindowFrame {
            window.setFrameAutosaveName(Self.frameAutosaveName)
        }
        restoreWindowFrameIfNeeded(window)

        self.window = window
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func updateWindowTitle(_ title: String) {
        window?.title = title
    }

    public func show(tab: SettingsTab? = nil) {
        if let tab { navigation.selectedTab = tab }
        launchAtLogin.refresh()
        guard let window else { return }
        restoreWindowFrameIfNeeded(window)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        updatePreviewTicker()
    }

    // MARK: - Preview ticker lifecycle

    public func windowDidMiniaturize(_ notification: Notification) {
        navigation.previewTicker.stop()
    }

    public func windowDidDeminiaturize(_ notification: Notification) {
        updatePreviewTicker()
    }

    public func windowWillClose(_ notification: Notification) {
        navigation.previewTicker.stop()
        if persistWindowFrame {
            window?.saveFrame(usingName: Self.frameAutosaveName)
        }
        // Let the close finish before the owner drops its reference to this controller.
        DispatchQueue.main.async { [weak self] in
            self?.onWindowClose?()
        }
    }

    /// Runs the preview ticker only while the window is on screen and not minimized.
    /// Closing or minimizing the window stops it completely, so a closed Settings
    /// window costs zero timer wakeups.
    private func updatePreviewTicker() {
        guard let window, window.isVisible, !window.isMiniaturized else {
            navigation.previewTicker.stop()
            return
        }
        navigation.previewTicker.refresh()
        navigation.previewTicker.start()
    }

    private func restoreWindowFrameIfNeeded(_ window: NSWindow) {
        let expectedSize = NSSize(width: SettingsLayout.width, height: SettingsLayout.windowHeight)
        let sizeMatches = abs(window.frame.width - expectedSize.width) < 0.5 && abs(window.frame.height - expectedSize.height) < 0.5
        let visible = NSScreen.screens.contains { window.frame.intersection($0.visibleFrame).width > 160 && window.frame.intersection($0.visibleFrame).height > 120 }
        if !sizeMatches || !visible {
            window.setContentSize(expectedSize)
            window.setFrame(NSRect(origin: window.frame.origin, size: expectedSize), display: false)
            window.center()
        }
    }
}
