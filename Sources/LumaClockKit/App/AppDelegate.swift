import AppKit
import Combine
import Foundation

public struct LaunchOptions {
    public var openSettings = false
    public var runDiagnostics = false
    public var renderDirectory: String?
    public var profileSeconds: Double?
    public var profileLabel: String?
    public var profileCloseSettings = false
    public var initialTab: SettingsTab = .appearance
    /// When set, the app renders its app icon to this PNG path and exits. Used by
    /// `scripts/make_icon.sh` so the Dock icon comes from the same code as the app.
    public var exportIconPath: String?

    public init(arguments: [String]) {
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            switch argument {
            case "--settings", "-s":
                openSettings = true
            case "--diagnostics":
                runDiagnostics = true
            case "--tab":
                if index + 1 < arguments.count, let tab = SettingsTab(argument: arguments[index + 1]) {
                    initialTab = tab
                    index += 1
                }
            case "--profile":
                if index + 1 < arguments.count, let seconds = Double(arguments[index + 1]) {
                    profileSeconds = seconds
                    index += 1
                }
            case "--profile-label":
                if index + 1 < arguments.count {
                    profileLabel = arguments[index + 1]
                    index += 1
                }
            case "--profile-close-settings":
                profileCloseSettings = true
            case "--export-icon":
                if index + 1 < arguments.count {
                    exportIconPath = arguments[index + 1]
                    index += 1
                }
            case "--render":
                if index + 1 < arguments.count {
                    renderDirectory = arguments[index + 1]
                    openSettings = true
                    index += 1
                }
            default:
                if argument.hasPrefix("--tab="), let tab = SettingsTab(argument: String(argument.dropFirst("--tab=".count))) {
                    initialTab = tab
                } else if argument.hasPrefix("--render=") {
                    renderDirectory = String(argument.dropFirst("--render=".count))
                    openSettings = true
                } else if argument.hasPrefix("--profile=") {
                    profileSeconds = Double(String(argument.dropFirst("--profile=".count)))
                } else if argument.hasPrefix("--export-icon=") {
                    exportIconPath = String(argument.dropFirst("--export-icon=".count))
                }
            }
            index += 1
        }
    }
}

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    private(set) var store: ClockStore!
    private(set) var panelController: ClockPanelController!
    private var settingsControllerStorage: SettingsWindowController?
    /// The settings window is built on first use, so a clock-only launch does not pay
    /// for the settings view hierarchy, its preview ticker or extra memory.
    public var settingsController: SettingsWindowController? { settingsControllerStorage }
    private(set) var launchOptions = LaunchOptions(arguments: [])
    private var persistSettingsWindowFrame = true

    private var launchAtLoginStorage: LaunchAtLoginManager?
    /// Created on first use so a clock-only launch does not touch ServiceManagement.
    var launchAtLogin: LaunchAtLoginManager {
        if let launchAtLoginStorage { return launchAtLoginStorage }
        let manager = LaunchAtLoginManager()
        launchAtLoginStorage = manager
        return manager
    }
    private var statusItem: NSStatusItem?
    private var activityToken: NSObjectProtocol?
    private var diagnosticsDefaults: UserDefaults?
    private var cancellables = Set<AnyCancellable>()

    public override init() {
        super.init()
    }

    // MARK: - Lifecycle

    public func applicationWillFinishLaunching(_ notification: Notification) {
        // Menu-bar-only utility: no Dock icon, no app switcher entry.
        NSApp.setActivationPolicy(.accessory)
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        let options = LaunchOptions(arguments: CommandLine.arguments)
        launchOptions = options

        if let iconPath = options.exportIconPath {
            let written = BrandIconRenderer.writePNG(to: iconPath)
            print(written ? "Wrote \(iconPath)" : "FAILED to write \(iconPath)")
            exit(written ? 0 : 1)
        }

        // Earlier builds shipped a SwiftUI `Settings` scene whose blank system window
        // macOS kept restoring on relaunch. Drop its stale saved frame for good.
        UserDefaults.standard.removeObject(forKey: "NSWindow Frame com_apple_SwiftUI_Settings_window")

        let defaults: UserDefaults
        let usesIsolatedDefaults = options.runDiagnostics || options.renderDirectory != nil || options.profileSeconds != nil
        if usesIsolatedDefaults {
            let suiteName = "com.lumaclock.diagnostics"
            let suite = UserDefaults(suiteName: suiteName) ?? .standard
            suite.removePersistentDomain(forName: suiteName)
            defaults = suite
            diagnosticsDefaults = suite
        } else {
            defaults = .standard
        }

        store = ClockStore(defaults: defaults)
        panelController = ClockPanelController(store: store, defaults: defaults)
        panelController.menuBuilder = { [weak self] in self?.makeQuickMenu() ?? NSMenu() }
        panelController.show()

        persistSettingsWindowFrame = !usesIsolatedDefaults
        setupStatusItem()

        let initialLanguage = store.preferences.language
        applyLanguage(initialLanguage)

        store.$preferences
            .map(\.language)
            .removeDuplicates()
            .sink { [weak self] language in
                DispatchQueue.main.async {
                    self?.applyLanguage(language)
                }
            }
            .store(in: &cancellables)

        // Prevent App Nap from throttling the one-second ticker while the clock is visible.
        activityToken = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep],
            reason: "Keep the floating clock ticking on time"
        )

        if options.openSettings {
            showSettings(tab: options.initialTab)
        }

        if let directory = options.renderDirectory {
            Diagnostics.renderSettingsSnapshots(to: directory, delegate: self)
        } else if options.runDiagnostics {
            Diagnostics.run(delegate: self)
        } else if let seconds = options.profileSeconds {
            let label = options.profileLabel ?? (options.openSettings ? "settings-open" : "clock-only")
            PerformanceProbe.run(seconds: seconds, label: label, afterWarmup: options.profileCloseSettings ? { [weak self] in
                self?.settingsController?.window?.close()
            } : nil)
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        if let activityToken {
            ProcessInfo.processInfo.endActivity(activityToken)
        }
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    /// Handles deep links such as `lumaclock://settings` and `lumaclock://preset/neon`.
    public func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme?.lowercased() == "lumaclock" {
            switch url.host?.lowercased() {
            case "settings":
                showSettings()
            case "preset":
                if let id = url.pathComponents.dropFirst().first, let preset = ClockPreset.preset(id: id) {
                    store.apply(preset)
                }
            case "reset-position":
                panelController?.resetPosition()
            default:
                break
            }
        }
    }

    // MARK: - Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = StatusItemIcon.make()
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = L10n(store.preferences.language).statusItemTooltip
        }
        statusItem = item
    }

    /// Exposed so diagnostics can verify the menu bar glyph without reaching into AppKit.
    var statusItemImage: NSImage? { statusItem?.button?.image }

    /// Re-applies every string owned by AppKit (menus, tooltips, window title) after the
    /// interface language changes. SwiftUI surfaces update themselves from the store.
    private func applyLanguage(_ language: AppLanguage) {
        let l10n = L10n(language)
        statusItem?.button?.toolTip = l10n.statusItemTooltip
        settingsControllerStorage?.updateWindowTitle(l10n.settingsWindowTitle)
        setupMainMenu(l10n: l10n)
    }

    // MARK: - Settings window

    @discardableResult
    public func ensureSettingsController() -> SettingsWindowController {
        if let settingsControllerStorage { return settingsControllerStorage }
        let controller = SettingsWindowController(
            store: store,
            launchAtLogin: launchAtLogin,
            panelController: panelController,
            initialTab: launchOptions.initialTab,
            persistWindowFrame: persistSettingsWindowFrame,
            onMovePosition: { [weak self] anchor in self?.panelController.move(to: anchor) },
            onQuit: { NSApp.terminate(nil) }
        )
        controller.onWindowClose = { [weak self] in
            self?.settingsControllerStorage = nil
            self?.launchAtLoginStorage = nil
            MemoryTrim.releaseCaches()
        }
        settingsControllerStorage = controller
        return controller
    }

    @discardableResult
    public func showSettings(tab: SettingsTab? = nil) -> SettingsWindowController {
        let controller = ensureSettingsController()
        controller.show(tab: tab)
        return controller
    }

    @objc private func statusItemClicked(_ sender: Any?) {
        let event = NSApp.currentEvent
        let secondary = event?.type == .rightMouseUp || (event?.modifierFlags.contains(.control) ?? false)
        if secondary, let button = statusItem?.button {
            let menu = makeQuickMenu()
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 5), in: button)
        } else {
            openSettings(sender)
        }
    }

    // MARK: - Menus

    private func makeMenuItem(
        _ title: String,
        action: Selector,
        key: String = "",
        modifiers: NSEvent.ModifierFlags = []
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.keyEquivalentModifierMask = modifiers
        return item
    }

    func makeQuickMenu() -> NSMenu {
        let l10n = L10n(store.preferences.language)
        let menu = NSMenu()
        menu.autoenablesItems = false

        menu.addItem(makeMenuItem(l10n.menuOpenSettings, action: #selector(openSettings(_:)), key: ",", modifiers: [.command]))
        menu.addItem(.separator())

        let presetsItem = NSMenuItem(title: l10n.menuAppearancePresets, action: nil, keyEquivalent: "")
        presetsItem.isEnabled = true
        let presetsMenu = NSMenu()
        presetsMenu.autoenablesItems = false
        for preset in ClockPreset.all {
            let item = makeMenuItem(preset.name(l10n), action: #selector(selectPreset(_:)))
            item.representedObject = preset.id
            item.state = store.preferences.presetID == preset.id ? .on : .off
            presetsMenu.addItem(item)
        }
        if !store.preferences.savedStyles.isEmpty {
            presetsMenu.addItem(.separator())
            for style in store.preferences.savedStyles {
                let item = makeMenuItem(style.name, action: #selector(selectSavedStyle(_:)))
                item.representedObject = style.id
                item.state = store.preferences.activeStyleID == style.id ? .on : .off
                presetsMenu.addItem(item)
            }
        }
        presetsItem.submenu = presetsMenu
        menu.addItem(presetsItem)
        menu.addItem(.separator())

        let showSeconds = makeMenuItem(l10n.menuShowSeconds, action: #selector(toggleShowSeconds(_:)))
        showSeconds.state = store.preferences.showSeconds ? .on : .off
        menu.addItem(showSeconds)

        let blinkColon = makeMenuItem(l10n.menuBlinkColon, action: #selector(toggleBlinkColon(_:)))
        blinkColon.state = store.preferences.blinkColon ? .on : .off
        menu.addItem(blinkColon)

        let showDate = makeMenuItem(l10n.menuShowDate, action: #selector(toggleShowDate(_:)))
        showDate.state = store.preferences.showDate ? .on : .off
        menu.addItem(showDate)

        let lock = makeMenuItem(l10n.menuLockPosition, action: #selector(toggleLockPosition(_:)))
        lock.state = store.preferences.lockPosition ? .on : .off
        menu.addItem(lock)

        menu.addItem(.separator())

        let positionItem = NSMenuItem(title: l10n.menuMoveToPosition, action: nil, keyEquivalent: "")
        positionItem.isEnabled = true
        let positionMenu = NSMenu()
        positionMenu.autoenablesItems = false
        for anchor in ClockScreenAnchor.allCases {
            let item = makeMenuItem(l10n.positionName(anchor), action: #selector(moveToPosition(_:)))
            item.representedObject = anchor.rawValue
            item.state = panelController?.currentAnchor == anchor ? .on : .off
            positionMenu.addItem(item)
        }
        positionItem.submenu = positionMenu
        menu.addItem(positionItem)

        menu.addItem(.separator())
        menu.addItem(makeMenuItem(l10n.menuQuit, action: #selector(quitApp(_:)), key: "q", modifiers: [.command]))
        return menu
    }

    private func setupMainMenu(l10n: L10n) {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu(title: AppInfo.displayName)
        appItem.submenu = appMenu
        appMenu.addItem(NSMenuItem(title: l10n.menuAbout, action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""))
        appMenu.addItem(.separator())
        appMenu.addItem(makeMenuItem(l10n.menuSettings, action: #selector(openSettings(_:)), key: ",", modifiers: [.command]))
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: l10n.menuHide, action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        let hideOthers = NSMenuItem(title: l10n.menuHideOthers, action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthers)
        appMenu.addItem(NSMenuItem(title: l10n.menuShowAll, action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: ""))
        appMenu.addItem(.separator())
        appMenu.addItem(makeMenuItem(l10n.menuQuit, action: #selector(quitApp(_:)), key: "q", modifiers: [.command]))

        let windowItem = NSMenuItem()
        mainMenu.addItem(windowItem)
        let windowMenu = NSMenu(title: l10n.menuWindow)
        windowItem.submenu = windowMenu
        windowMenu.addItem(NSMenuItem(title: l10n.menuCloseWindow, action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        windowMenu.addItem(NSMenuItem(title: l10n.menuMinimize, action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))

        NSApp.mainMenu = mainMenu
        NSApp.windowsMenu = windowMenu
    }

    // MARK: - Actions

    @objc func openSettings(_ sender: Any?) {
        showSettings()
    }

    @objc private func selectPreset(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, let preset = ClockPreset.preset(id: id) else { return }
        store.apply(preset)
    }

    @objc private func selectSavedStyle(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String,
              let style = store.preferences.savedStyles.first(where: { $0.id == id }) else { return }
        store.apply(style)
        if let position = style.position {
            panelController?.restorePosition(position)
        }
    }

    @objc private func toggleShowSeconds(_ sender: Any?) {
        store.updateTiming { $0.showSeconds.toggle() }
    }

    @objc private func toggleBlinkColon(_ sender: Any?) {
        store.updateTiming { $0.blinkColon.toggle() }
    }

    @objc private func toggleShowDate(_ sender: Any?) {
        store.updateTiming { $0.showDate.toggle() }
    }

    @objc private func toggleLockPosition(_ sender: Any?) {
        store.updateBehavior { $0.lockPosition.toggle() }
    }

    @objc private func moveToPosition(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let anchor = ClockScreenAnchor(rawValue: raw) else { return }
        panelController?.move(to: anchor)
    }

    @objc private func quitApp(_ sender: Any?) {
        NSApp.terminate(nil)
    }
}
