import AppKit
import CoreText
import Metal
import QuartzCore

/// Geometry derived from the font size. Everything scales proportionally so the
/// panel can be resized by dragging any edge while keeping its exact proportions.
struct ClockMetrics {
    let fontSize: CGFloat
    let tracking: CGFloat
    let margin: CGFloat
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat
    let cornerRadius: CGFloat
    let dropRadius: CGFloat
    let dropOffset: CGFloat
    let glowRadius: CGFloat
    let dateSize: CGFloat
    let dateSpacing: CGFloat
    let meridiemSize: CGFloat
    let meridiemSpacing: CGFloat
    let baseFont: NSFont
    let dateFont: NSFont
    let meridiemFont: NSFont
    let digitWidth: CGFloat
    let colonWidth: CGFloat

    init(preferences: ClockPreferences) {
        let s = CGFloat(preferences.fontSize)
        fontSize = s

        let base = preferences.font(size: s, weight: preferences.fontWeight)
        baseFont = base

        tracking = CGFloat(preferences.letterSpacing) * s / 32
        margin = s * 0.36
        horizontalPadding = s * 0.34
        verticalPadding = s * 0.15
        cornerRadius = max(0, CGFloat(preferences.cornerRadius) * s / 32)
        dropRadius = s * 0.15
        dropOffset = s * 0.055
        glowRadius = s * 0.26
        dateSize = s * 0.27
        dateSpacing = s * 0.035
        meridiemSize = s * 0.27
        meridiemSpacing = s * 0.13

        dateFont = preferences.font(size: dateSize, weight: .medium)
        meridiemFont = preferences.font(size: meridiemSize, weight: .semibold)

        let attributes: [NSAttributedString.Key: Any] = [.font: base]
        let widths = (0...9).map { ("\($0)" as NSString).size(withAttributes: attributes).width }
        digitWidth = widths.max() ?? s * 0.6
        colonWidth = (":" as NSString).size(withAttributes: attributes).width
    }

    /// Metrics only depend on typography and corner radius, so the ticker reuses the
    /// same fonts and digit measurements every second instead of rebuilding them.
    private struct Key: Hashable {
        let fontSize: Double
        let fontFamily: ClockFontFamily
        let customFontFamily: String?
        let fontWeight: ClockFontWeight
        let letterSpacing: Double
        let cornerRadius: Double
    }

    @MainActor private static var cache: [Key: ClockMetrics] = [:]
    private static let cacheLimit = 8

    @MainActor
    static func cached(for preferences: ClockPreferences) -> ClockMetrics {
        let key = Key(
            fontSize: preferences.fontSize,
            fontFamily: preferences.fontFamily,
            customFontFamily: preferences.customFontFamily,
            fontWeight: preferences.fontWeight,
            letterSpacing: preferences.letterSpacing,
            cornerRadius: preferences.cornerRadius
        )
        if let existing = cache[key] { return existing }
        let metrics = ClockMetrics(preferences: preferences)
        if cache.count >= cacheLimit { cache.removeAll(keepingCapacity: true) }
        cache[key] = metrics
        return metrics
    }

    /// Releases cached fonts and measurements when the settings window closes.
    @MainActor
    static func clearCache() {
        cache.removeAll(keepingCapacity: false)
    }
}

/// Everything needed to draw one frame of the clock: layout, CoreText lines and colors.
/// Built on demand from preferences + display and rendered by `ClockFaceLayer`.
struct ClockFaceScene {
    struct PlacedLine {
        let line: CTLine
        let origin: CGPoint
    }

    let preferences: ClockPreferences
    let metrics: ClockMetrics
    let size: CGSize
    let hasBackground: Bool
    let pillRect: CGRect
    let cornerRadius: CGFloat
    let digits: [PlacedLine]
    let colons: [PlacedLine]
    let dateLine: PlacedLine?
    let meridiemLine: PlacedLine?

    private enum Token {
        case digit(Character)
        case colon
    }

    init(preferences: ClockPreferences, display: ClockDisplay, metrics: ClockMetrics) {
        self.preferences = preferences
        self.metrics = metrics

        let textColor = preferences.textColor.nsColor
        let digitColor = textColor.cgColor
        let colonColor = textColor.cgColor
        let dateColor = textColor.withAlphaComponent(textColor.alphaComponent * 0.82).cgColor
        let meridiemColor = textColor.withAlphaComponent(textColor.alphaComponent * 0.86).cgColor

        var tokens: [Token] = []
        for character in display.hour { tokens.append(.digit(character)) }
        tokens.append(.colon)
        for character in display.minute { tokens.append(.digit(character)) }
        if preferences.showSeconds {
            tokens.append(.colon)
            for character in display.second { tokens.append(.digit(character)) }
        }

        let baseFont = metrics.baseFont
        let baseAscent = max(0, baseFont.ascender)
        let baseDescent = max(0, -baseFont.descender)
        let baseLeading = max(0, baseFont.leading)

        let meridiemFont = metrics.meridiemFont
        let meridiemAscent = max(0, meridiemFont.ascender)
        let meridiemDescent = max(0, -meridiemFont.descender)
        let meridiemLeading = max(0, meridiemFont.leading)

        let dateFont = metrics.dateFont
        let dateAscent = max(0, dateFont.ascender)
        let dateDescent = max(0, -dateFont.descender)
        let dateLeading = max(0, dateFont.leading)

        let hasMeridiem = display.meridiem != nil
        let aboveBaseline = max(baseAscent, hasMeridiem ? meridiemAscent : 0)
        let belowBaseline = max(baseDescent + baseLeading, hasMeridiem ? meridiemDescent + meridiemLeading : 0)
        let timeRowHeight = aboveBaseline + belowBaseline

        let tokenSlotWidths: [CGFloat] = tokens.map { token in
            switch token {
            case .digit: return metrics.digitWidth
            case .colon: return metrics.colonWidth
            }
        }
        let digitsRowWidth = tokenSlotWidths.reduce(0, +) + metrics.tracking * CGFloat(max(0, tokens.count - 1))

        let meridiemKern = metrics.meridiemSize * 0.09
        let meridiemText = display.meridiem.map { Self.makeLine($0, font: meridiemFont, color: meridiemColor, kern: meridiemKern) }
        let meridiemWidth = meridiemText.map { CGFloat(CTLineGetTypographicBounds($0, nil, nil, nil)) } ?? 0
        let timeRowWidth = digitsRowWidth + (meridiemText != nil ? metrics.meridiemSpacing + meridiemWidth : 0)

        let dateKern = metrics.dateSize * 0.055 + metrics.tracking * 0.5
        let dateTextLine = display.dateText.map { Self.makeLine($0, font: dateFont, color: dateColor, kern: dateKern) }
        let dateWidth = dateTextLine.map { CGFloat(CTLineGetTypographicBounds($0, nil, nil, nil)) } ?? 0
        let dateHeight = dateTextLine != nil ? dateAscent + dateDescent + dateLeading : 0

        let contentWidth = max(timeRowWidth, dateWidth)
        let contentHeight = timeRowHeight + (dateTextLine != nil ? metrics.dateSpacing + dateHeight : 0)

        let hasBackground = preferences.backgroundStyle != .transparent
        self.hasBackground = hasBackground
        let padH = hasBackground ? metrics.horizontalPadding : 0
        let padV = hasBackground ? metrics.verticalPadding : 0
        let pillWidth = contentWidth + padH * 2
        let pillHeight = contentHeight + padV * 2
        let margin = metrics.margin
        let totalSize = CGSize(width: pillWidth + margin * 2, height: pillHeight + margin * 2)

        self.size = totalSize
        let pill = CGRect(x: margin, y: margin, width: pillWidth, height: pillHeight)
        self.pillRect = pill
        let clampedRadius = max(0, metrics.cornerRadius)
        self.cornerRadius = min(clampedRadius, min(pillWidth, pillHeight) / 2)

        // AppKit layers use a bottom-left origin, matching SwiftUI's top-down layout
        // after flipping the vertical axis.
        let contentLeft = pill.minX + padH
        let contentTop = pill.maxY - padV
        let timeRowX = contentLeft + (contentWidth - timeRowWidth) / 2
        let baselineY = contentTop - aboveBaseline

        var digitLines: [PlacedLine] = []
        var colonLines: [PlacedLine] = []
        var cursorX = timeRowX
        for (index, token) in tokens.enumerated() {
            let slotWidth = tokenSlotWidths[index]
            switch token {
            case .digit(let character):
                let line = Self.makeLine(String(character), font: baseFont, color: digitColor, kern: 0)
                let lineWidth = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
                let originX = cursorX + (slotWidth - lineWidth) / 2
                digitLines.append(PlacedLine(line: line, origin: CGPoint(x: originX, y: baselineY)))
            case .colon:
                let line = Self.makeLine(":", font: baseFont, color: colonColor, kern: 0)
                let lineWidth = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
                let originX = cursorX + (slotWidth - lineWidth) / 2
                colonLines.append(PlacedLine(line: line, origin: CGPoint(x: originX, y: baselineY)))
            }
            cursorX += slotWidth + (index < tokens.count - 1 ? metrics.tracking : 0)
        }
        self.digits = digitLines
        self.colons = colonLines

        if let meridiemText {
            let originX = timeRowX + digitsRowWidth + metrics.meridiemSpacing
            self.meridiemLine = PlacedLine(line: meridiemText, origin: CGPoint(x: originX, y: baselineY))
        } else {
            self.meridiemLine = nil
        }

        if let dateTextLine {
            let originX = contentLeft + (contentWidth - dateWidth) / 2
            let dateTop = contentTop - timeRowHeight - metrics.dateSpacing
            let dateBaseline = dateTop - dateAscent
            self.dateLine = PlacedLine(line: dateTextLine, origin: CGPoint(x: originX, y: dateBaseline))
        } else {
            self.dateLine = nil
        }
    }

    private static func makeLine(_ text: String, font: NSFont, color: CGColor, kern: CGFloat) -> CTLine {
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font as CTFont,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
            NSAttributedString.Key(kCTKernAttributeName as String): kern
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    }

    // MARK: - Drawing

    /// Offset that centers the intrinsic scene inside a view whose bounds were rounded
    /// up to whole points for the window frame.
    func contentOffset(in bounds: CGRect) -> CGPoint {
        CGPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2)
    }

    func pillRect(in bounds: CGRect) -> CGRect {
        let offset = contentOffset(in: bounds)
        return pillRect.offsetBy(dx: offset.x, dy: offset.y)
    }

    func roundedPillPath(in bounds: CGRect) -> CGPath {
        let rect = pillRect(in: bounds)
        let radius = min(cornerRadius, min(rect.width, rect.height) / 2)
        return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    func drawFace(in context: CGContext, bounds: CGRect) {
        let offset = contentOffset(in: bounds)
        context.saveGState()
        context.translateBy(x: offset.x, y: offset.y)
        drawBackground(in: context)
        for placed in digits { draw(placed, in: context) }
        if let dateLine { draw(dateLine, in: context) }
        if let meridiemLine { draw(meridiemLine, in: context) }
        context.restoreGState()
    }

    func drawColons(in context: CGContext, bounds: CGRect) {
        let offset = contentOffset(in: bounds)
        context.saveGState()
        context.translateBy(x: offset.x, y: offset.y)
        for placed in colons { draw(placed, in: context) }
        context.restoreGState()
    }

    private func draw(_ placed: PlacedLine, in context: CGContext) {
        context.saveGState()
        context.textMatrix = .identity
        context.textPosition = placed.origin
        CTLineDraw(placed.line, context)
        context.restoreGState()
    }

    private func drawBackground(in context: CGContext) {
        guard hasBackground else { return }
        let rect = pillRect
        let radius = min(cornerRadius, min(rect.width, rect.height) / 2)
        let shape = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        let background = preferences.backgroundColor.nsColor
        let fillAlpha: CGFloat
        let rimTop: CGFloat
        let rimBottom: CGFloat
        let rimWidth: CGFloat

        switch preferences.backgroundStyle {
        case .transparent:
            return
        case .glass:
            fillAlpha = CGFloat(preferences.backgroundOpacity * 0.62) * background.alphaComponent
            rimTop = 0.30
            rimBottom = 0.05
            rimWidth = max(0.75, metrics.fontSize * 0.026)
        case .solid:
            fillAlpha = CGFloat(preferences.backgroundOpacity) * background.alphaComponent
            rimTop = 0.14
            rimBottom = 0.02
            rimWidth = max(0.75, metrics.fontSize * 0.026) * 0.8
        }

        context.saveGState()
        context.addPath(shape)
        context.setFillColor(background.withAlphaComponent(fillAlpha).cgColor)
        context.fillPath()

        // Inner rim: inset by half the line width so the stroke stays inside the pill,
        // mirroring SwiftUI's `strokeBorder`.
        let rimRect = rect.insetBy(dx: rimWidth / 2, dy: rimWidth / 2)
        let rimRadius = max(0, radius - rimWidth / 2)
        let rimPath = CGPath(roundedRect: rimRect, cornerWidth: rimRadius, cornerHeight: rimRadius, transform: nil)
        context.addPath(rimPath)
        context.setLineWidth(rimWidth)
        context.replacePathWithStrokedPath()
        context.clip()

        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let colors = [
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: rimTop),
            CGColor(srgbRed: 1, green: 1, blue: 1, alpha: rimBottom)
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0, 1]) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint(x: rect.minX, y: rect.maxY),
                end: CGPoint(x: rect.maxX, y: rect.minY),
                options: []
            )
        }
        context.restoreGState()
    }
}

// MARK: - Layers

private func makeLayer() -> CALayer {
    let layer = CALayer()
    layer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
    layer.masksToBounds = false
    return layer
}

final class ClockFaceLayer: CALayer {
    var scene: ClockFaceScene? {
        didSet { setNeedsDisplay() }
    }

    override init() {
        super.init()
        contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        needsDisplayOnBoundsChange = true
    }

    override init(layer: Any) {
        if let other = layer as? ClockFaceLayer { scene = other.scene }
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(in ctx: CGContext) {
        guard let scene else { return }
        scene.drawFace(in: ctx, bounds: bounds)
    }
}

final class ClockColonLayer: CALayer {
    var scene: ClockFaceScene? {
        didSet { setNeedsDisplay() }
    }

    override init() {
        super.init()
        contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        needsDisplayOnBoundsChange = true
    }

    override init(layer: Any) {
        if let other = layer as? ClockColonLayer { scene = other.scene }
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(in ctx: CGContext) {
        guard let scene else { return }
        scene.drawColons(in: ctx, bounds: bounds)
    }
}

/// AppKit-drawn clock face shared by the floating panel and the settings previews.
/// Drawing with CoreText + Core Animation layers avoids instantiating SwiftUI for a
/// clock-only launch, which is the single biggest CPU and memory saving in the app.
@MainActor
public final class ClockFaceNSView: NSView {
    public enum Context {
        case panel
        case preview
    }

    /// NSVisualEffectView renders its backdrop through Metal. On hosts without a
    /// Metal device (headless CI runners, some virtual machines) creating it aborts
    /// inside CoreAnimation, so glass falls back to the flat translucent pill that
    /// ClockFaceLayer already draws itself.
    private static let supportsVibrancy = MTLCreateSystemDefaultDevice() != nil

    private let context: Context
    /// A dedicated layer-backed subview keeps the drawing layers reliably above the
    /// vibrancy view that supplies the glass blur, regardless of AppKit's layer order.
    private let drawingView = NSView()
    private let dropLayer = makeLayer()
    private let glowLayer = makeLayer()
    private let faceLayer = ClockFaceLayer()
    private let colonLayer = ClockColonLayer()
    private var effectView: NSVisualEffectView?
    private var scene: ClockFaceScene?
    private var cachedSize = CGSize(width: 220, height: 80)
    private var colonDimmed = false
    private var lastPreferences: ClockPreferences?
    private var lastDisplay: ClockDisplay?

    public init(context: Context) {
        self.context = context
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = false
        layer?.backgroundColor = NSColor.clear.cgColor

        drawingView.wantsLayer = true
        drawingView.layer?.masksToBounds = false
        drawingView.layer?.backgroundColor = NSColor.clear.cgColor
        addSubview(drawingView)

        faceLayer.addSublayer(colonLayer)
        glowLayer.addSublayer(faceLayer)
        dropLayer.addSublayer(glowLayer)
        drawingView.layer?.addSublayer(dropLayer)

        dropLayer.shadowOpacity = 0
        glowLayer.shadowOpacity = 0
        colonLayer.opacity = 1

        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        setAccessibilityIdentifier("LumaClockFace")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override var isOpaque: Bool { false }

    public override var acceptsFirstResponder: Bool { false }

    public override var intrinsicContentSize: NSSize { cachedSize }

    /// The face itself never intercepts mouse events; the panel canvas behind it turns
    /// interior drags into window moves while the resize handles sit above both.
    public override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    public override func layout() {
        super.layout()
        drawingView.frame = bounds
        synchronizeLayers()
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        drawingView.layer?.contentsScale = scale
        for layer in [dropLayer, glowLayer, faceLayer, colonLayer] {
            layer.contentsScale = scale
        }
        effectView?.layer?.contentsScale = scale
        faceLayer.setNeedsDisplay()
        colonLayer.setNeedsDisplay()
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        viewDidChangeBackingProperties()
    }

    /// Applies new preferences/display state. The scene is rebuilt from cached metrics,
    /// CoreText lines are recreated, and only the drawing layers are marked dirty.
    public func update(preferences: ClockPreferences, display: ClockDisplay, colonDimmed: Bool, animateColon: Bool = true) {
        // SwiftUI may re-evaluate a preview for unrelated state changes (hover, focus,
        // slider drags); skip the CoreText rebuild when the visible output is identical.
        if lastPreferences == preferences, lastDisplay == display, self.colonDimmed == colonDimmed {
            return
        }
        lastPreferences = preferences
        lastDisplay = display

        let metrics = ClockMetrics.cached(for: preferences)
        let newScene = ClockFaceScene(preferences: preferences, display: display, metrics: metrics)
        let hadScene = scene != nil
        let previousDimmed = self.colonDimmed
        let previousSize = cachedSize

        scene = newScene
        self.colonDimmed = colonDimmed
        cachedSize = newScene.size

        faceLayer.scene = newScene
        colonLayer.scene = newScene
        synchronizeLayers()

        let targetOpacity: Float = colonDimmed ? 0.26 : 1.0
        if hadScene, previousDimmed != colonDimmed, animateColon {
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.16)
            CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
            colonLayer.opacity = targetOpacity
            CATransaction.commit()
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            colonLayer.opacity = targetOpacity
            CATransaction.commit()
        }

        setAccessibilityLabel(display.accessibilityText)
        if newScene.size != previousSize {
            invalidateIntrinsicContentSize()
        }
    }

    private func synchronizeLayers() {
        guard let scene else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        drawingView.frame = bounds
        let layerBounds = drawingView.bounds
        dropLayer.frame = layerBounds
        glowLayer.frame = layerBounds
        faceLayer.frame = layerBounds
        colonLayer.frame = layerBounds
        layer?.opacity = Float(scene.preferences.clockOpacity)

        configureShadows(for: scene, bounds: layerBounds)

        switch scene.preferences.backgroundStyle {
        case .glass:
            if Self.supportsVibrancy {
                let effect = ensureEffectView()
                effect.isHidden = false
                effect.frame = scene.pillRect(in: bounds)
                effect.layer?.cornerRadius = scene.cornerRadius
                effect.layer?.cornerCurve = .continuous
            } else {
                // No Metal device (headless CI VM, some virtual machines): skip the
                // vibrancy view and let the layer-drawn translucent pill stand in.
                effectView?.isHidden = true
            }
        case .solid, .transparent:
            effectView?.isHidden = true
        }

        CATransaction.commit()
    }

    private func configureShadows(for scene: ClockFaceScene, bounds: CGRect) {
        let preferences = scene.preferences
        let metrics = scene.metrics
        let shadowPath = scene.hasBackground ? scene.roundedPillPath(in: bounds) : nil

        if preferences.dropShadow > 0.001 {
            dropLayer.shadowOpacity = Float(preferences.dropShadow)
            dropLayer.shadowColor = NSColor.black.cgColor
            dropLayer.shadowRadius = metrics.dropRadius
            // CALayer coordinates are y-up, so a downward shadow uses a negative offset.
            dropLayer.shadowOffset = CGSize(width: 0, height: -metrics.dropOffset)
            dropLayer.shadowPath = shadowPath
        } else {
            dropLayer.shadowOpacity = 0
            dropLayer.shadowPath = nil
        }

        if preferences.glow > 0.001 {
            let textColor = preferences.textColor.nsColor
            glowLayer.shadowOpacity = Float(preferences.glow)
            glowLayer.shadowColor = textColor.cgColor
            glowLayer.shadowRadius = metrics.glowRadius
            glowLayer.shadowOffset = .zero
            glowLayer.shadowPath = shadowPath
        } else {
            glowLayer.shadowOpacity = 0
            glowLayer.shadowPath = nil
        }
    }

    private func ensureEffectView() -> NSVisualEffectView {
        if let effectView { return effectView }
        let view = NSVisualEffectView()
        view.wantsLayer = true
        view.blendingMode = context == .panel ? .behindWindow : .withinWindow
        view.material = .underWindowBackground
        view.state = .active
        view.isEmphasized = false
        view.appearance = NSAppearance(named: .darkAqua)
        view.setAccessibilityElement(false)
        view.layer?.masksToBounds = true
        view.layer?.cornerCurve = .continuous
        // AppKit orders subview layers by subview order, so placing the vibrancy view
        // below the drawing view guarantees the clock stays crisp above the blur.
        addSubview(view, positioned: .below, relativeTo: drawingView)
        effectView = view
        return view
    }
}
