import AppKit
import SwiftUI

/// SwiftUI bridge for the shared AppKit clock renderer. The floating panel uses
/// `ClockFaceNSView` directly, while Settings embeds it through this representable so
/// the live preview and preset thumbnails stay pixel-identical to the desktop clock.
struct ClockFaceRepresentable: NSViewRepresentable {
    let preferences: ClockPreferences
    let display: ClockDisplay
    let colonDimmed: Bool

    func makeNSView(context: Context) -> ClockFaceNSView {
        ClockFaceNSView(context: .preview)
    }

    func updateNSView(_ view: ClockFaceNSView, context: Context) {
        view.update(preferences: preferences, display: display, colonDimmed: colonDimmed)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: ClockFaceNSView, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }
}

/// The clock face shared by the live preview and every preset thumbnail.
public struct ClockFaceView: View {
    public let preferences: ClockPreferences
    public let display: ClockDisplay
    public let colonDimmed: Bool

    public init(preferences: ClockPreferences, display: ClockDisplay, colonDimmed: Bool = false) {
        self.preferences = preferences
        self.display = display
        self.colonDimmed = colonDimmed
    }

    public var body: some View {
        ClockFaceRepresentable(preferences: preferences, display: display, colonDimmed: colonDimmed)
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(display.accessibilityText)
    }
}
