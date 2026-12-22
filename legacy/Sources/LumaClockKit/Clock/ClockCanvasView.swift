import AppKit

/// An invisible grab strip along one edge or corner of the clock panel. Hovering shows
/// the matching resize cursor; dragging scales the clock live around the opposite edge.
final class ClockResizeHandleView: NSView {
    let edge: ClockResizeEdge
    var onBegin: ((ClockResizeEdge, NSPoint) -> Void)?
    var onDrag: ((ClockResizeEdge, NSPoint) -> Void)?
    var onEnd: ((ClockResizeEdge) -> Void)?
    var onContextMenu: ((NSEvent) -> Void)?

    init(edge: ClockResizeEdge) {
        self.edge = edge
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isOpaque: Bool { false }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        discardCursorRects()
        guard !isHidden else { return }
        addCursorRect(bounds, cursor: ResizeCursorProvider.cursor(for: edge))
    }

    override func mouseDown(with event: NSEvent) {
        ResizeCursorProvider.cursor(for: edge).set()
        onBegin?(edge, screenPoint(for: event))
    }

    override func mouseDragged(with event: NSEvent) {
        ResizeCursorProvider.cursor(for: edge).set()
        onDrag?(edge, screenPoint(for: event))
    }

    override func mouseUp(with event: NSEvent) {
        onEnd?(edge)
    }

    /// Screen-space location (AppKit bottom-left origin) of the event. Reading the
    /// event rather than the live cursor keeps tracking exact even while the panel
    /// itself moves and grows under the pointer during the drag.
    private func screenPoint(for event: NSEvent) -> NSPoint {
        guard let window else { return NSEvent.mouseLocation }
        return window.convertPoint(toScreen: event.locationInWindow)
    }

    override func rightMouseDown(with event: NSEvent) {
        onContextMenu?(event)
    }
}

/// Root content view of the panel. It hosts the AppKit-drawn clock in the middle and
/// lays out eight transparent resize handles along the perimeter. Interior drags move
/// the clock; right-clicks (or Control-clicks) open the quick menu.
///
/// The panel is non-activating and can never become key, so AppKit's cursor rects
/// (`resetCursorRects`) never fire while it is inactive — which meant the cursor only
/// changed after the first click. Instead the canvas installs an always-active tracking
/// area and resolves the hovered region itself, so moving onto an edge immediately
/// shows the resize cursor and moving onto the face shows the open hand.
final class ClockCanvasView: NSView {
    enum HoverTarget: Equatable {
        case resize(ClockResizeEdge)
        case move
        case none
    }

    let faceView: ClockFaceNSView
    var menuProvider: (() -> NSMenu)?
    private var handles: [ClockResizeHandleView] = []
    private var resizeEnabled = true
    private var dragEnabled = true
    private var hoverTrackingArea: NSTrackingArea?

    var onResizeBegin: ((ClockResizeEdge, NSPoint) -> Void)?
    var onResizeDrag: ((ClockResizeEdge, NSPoint) -> Void)?
    var onResizeEnd: ((ClockResizeEdge) -> Void)?

    init(faceView: ClockFaceNSView) {
        self.faceView = faceView
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        addSubview(faceView)

        for edge in ClockResizeEdge.allCases {
            let handle = ClockResizeHandleView(edge: edge)
            handle.onBegin = { [weak self] edge, point in self?.onResizeBegin?(edge, point) }
            handle.onDrag = { [weak self] edge, point in self?.onResizeDrag?(edge, point) }
            handle.onEnd = { [weak self] edge in self?.onResizeEnd?(edge) }
            handle.onContextMenu = { [weak self] event in self?.presentContextMenu(with: event) }
            addSubview(handle)
            handles.append(handle)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isOpaque: Bool { false }

    override var acceptsFirstResponder: Bool { false }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        super.resetCursorRects()
        discardCursorRects()
        addCursorRect(bounds, cursor: dragEnabled ? .openHand : .arrow)
    }

    // MARK: - Hover cursor

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            installHoverTrackingAreaIfNeeded()
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
            self.hoverTrackingArea = nil
        }
        installHoverTrackingAreaIfNeeded()
    }

    private func installHoverTrackingAreaIfNeeded() {
        guard hoverTrackingArea == nil, window != nil else { return }
        // `.activeAlways` keeps the area live while the app is inactive (the normal
        // state for this overlay panel); `.inVisibleRect` follows every resize.
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .cursorUpdate, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    /// Which cursor region a point in canvas coordinates falls into. Internal so
    /// diagnostics can verify hover behaviour without a physical pointer.
    func hoverTarget(at point: CGPoint) -> HoverTarget {
        if resizeEnabled, let handle = handles.first(where: { !$0.isHidden && $0.frame.contains(point) }) {
            return .resize(handle.edge)
        }
        return dragEnabled ? .move : .none
    }

    private func applyCursor(for event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        switch hoverTarget(at: point) {
        case .resize(let edge):
            ResizeCursorProvider.cursor(for: edge).set()
        case .move:
            NSCursor.openHand.set()
        case .none:
            NSCursor.arrow.set()
        }
    }

    override func cursorUpdate(with event: NSEvent) {
        applyCursor(for: event)
    }

    override func mouseEntered(with event: NSEvent) {
        applyCursor(for: event)
    }

    override func mouseMoved(with event: NSEvent) {
        applyCursor(for: event)
    }

    override func mouseExited(with event: NSEvent) {
        NSCursor.arrow.set()
    }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            presentContextMenu(with: event)
            return
        }
        guard dragEnabled, let window else { return }
        NSCursor.closedHand.push()
        window.performDrag(with: event)
        NSCursor.pop()
    }

    override func rightMouseDown(with event: NSEvent) {
        presentContextMenu(with: event)
    }

    func presentContextMenu(with event: NSEvent) {
        guard let menu = menuProvider?() else { return }
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    func setDragEnabled(_ enabled: Bool) {
        guard enabled != dragEnabled else { return }
        dragEnabled = enabled
        window?.invalidateCursorRects(for: self)
    }

    override func layout() {
        super.layout()
        layoutChildren()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        layoutChildren()
    }

    func setResizeEnabled(_ enabled: Bool) {
        guard enabled != resizeEnabled else { return }
        resizeEnabled = enabled
        for handle in handles {
            handle.isHidden = !enabled
            if enabled, let window {
                window.invalidateCursorRects(for: handle)
            }
        }
        window?.invalidateCursorRects(for: self)
    }

    private func layoutChildren() {
        faceView.frame = bounds
        installHoverTrackingAreaIfNeeded()
        let width = bounds.width
        let height = bounds.height
        guard width > 1, height > 1 else { return }

        // The visible clock pill sits inside a transparent shadow margin (about 16% of
        // the panel height on each side). The grab band must cover that margin *and*
        // reach into the visible edge, otherwise users who grab the border they can see
        // hit the move-drag surface instead of the resize handle.
        let grabDepth = min(width, height) * 0.085
        let thickness = min(max(6, height * 0.16 + grabDepth), min(width, height) * 0.3)
        let corner = min(thickness * 1.5, width * 0.3, height * 0.42)

        let frames: [ClockResizeEdge: CGRect] = [
            .top: CGRect(x: corner, y: height - thickness, width: max(0, width - corner * 2), height: thickness),
            .bottom: CGRect(x: corner, y: 0, width: max(0, width - corner * 2), height: thickness),
            .left: CGRect(x: 0, y: corner, width: thickness, height: max(0, height - corner * 2)),
            .right: CGRect(x: width - thickness, y: corner, width: thickness, height: max(0, height - corner * 2)),
            .topLeft: CGRect(x: 0, y: height - corner, width: corner, height: corner),
            .topRight: CGRect(x: width - corner, y: height - corner, width: corner, height: corner),
            .bottomLeft: CGRect(x: 0, y: 0, width: corner, height: corner),
            .bottomRight: CGRect(x: width - corner, y: 0, width: corner, height: corner)
        ]

        for handle in handles {
            handle.frame = frames[handle.edge] ?? .zero
            if !handle.isHidden, let window {
                window.invalidateCursorRects(for: handle)
            }
        }
    }
}
