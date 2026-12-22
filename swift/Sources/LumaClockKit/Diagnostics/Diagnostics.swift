import AppKit
import Foundation

/// Headless verification helpers, available through `--diagnostics` and `--render <dir>`.
/// They let the app be checked on machines where screen capture is unavailable.
@MainActor
enum Diagnostics {
    private static var failures: [String] = []
    private static var lines: [String] = []

    private static func check(_ name: String, _ condition: Bool, _ detail: String = "") {
        let mark = condition ? "PASS" : "FAIL"
        let line = "[\(mark)] \(name)\(detail.isEmpty ? "" : " — \(detail)")"
        lines.append(line)
        print(line)
        if !condition { failures.append(name) }
    }

    private static func wait(_ milliseconds: UInt64) async {
        try? await Task.sleep(nanoseconds: milliseconds * 1_000_000)
    }

    static func run(delegate: AppDelegate) {
        Task { @MainActor in
            await runChecks(delegate: delegate)
            print("----")
            if failures.isEmpty {
                print("DIAGNOSTICS PASSED (\(lines.count) checks)")
                exit(0)
            } else {
                print("DIAGNOSTICS FAILED (\(failures.count) of \(lines.count) checks): \(failures.joined(separator: ", "))")
                exit(1)
            }
        }
    }

    private static func runChecks(delegate: AppDelegate) async {
        guard let controller = delegate.panelController, let store = delegate.store else {
            check("app wired", false)
            return
        }
        // Diagnostics inspects the real settings window, so create it on demand just
        // like the status item would.
        _ = delegate.ensureSettingsController()
        await wait(300)

        let panel = controller.clockWindow
        let screens = NSScreen.screens

        // Window personality
        check("style mask is borderless", panel.styleMask.contains(.borderless))
        check("style mask has no title bar / buttons", !panel.styleMask.contains(.titled) && !panel.styleMask.contains(.closable) && !panel.styleMask.contains(.miniaturizable))
        check("style mask is non-activating", panel.styleMask.contains(.nonactivatingPanel))
        check("window level is statusBar", panel.level == .statusBar, "level=\(panel.level.rawValue)")
        check("joins all Spaces", panel.collectionBehavior.contains(.canJoinAllSpaces))
        check("joins all applications (swipe-proof overlay)", panel.collectionBehavior.contains(.canJoinAllApplications))
        check("full-screen auxiliary", panel.collectionBehavior.contains(.fullScreenAuxiliary))
        check("stationary on Space switches", panel.collectionBehavior.contains(.stationary))
        check("ignores window cycling", panel.collectionBehavior.contains(.ignoresCycle))
        check("transparent window background", !panel.isOpaque && panel.backgroundColor == .clear)
        check("no system window shadow", !panel.hasShadow)
        check("cannot become key", !panel.canBecomeKey)
        check("cannot become main", !panel.canBecomeMain)
        check("floating panel", panel.isFloatingPanel)
        check("hidesOnDeactivate is false", !panel.hidesOnDeactivate)
        check("window is visible", panel.isVisible)
        check("no NSButton in panel hierarchy", buttons(in: panel.contentView).isEmpty, "count=\(buttons(in: panel.contentView).count)")

        // Menu bar glyph: the custom template stopwatch replaces the thin SF Symbol.
        let statusImage = delegate.statusItemImage
        check("menu bar icon is the custom template stopwatch", statusImage?.isTemplate == true && statusImage?.size == NSSize(width: 18, height: 18) && statusImage?.accessibilityDescription == AppInfo.displayName, "size=\(statusImage.map { describe($0.size) } ?? "nil")")
        let previewSystemMatch = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
        check("preview backdrop defaults to the current system appearance", PreviewBackdrop(colorScheme: .dark) == .dark && PreviewBackdrop(colorScheme: .light) == .light && PreviewBackdrop.system == (previewSystemMatch == .darkAqua ? .dark : .light), "system=\(PreviewBackdrop.system)")

        // Settings window: the app owns one real 880x688 window. A pure AppKit entry
        // point keeps macOS from restoring a blank SwiftUI Settings scene on relaunch.
        if let settingsWindow = delegate.settingsController?.window {
            check("settings window uses the custom 880x688 frame", abs(settingsWindow.frame.width - 880) < 0.5 && abs(settingsWindow.frame.height - SettingsLayout.windowHeight) < 0.5, "frame=\(describe(settingsWindow.frame))")
            check("settings window hosts the SwiftUI content view", settingsWindow.contentView?.subviews.isEmpty == false)
        } else {
            check("settings window exists", false)
        }
        let legacyBlankWindows = NSApp.windows.filter { window in
            window !== panel && abs(window.frame.width - 900) < 0.5 && abs(window.frame.height - 450) < 0.5
        }
        check("no legacy SwiftUI Settings window exists", legacyBlankWindows.isEmpty, "count=\(legacyBlankWindows.count)")

        // The settings preview ticker must be idle while the window is closed and run
        // only while the window is actually visible.
        if let settingsController = delegate.settingsController, let settingsWindow = settingsController.window {
            let previewTicker = settingsController.navigation.previewTicker
            check("preview ticker is idle while settings are closed", !previewTicker.isRunning)
            settingsController.show()
            await wait(260)
            check("preview ticker runs while settings are visible", previewTicker.isRunning)
            settingsWindow.close()
            await wait(300)
            check("preview ticker stops when settings close", !previewTicker.isRunning)
            check("closing settings releases its controller", delegate.settingsController == nil)
            // Closing releases the controller, so later checks create it again on demand.
            _ = delegate.ensureSettingsController()
        } else {
            check("preview ticker lifecycle", false)
        }

        // Initial geometry
        let initialFrame = panel.frame
        let onScreen = screens.contains { $0.visibleFrame.contains(initialFrame) || $0.visibleFrame.intersection(initialFrame).width >= initialFrame.width - 1 }
        check("initial frame sits inside a visible screen frame", onScreen, "frame=\(describe(initialFrame))")
        check("default clock is compact", initialFrame.width > 120 && initialFrame.width < 280 && initialFrame.height > 45 && initialFrame.height < 110, "size=\(describe(initialFrame.size))")
        check("default prefs are 32pt Mist", store.preferences.fontSize == 32 && store.preferences.presetID == "mist")

        // Font size change: layout reacts and keeps top-left anchored.
        store.updateAppearance { $0.fontSize = 64 }
        await wait(280)
        let doubled = panel.frame
        let widthRatio = doubled.width / initialFrame.width
        check("64pt layout roughly doubles width", abs(widthRatio - 2.0) < 0.12, String(format: "ratio=%.3f", widthRatio))
        check("font size edit clears preset", store.preferences.presetID == nil)
        check("font size change keeps top edge anchored", abs(doubled.maxY - initialFrame.maxY) < 2.0, "beforeTop=\(initialFrame.maxY) afterTop=\(doubled.maxY)")
        check("enlarged clock stays on screen", screens.contains { $0.visibleFrame.intersection(doubled).width >= doubled.width - 1 })

        store.resetToDefaults()
        await wait(280)
        let restored = panel.frame
        check("reset restores default size", abs(restored.width - initialFrame.width) < 2 && abs(restored.height - initialFrame.height) < 2, "size=\(describe(restored.size))")
        check("clock face is drawn by AppKit layers", controller.debugFaceView.layer?.sublayers?.isEmpty == false && controller.debugFaceView.intrinsicContentSize.width > 0, "size=\(describe(controller.debugFaceView.intrinsicContentSize))")
        check("default ticker cadence is one second", controller.debugTickerInterval == 1, "interval=\(controller.debugTickerInterval)")

        // A clock that only changes once a minute must not wake up every second.
        store.updateTiming { $0.showSeconds = false; $0.blinkColon = false }
        await wait(240)
        check("minute-only clock sleeps between minute boundaries", controller.debugTickerInterval == 60, "interval=\(controller.debugTickerInterval)")
        store.updateTiming { $0.showSeconds = true; $0.blinkColon = true }
        await wait(240)
        check("showing seconds restores one-second cadence", controller.debugTickerInterval == 1, "interval=\(controller.debugTickerInterval)")
        store.resetToDefaults()
        await wait(240)

        // The resize grab band must overlap the *visible* pill border, not only the
        // transparent shadow margin around it — otherwise grabbing the edge you can see
        // moves the window instead of resizing it.
        if let canvas = controller.debugCanvas as? ClockCanvasView {
            let inset = ClockMetrics(preferences: store.preferences).margin
            let width = canvas.bounds.width
            let height = canvas.bounds.height
            let borderProbes: [(String, CGPoint)] = [
                ("right", CGPoint(x: width - inset, y: height / 2)),
                ("left", CGPoint(x: inset, y: height / 2)),
                ("top", CGPoint(x: width / 2, y: height - inset)),
                ("bottom", CGPoint(x: width / 2, y: inset)),
                ("bottomRight", CGPoint(x: width - inset, y: inset))
            ]
            let missed = borderProbes.filter { !(canvas.hitTest($0.1) is ClockResizeHandleView) }.map(\.0)
            check("visible border points hit resize handles", missed.isEmpty, "missed=\(missed)")
            check("clock interior still moves the window", canvas.hitTest(CGPoint(x: width / 2, y: height / 2)) is ClockCanvasView)

            // Hover cursors must update without a click: the panel can never become key,
            // so an always-active tracking area resolves the hovered region itself.
            let hasHoverTracking = canvas.trackingAreas.contains {
                $0.options.contains(.cursorUpdate) && $0.options.contains(.activeAlways)
            }
            check("hover tracking area drives cursors without a click", hasHoverTracking && panel.acceptsMouseMovedEvents, "tracking=\(hasHoverTracking) areas=\(canvas.trackingAreas.count) moved=\(panel.acceptsMouseMovedEvents)")
            let hoverProbes: [(String, CGPoint, ClockResizeEdge)] = [
                ("right", CGPoint(x: width - inset, y: height / 2), .right),
                ("left", CGPoint(x: inset, y: height / 2), .left),
                ("top", CGPoint(x: width / 2, y: height - inset), .top),
                ("bottom", CGPoint(x: width / 2, y: inset), .bottom),
                ("bottomRight", CGPoint(x: width - inset, y: inset), .bottomRight)
            ]
            let hoverMisses = hoverProbes.filter { canvas.hoverTarget(at: $0.1) != .resize($0.2) }.map(\.0)
            check("hovering the border selects the matching resize cursor", hoverMisses.isEmpty, "missed=\(hoverMisses)")
            check("hovering the clock face selects the move cursor", canvas.hoverTarget(at: CGPoint(x: width / 2, y: height / 2)) == .move)
        }

        // Real event dispatch through the window: press, drag and release on the right
        // border handle must scale the panel around its pinned left edge.
        if let canvas = controller.debugCanvas as? ClockCanvasView {
            let inset = ClockMetrics(preferences: store.preferences).margin
            let start = CGPoint(x: canvas.bounds.maxX - inset, y: canvas.bounds.midY)
            let before = panel.frame
            let beforeFont = store.preferences.fontSize
            func mouseEvent(_ type: NSEvent.EventType, at point: CGPoint) -> NSEvent? {
                NSEvent.mouseEvent(
                    with: type,
                    location: point,
                    modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: panel.windowNumber,
                    context: nil,
                    eventNumber: 0,
                    clickCount: 1,
                    pressure: 1
                )
            }
            if let down = mouseEvent(.leftMouseDown, at: start),
               let drag = mouseEvent(.leftMouseDragged, at: CGPoint(x: start.x + 32, y: start.y)),
               let up = mouseEvent(.leftMouseUp, at: CGPoint(x: start.x + 32, y: start.y)) {
                panel.sendEvent(down)
                panel.sendEvent(drag)
                panel.sendEvent(up)
                await wait(180)
                let after = panel.frame
                check("dragging the visible right border resizes the clock", after.width > before.width + 15, "before=\(describe(before.size)) after=\(describe(after.size))")
                check("border drag keeps left edge pinned", abs(after.minX - before.minX) < 1.5, "dx=\(after.minX - before.minX)")
                check("border drag grows font size", store.preferences.fontSize > beforeFont, "font=\(store.preferences.fontSize)")
            } else {
                check("border drag events constructed", false)
            }
            store.resetToDefaults()
            await wait(240)
            controller.resetPosition()
            await wait(140)
            // Leave headroom on the right so the next right-edge drag is not clamped.
            var shifted = panel.frame
            shifted.origin.x -= 120
            panel.setFrame(shifted, display: false)
            await wait(100)
        }

        // Interactive edge resizing through the real controller code path.
        let beforeRight = panel.frame
        let beforeRightFont = store.preferences.fontSize

        controller.debugSimulateResize(edge: .right, delta: CGSize(width: 40, height: 0))
        await wait(180)
        let afterRight = panel.frame
        check("drag right edge grows width", afterRight.width > beforeRight.width + 15, "before=\(describe(beforeRight.size)) after=\(describe(afterRight.size))")
        check("drag right edge keeps left edge pinned", abs(afterRight.minX - beforeRight.minX) < 1.5, "dx=\(afterRight.minX - beforeRight.minX)")
        check("drag right edge grows font size", store.preferences.fontSize > beforeRightFont, "font=\(store.preferences.fontSize)")

        let beforeLeft = panel.frame
        controller.debugSimulateResize(edge: .left, delta: CGSize(width: -30, height: 0))
        await wait(180)
        let afterLeft = panel.frame
        check("drag left edge grows width", afterLeft.width > beforeLeft.width + 10)
        check("drag left edge keeps right edge pinned", abs(afterLeft.maxX - beforeLeft.maxX) < 1.5, "dx=\(afterLeft.maxX - beforeLeft.maxX)")

        // Start from the default top-right spot so the upward drag has headroom on screen.
        controller.resetPosition()
        await wait(140)
        let beforeTop = panel.frame
        controller.debugSimulateResize(edge: .top, delta: CGSize(width: 0, height: 20))
        await wait(180)
        let afterTop = panel.frame
        check("drag top edge grows height", afterTop.height > beforeTop.height + 5, "before=\(describe(beforeTop.size)) after=\(describe(afterTop.size))")
        check("drag top edge keeps bottom edge pinned", abs(afterTop.minY - beforeTop.minY) < 1.5, "before=\(describe(beforeTop)) after=\(describe(afterTop))")

        // Minimum clamp
        controller.debugSimulateResize(edge: .bottomRight, delta: CGSize(width: -2000, height: 2000))
        await wait(180)
        check("font size clamps at minimum", abs(store.preferences.fontSize - ClockLimits.fontSize.lowerBound) < 0.01, "font=\(store.preferences.fontSize)")
        check("minimum-size clock stays on screen", screens.contains { $0.visibleFrame.intersection(panel.frame).width >= panel.frame.width - 1 })

        // Lock disables drag + resize handles.
        store.updateBehavior { $0.lockPosition = true }
        await wait(120)
        let handleCount = resizeHandleCount(in: controller.debugCanvas)
        let visibleHandles = visibleResizeHandles(in: controller.debugCanvas)
        check("lock hides all resize handles", handleCount == 8 && visibleHandles == 0, "handles=\(handleCount) visible=\(visibleHandles)")
        if let canvas = controller.debugCanvas as? ClockCanvasView {
            check(
                "locked clock shows the arrow cursor on hover",
                canvas.hoverTarget(at: CGPoint(x: canvas.bounds.maxX - 6, y: canvas.bounds.midY)) == .none
            )
        }
        let lockedFrame = panel.frame
        controller.debugSimulateResize(edge: .right, delta: CGSize(width: 80, height: 0))
        await wait(120)
        check("locked clock ignores resize attempts", abs(panel.frame.width - lockedFrame.width) < 0.5)
        store.updateBehavior { $0.lockPosition = false }
        await wait(120)
        check("unlock restores resize handles", visibleResizeHandles(in: controller.debugCanvas) == 8)

        // Reset position lands top-right on the display the clock currently occupies.
        store.resetToDefaults()
        await wait(220)
        controller.resetPosition()
        await wait(120)
        let resetScreen = screens.first { $0.visibleFrame.intersects(panel.frame) } ?? screens[0]
        do {
            let visible = resetScreen.visibleFrame
            let frame = panel.frame
            let rightGap = visible.maxX - frame.maxX
            let topGap = visible.maxY - frame.maxY
            check("reset position returns to top-right", abs(rightGap - 26) < 2 && abs(topGap - 26) < 2, "rightGap=\(rightGap) topGap=\(topGap)")
            check("reset position selects the top-right preset", controller.currentAnchor == .topRight, "anchor=\(controller.currentAnchor?.rawValue ?? "nil")")
        }

        // Preset positions: every one of the nine anchors lands where the geometry
        // says on the clock's own display, and the published anchor follows along.
        do {
            let homeScreen = resetScreen
            var mismatches: [String] = []
            for anchor in ClockScreenAnchor.allCases {
                controller.move(to: anchor)
                await wait(90)
                let expected = ClockPositionGeometry.frame(for: anchor, size: panel.frame.size, in: homeScreen.visibleFrame, margin: 26)
                if abs(panel.frame.minX - expected.minX) > 1.5 || abs(panel.frame.minY - expected.minY) > 1.5 {
                    mismatches.append("\(anchor.rawValue) at \(describe(panel.frame)) expected \(describe(expected))")
                }
                if controller.currentAnchor != anchor {
                    mismatches.append("\(anchor.rawValue) not tracked (current=\(controller.currentAnchor?.rawValue ?? "nil"))")
                }
            }
            check("all nine preset positions land on target and are tracked", mismatches.isEmpty, mismatches.joined(separator: "; "))

            controller.move(to: .bottomLeft)
            await wait(110)
            let suite = UserDefaults(suiteName: "com.lumaclock.diagnostics")
            let savedX = suite?.object(forKey: "LumaClock.clockOriginX.v1") as? Double
            let savedY = suite?.object(forKey: "LumaClock.clockOriginY.v1") as? Double
            check("preset position is persisted", savedX != nil && savedY != nil && abs((savedX ?? 0) - panel.frame.minX) < 1 && abs((savedY ?? 0) - panel.frame.minY) < 1, "saved=(\(savedX ?? .nan),\(savedY ?? .nan))")
            check("current display name follows the clock", controller.currentDisplayName == homeScreen.localizedName, "name=\(controller.currentDisplayName ?? "nil") expected=\(homeScreen.localizedName)")
        }

        // Preset moves target the display the clock occupies. On a multi-display Mac
        // this parks the clock on the last display; on a single-display Mac it checks
        // the clock stays on its only screen instead of drifting to another one.
        do {
            let targetScreen = screens.last ?? resetScreen
            var parked = panel.frame
            parked.origin = CGPoint(
                x: targetScreen.visibleFrame.midX - parked.width / 2,
                y: targetScreen.visibleFrame.midY - parked.height / 2
            )
            panel.setFrame(parked, display: false)
            await wait(120)
            controller.move(to: .middleRight)
            await wait(120)
            let visible = targetScreen.visibleFrame
            let rightGap = visible.maxX - panel.frame.maxX
            let centerDelta = abs(panel.frame.midY - visible.midY)
            check("preset moves target the clock's current display", abs(rightGap - 26) < 2 && centerDelta < 2 && visible.intersection(panel.frame).width >= panel.frame.width - 1, "screens=\(screens.count) rightGap=\(rightGap) centerDelta=\(centerDelta)")
            controller.resetPosition()
            await wait(100)
        }

        // Quick menu mirrors the nine preset spots and ticks the active one.
        do {
            let l10n = L10n(store.preferences.language)
            let positionMenu = delegate.makeQuickMenu().items.first { $0.title == l10n.menuMoveToPosition }?.submenu
            let expectedTitles = ClockScreenAnchor.allCases.map { l10n.positionName($0) }
            let actualTitles = positionMenu?.items.map(\.title) ?? []
            let checked = positionMenu?.items.filter { $0.state == .on }.map(\.title) ?? []
            check("quick menu lists the nine preset positions with the active one checked", actualTitles == expectedTitles && checked == [l10n.positionName(.topRight)], "titles=\(actualTitles.count) checked=\(checked)")
        }

        // Localization: English is the default, Chinese switches live everywhere.
        check("default language is English", store.preferences.language == .english && L10n(.english).tabAppearance == "Appearance" && L10n(.english).presetName("mist") == "Mist")

        store.updateTiming { $0.showDate = true; $0.showWeekday = true }
        await wait(180)
        var sampleDisplay = ClockFormatter.display(for: ClockFormatter.sampleDate(), preferences: store.preferences)
        check("English date format", sampleDisplay.dateText == "Dec 21 · Mon", "date=\(sampleDisplay.dateText ?? "nil")")

        store.updateBehavior { $0.language = .simplifiedChinese }
        await wait(280)
        sampleDisplay = ClockFormatter.display(for: ClockFormatter.sampleDate(), preferences: store.preferences)
        check("Chinese date format", sampleDisplay.dateText == "12月21日 · 周一", "date=\(sampleDisplay.dateText ?? "nil")")
        check("Chinese preset copy", L10n(.simplifiedChinese).presetName("mist") == "晨雾")
        check("window title follows Chinese", delegate.settingsController?.window?.title == "LumaClock 设置", "title=\(delegate.settingsController?.window?.title ?? "nil")")

        store.resetToDefaults()
        await wait(180)
        check("reset to defaults keeps chosen language", store.preferences.language == .simplifiedChinese && store.preferences.fontSize == 32)

        store.updateBehavior { $0.language = .english }
        await wait(280)
        check("window title returns to English", delegate.settingsController?.window?.title == "LumaClock Settings", "title=\(delegate.settingsController?.window?.title ?? "nil")")

        // Custom color history: custom picks append to the swatch row, built-ins are
        // skipped, rows are independent, only the latest 20 are kept, and resetting
        // preferences does not wipe the saved swatches.
        store.resetToDefaults()
        await wait(120)
        let customText = RGBAColor(hex: 0x12AB34)
        store.updateAppearance { $0.textColor = customText }
        store.rememberRecentColor(customText, for: .text)
        check("custom text color appended to recents", store.preferences.recentTextColors == [customText], "recents=\(store.preferences.recentTextColors.map(\.hexString))")
        store.rememberRecentColor(RGBAColor(hex: 0xFFFFFF), for: .text)
        check("built-in swatch is not duplicated in recents", store.preferences.recentTextColors == [customText])
        let customBackground = RGBAColor(hex: 0x203040)
        store.rememberRecentColor(customBackground, for: .background)
        check("text and background histories stay separate", store.preferences.recentTextColors == [customText] && store.preferences.recentBackgroundColors == [customBackground])

        var generated: [RGBAColor] = []
        for index in 0..<25 {
            let color = RGBAColor(hex: UInt32(0x100000 + index * 0x010101))
            generated.append(color)
            store.rememberRecentColor(color, for: .text)
        }
        let expectedWindow = Array(generated.suffix(20))
        check("recents keep only the latest 20", store.preferences.recentTextColors.count == 20 && store.preferences.recentTextColors == expectedWindow, "count=\(store.preferences.recentTextColors.count) first=\(store.preferences.recentTextColors.first?.hexString ?? "nil") last=\(store.preferences.recentTextColors.last?.hexString ?? "nil")")
        let revived = generated[8]
        store.rememberRecentColor(revived, for: .text)
        check("re-picking a saved color moves it to the end", store.preferences.recentTextColors.count == 20 && store.preferences.recentTextColors.last == revived && !store.preferences.recentTextColors.dropLast().contains(revived))
        let recentsBeforeReset = store.preferences.recentTextColors
        store.resetToDefaults()
        await wait(120)
        check("reset keeps custom color history", store.preferences.recentTextColors == recentsBeforeReset && recentsBeforeReset.count == 20 && store.preferences.recentBackgroundColors == [customBackground] && store.preferences.presetID == "mist")

        // The color currently in use stays pinned in its row and cannot be removed.
        let activeRecent = store.preferences.recentTextColors[0]
        store.updateAppearance { $0.textColor = activeRecent }
        store.removeRecentColor(activeRecent, for: .text)
        check("the active color cannot be removed from recents", store.preferences.recentTextColors == recentsBeforeReset && store.preferences.textColor == activeRecent)
        store.resetToDefaults()
        await wait(120)

        // Right-click deletion removes only the chosen saved swatch; built-ins stay.
        let removalTarget = store.preferences.recentTextColors[3]
        let currentTextColor = store.preferences.textColor
        store.removeRecentColor(removalTarget, for: .text)
        check("removing a saved color drops only that swatch", store.preferences.recentTextColors.count == 19 && !store.preferences.recentTextColors.contains(removalTarget) && store.preferences.textColor == currentTextColor)
        store.removeRecentColor(ColorPalette.textColors[0], for: .text)
        check("built-in palette is complete and cannot be removed", store.preferences.recentTextColors.count == 19 && ColorPalette.textColors.count == 22 && ColorPalette.backgroundColors.count == 18)
        store.updateBehavior { $0.language = .english }

        // System fonts: any installed family can replace the curated typeface.
        let installedFamilies = SystemFontCatalog.families
        check("system font catalog lists installed families", installedFamilies.count > 20, "count=\(installedFamilies.count)")
        let systemPick = SystemFontCatalog.isAvailable("Menlo") ? "Menlo" : (installedFamilies.first ?? "Helvetica")
        store.resetToDefaults()
        await wait(120)
        store.selectSystemFont(systemPick)
        await wait(260)
        check("selecting a system font overrides the preset family", store.preferences.customFontFamily == systemPick && store.preferences.usesSystemFont && store.preferences.presetID == nil)
        check("chosen system font is remembered for quick switching", store.recentSystemFonts.contains(systemPick) && store.preferences.recentSystemFonts.last == systemPick, "recents=\(store.preferences.recentSystemFonts)")
        store.removeRecentFont(systemPick)
        check("removing a recent font keeps the active font", !store.preferences.recentSystemFonts.contains(systemPick) && store.preferences.customFontFamily == systemPick)
        let systemMetrics = ClockMetrics(preferences: store.preferences)
        check("clock renders with the chosen system font", systemMetrics.baseFont.familyName == systemPick, "family=\(systemMetrics.baseFont.familyName ?? "nil")")
        check("weight is one the system font ships with", store.preferences.availableFontWeights.contains(store.preferences.fontWeight), "weight=\(store.preferences.fontWeight.rawValue) available=\(store.preferences.availableFontWeights.map(\.rawValue))")
        store.updateAppearance { $0.fontWeight = .light }
        await wait(180)
        check("weight edits stay inside the system font's faces", store.preferences.availableFontWeights.contains(store.preferences.fontWeight))
        store.apply(ClockPreset.preset(id: "neon")!)
        await wait(220)
        check("applying a preset returns to its curated font", store.preferences.customFontFamily == nil && !store.preferences.usesSystemFont && store.preferences.fontFamily == .rounded)
        store.resetToDefaults()
        await wait(200)
        controller.resetPosition()
        await wait(120)

        // Saved styles: capture a custom look (color, font, size and position), switch
        // to a curated preset, then switch back to the saved style in one step.
        store.resetToDefaults()
        await wait(160)
        controller.resetPosition()
        await wait(120)
        let styleTextColor = RGBAColor(hex: 0xFF8A3D)
        store.updateAppearance {
            $0.textColor = styleTextColor
            $0.fontFamily = .georgia
            $0.fontWeight = .bold
            $0.fontSize = 40
            $0.letterSpacing = 1.4
            $0.backgroundStyle = .solid
            $0.backgroundColor = RGBAColor(hex: 0x1F2A36)
            $0.backgroundOpacity = 0.9
            $0.cornerRadius = 12
            $0.glow = 0.35
        }
        store.selectSystemFont(systemPick)
        await wait(260)
        if let currentScreen = screens.first(where: { $0.visibleFrame.intersects(panel.frame) }) ?? screens.first {
            var shiftedFrame = panel.frame
            shiftedFrame.origin.x = max(currentScreen.visibleFrame.minX + 20, shiftedFrame.origin.x - 80)
            shiftedFrame.origin.y = max(currentScreen.visibleFrame.minY + 20, shiftedFrame.origin.y - 30)
            panel.setFrame(shiftedFrame, display: false)
            await wait(80)
        }
        let savedOrigin = controller.currentClockOrigin
        let savedStyle = store.saveCurrentAsStyle(name: "  Sunset  ", position: savedOrigin)
        await wait(140)
        check("saving the current look creates a selected style", savedStyle?.name == "Sunset" && store.preferences.savedStyles.count == 1 && store.preferences.activeStyleID == savedStyle?.id && store.preferences.presetID == nil, "styles=\(store.preferences.savedStyles.count)")
        check("saved style captures colors, font, size and position", savedStyle?.textColor == styleTextColor && savedStyle?.fontFamily == .georgia && savedStyle?.customFontFamily == systemPick && abs((savedStyle?.fontSize ?? 0) - 40) < 0.01 && savedStyle?.position == savedOrigin, "font=\(savedStyle?.fontFamily.rawValue ?? "nil")")

        store.apply(ClockPreset.preset(id: "neon")!)
        await wait(220)
        check("choosing a curated preset deselects the saved style", store.preferences.activeStyleID == nil && store.preferences.presetID == "neon")
        controller.move(to: .bottomLeft)
        await wait(120)
        let styleToApply = store.preferences.savedStyles[0]
        store.apply(styleToApply)
        if let position = styleToApply.position { controller.restorePosition(position) }
        await wait(220)
        check("applying the saved style restores the whole look", store.preferences.textColor == styleTextColor && store.preferences.fontFamily == .georgia && store.preferences.customFontFamily == systemPick && store.preferences.backgroundStyle == .solid && abs(store.preferences.fontSize - 40) < 0.01 && abs(store.preferences.glow - 0.35) < 0.001 && store.preferences.activeStyleID == styleToApply.id && store.preferences.presetID == nil)
        check("applying the saved style restores its position", abs(panel.frame.minX - CGFloat(savedOrigin.x)) < 2 && abs(panel.frame.minY - CGFloat(savedOrigin.y)) < 2, "frame=\(describe(panel.frame)) saved=(\(savedOrigin.x),\(savedOrigin.y))")

        let styleMenu = delegate.makeQuickMenu()
        if let presetsMenu = styleMenu.items.first(where: { $0.title == L10n(store.preferences.language).menuAppearancePresets })?.submenu {
            let styleItem = presetsMenu.items.first { $0.title == "Sunset" }
            check("quick menu lists saved styles with the active one checked", styleItem?.state == .on && styleItem?.action != nil)
        } else {
            check("quick menu lists saved styles with the active one checked", false)
        }

        store.renameStyle(id: styleToApply.id, to: "  Dusk  ")
        check("saved style can be renamed", store.preferences.savedStyles.first?.name == "Dusk" && store.activeSavedStyle?.name == "Dusk")
        store.updateAppearance {
            $0.glow = 0.6
            $0.textColor = RGBAColor(hex: 0x33D1FF)
        }
        let updatedInPlace = store.updateStyle(id: styleToApply.id, position: savedOrigin)
        let refreshed = store.preferences.savedStyles.first
        check("saved style can be updated in place with the current look", updatedInPlace && store.preferences.savedStyles.count == 1 && refreshed?.name == "Dusk" && refreshed?.id == styleToApply.id && abs((refreshed?.glow ?? 0) - 0.6) < 0.001 && refreshed?.textColor == RGBAColor(hex: 0x33D1FF) && store.preferences.activeStyleID == styleToApply.id && store.preferences.presetID == nil, "glow=\(refreshed?.glow ?? -1)")
        store.updateAppearance { $0.glow = 0.1 }
        check("editing after applying a saved style marks the look custom", store.preferences.activeStyleID == nil && store.preferences.presetID == nil)
        store.deleteStyle(id: styleToApply.id)
        check("deleting the active saved style keeps the current look", store.preferences.savedStyles.isEmpty && store.preferences.activeStyleID == nil && abs(store.preferences.glow - 0.1) < 0.001)
        store.saveCurrentAsStyle(name: "Keep Me", position: nil)
        store.resetToDefaults()
        await wait(120)
        check("reset to defaults keeps saved styles", store.preferences.savedStyles.map(\.name) == ["Keep Me"] && store.preferences.presetID == "mist")
        store.deleteStyle(id: store.preferences.savedStyles[0].id)
        store.resetToDefaults()
        await wait(160)
        controller.resetPosition()
        await wait(120)

        // Time formatting sanity.
        let formatter = ClockFormatter.display(for: ClockFormatter.sampleDate(), preferences: store.preferences)
        check("sample formats as 19:22:27", formatter.hour == "19" && formatter.minute == "22" && formatter.second == "27")
    }

    // MARK: - View hierarchy helpers

    private static func buttons(in view: NSView?) -> [NSButton] {
        guard let view else { return [] }
        var result: [NSButton] = []
        if let button = view as? NSButton { result.append(button) }
        for subview in view.subviews { result.append(contentsOf: buttons(in: subview)) }
        return result
    }

    private static func resizeHandleCount(in view: NSView) -> Int {
        view.subviews.filter { String(describing: type(of: $0)).contains("ClockResizeHandleView") }.count
    }

    private static func visibleResizeHandles(in view: NSView) -> Int {
        view.subviews.filter { String(describing: type(of: $0)).contains("ClockResizeHandleView") && !$0.isHidden }.count
    }

    private static func describe(_ rect: CGRect) -> String {
        String(format: "x=%.1f y=%.1f w=%.1f h=%.1f", rect.origin.x, rect.origin.y, rect.width, rect.height)
    }

    private static func describe(_ size: CGSize) -> String {
        String(format: "%.1fx%.1f", size.width, size.height)
    }

    // MARK: - Snapshot rendering

    /// Renders the settings window and clock face to PNGs without needing screen-capture
    /// permission. Used for visual QA in headless environments.
    static func renderSettingsSnapshots(to directory: String, delegate: AppDelegate) {
        let url = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)

        Task { @MainActor in
            guard let controller = delegate.settingsController, let store = delegate.store else {
                print("RENDER FAILED: missing settings controller")
                exit(1)
            }
            await wait(400)
            controller.show()
            await wait(450)

            if let window = controller.window {
                print(String(format: "WINDOW frame=%.1fx%.1f content=%.1fx%.1f",
                             window.frame.width, window.frame.height,
                             window.contentView?.bounds.width ?? 0, window.contentView?.bounds.height ?? 0))
            }

            var failures = 0
            @MainActor func snapshot(_ name: String) async {
                await wait(360)
                let ok = renderSnapshot(name: name, window: controller.window, directory: url)
                print(ok ? "RENDERED \(name)" : "RENDER FAILED \(name)")
                if !ok { failures += 1 }
            }

            // Dark appearance, English (default), all four tabs with the Mist preset.
            if let window = controller.window { window.appearance = NSAppearance(named: .darkAqua) }
            store.resetToDefaults()
            store.updateBehavior { $0.language = .english }
            // Seed a little font history so the Typography snapshot shows the recent chips.
            for family in ["Menlo", "Georgia", "Avenir Next"] where SystemFontCatalog.isAvailable(family) {
                store.rememberRecentFont(family)
            }
            // Seed two saved styles so the Appearance snapshots show the My Styles row.
            store.updateAppearance {
                $0.textColor = RGBAColor(hex: 0xFFB86B)
                $0.fontFamily = .avenirNext
                $0.fontWeight = .semibold
                $0.backgroundStyle = .glass
                $0.backgroundColor = RGBAColor(hex: 0x1B1F2A)
                $0.backgroundOpacity = 0.6
                $0.cornerRadius = 18
                $0.glow = 0.25
            }
            store.saveCurrentAsStyle(name: "Sunset", position: nil)
            store.updateAppearance {
                $0.textColor = RGBAColor(hex: 0x7FE7FF)
                $0.fontFamily = .mono
                $0.fontWeight = .bold
                $0.backgroundStyle = .transparent
                $0.glow = 0.4
            }
            store.saveCurrentAsStyle(name: "Ocean", position: nil)
            store.resetToDefaults()
            for tab in [SettingsTab.appearance, .typography, .time, .general] {
                controller.navigation.selectedTab = tab
                await snapshot("en-dark-\(tab.rawValue)")
            }

            // Preset showcase: Ink switches the preview to the light desktop backdrop,
            // Neon shows the glow on the dark backdrop.
            if let ink = ClockPreset.preset(id: "ink") {
                store.apply(ink)
                controller.navigation.selectedTab = .appearance
                await snapshot("en-dark-appearance-ink")
            }
            if let neon = ClockPreset.preset(id: "neon") {
                store.apply(neon)
                controller.navigation.selectedTab = .appearance
                await snapshot("en-dark-appearance-neon")
            }

            // Light appearance with Ink so both the chrome and the light preview are visible.
            if let window = controller.window { window.appearance = NSAppearance(named: .aqua) }
            if let ink = ClockPreset.preset(id: "ink") { store.apply(ink) }
            controller.navigation.selectedTab = .appearance
            await snapshot("en-light-appearance-ink")
            controller.navigation.selectedTab = .general
            await snapshot("en-light-general")

            // Simplified Chinese, dark appearance.
            if let window = controller.window { window.appearance = NSAppearance(named: .darkAqua) }
            store.resetToDefaults()
            store.updateBehavior { $0.language = .simplifiedChinese }
            for tab in [SettingsTab.appearance, .typography, .time, .general] {
                controller.navigation.selectedTab = tab
                await snapshot("zh-dark-\(tab.rawValue)")
            }
            if let ink = ClockPreset.preset(id: "ink") {
                store.apply(ink)
                controller.navigation.selectedTab = .appearance
                await snapshot("zh-dark-appearance-ink")
            }

            // Floating panel snapshots: the exact renderer that draws the desktop clock.
            if let canvas = delegate.panelController?.debugCanvas {
                if let window = controller.window { window.orderOut(nil) }
                for id in ["mist", "minimal", "amber", "neon", "paper", "ink"] {
                    guard let preset = ClockPreset.preset(id: id) else { continue }
                    store.apply(preset)
                    await wait(240)
                    let ok = renderViewSnapshot(name: "panel-\(id)", view: canvas, directory: url)
                    print(ok ? "RENDERED panel-\(id)" : "RENDER FAILED panel-\(id)")
                    if !ok { failures += 1 }
                }

                // 12-hour clock with a date row exercises meridiem baseline alignment
                // and the secondary date line in both languages.
                store.resetToDefaults()
                store.updateAppearance {
                    $0.backgroundStyle = .solid
                    $0.backgroundColor = RGBAColor(hex: 0x241F1B)
                    $0.backgroundOpacity = 0.94
                    $0.cornerRadius = 12
                    $0.textColor = RGBAColor(hex: 0xF4E7D3)
                }
                store.updateTiming {
                    $0.use24Hour = false
                    $0.showDate = true
                    $0.showWeekday = true
                    $0.blinkColon = false
                }
                for (language, name) in [(AppLanguage.english, "en"), (AppLanguage.simplifiedChinese, "zh")] {
                    store.updateBehavior { $0.language = language }
                    await wait(260)
                    let ok = renderViewSnapshot(name: "panel-date-12h-\(name)", view: canvas, directory: url)
                    print(ok ? "RENDERED panel-date-12h-\(name)" : "RENDER FAILED panel-date-12h-\(name)")
                    if !ok { failures += 1 }
                }
            }

            print("RENDER DONE: \(url.path) failures=\(failures)")
            exit(failures == 0 ? 0 : 1)
        }
    }

    private static func renderViewSnapshot(name: String, view: NSView, directory: URL) -> Bool {
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return false }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { return false }
        do {
            try data.write(to: directory.appendingPathComponent("\(name).png"))
            return true
        } catch {
            print("render write error: \(error)")
            return false
        }
    }

    private static func renderSnapshot(name: String, window: NSWindow?, directory: URL) -> Bool {
        guard let window, let view = window.contentView else { return false }
        window.displayIfNeeded()
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return false }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { return false }
        let file = directory.appendingPathComponent("\(name).png")
        do {
            try data.write(to: file)
            return true
        } catch {
            print("render write error: \(error)")
            return false
        }
    }
}
