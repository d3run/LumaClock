import AppKit
import LumaClockKit

/// Pure AppKit entry point.
///
/// LumaClock deliberately does not use a SwiftUI `App` with a `Settings` scene: macOS
/// restores that scene's blank system window on relaunch, which made a settings window
/// appear empty after every restart. `AppDelegate` owns the single real settings window.
@main
enum LumaClockApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        withExtendedLifetime(delegate) {
            application.run()
        }
    }
}
