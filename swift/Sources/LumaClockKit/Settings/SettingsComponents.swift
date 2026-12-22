import SwiftUI

// MARK: - Cards

struct SettingsCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.cardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.035), radius: 8, x: 0, y: 3)
    }
}

struct CardHeader: View {
    let title: String
    var badge: String?

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
            if let badge {
                Text(badge)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Palette.accentText)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule(style: .continuous).fill(Palette.accent.opacity(0.14)))
            }
            Spacer(minLength: 0)
        }
    }
}

struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(height: 1)
    }
}

// MARK: - Controls

struct ToggleRow: View {
    let title: String
    var subtitle: String?
    @Binding var isOn: Bool
    var disabled: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.textPrimary.opacity(disabled ? 0.42 : 1))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary.opacity(disabled ? 0.45 : 1))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(Palette.accent)
                .disabled(disabled)
        }
        .opacity(disabled ? 0.85 : 1)
    }
}

struct LumaSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let valueText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Palette.textPrimary)
                Spacer()
                Text(valueText)
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(Palette.textSecondary)
            }
            Slider(value: $value, in: range)
                .controlSize(.small)
                .tint(Palette.accent)
        }
    }
}

struct PillSegment<Option: Hashable>: Identifiable {
    let value: Option
    let title: String
    var icon: String?

    var id: Option { value }
}

struct SegmentedPill<Option: Hashable>: View {
    let options: [PillSegment<Option>]
    @Binding var selection: Option

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                segment(option)
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Palette.fieldBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Palette.fieldBorder, lineWidth: 0.8)
        )
    }

    private func segment(_ option: PillSegment<Option>) -> some View {
        let selected = option.value == selection
        return Button {
            withAnimation(.easeOut(duration: 0.16)) {
                selection = option.value
            }
        } label: {
            HStack(spacing: 5) {
                if let icon = option.icon {
                    Image(systemName: icon)
                        .font(.system(size: 10.5, weight: .semibold))
                }
                Text(option.title)
                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
            }
            .foregroundStyle(selected ? Palette.textPrimary : Palette.textSecondary)
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                        .fill(Palette.card)
                        .shadow(color: Color.black.opacity(0.12), radius: 2.5, x: 0, y: 1)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                .stroke(Palette.accent.opacity(0.32), lineWidth: 0.8)
                        )
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ColorSwatchButton: View {
    let color: RGBAColor
    let selected: Bool
    var size: CGFloat = 24
    /// Present only for saved custom colors; built-in swatches cannot be removed.
    var onDelete: (() -> Void)?
    var deleteTitle: String = ""
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        if let onDelete {
            swatchButton
                .contextMenu {
                    Button(role: .destructive, action: onDelete) {
                        Label(deleteTitle, systemImage: "trash")
                    }
                }
        } else {
            swatchButton
        }
    }

    private var swatchButton: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(color.color)
                Circle()
                    .strokeBorder(Color.black.opacity(0.22), lineWidth: 0.9)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.38, weight: .bold))
                        .foregroundStyle(color.luminance > 0.58 ? Color.black.opacity(0.72) : Color.white)
                }
            }
            .frame(width: size, height: size)
            .padding(3)
            .overlay(
                Circle()
                    .strokeBorder(selected ? Palette.accent : Color.clear, lineWidth: 2)
            )
            .scaleEffect(hovering ? 1.06 : 1)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .animation(.easeOut(duration: 0.15), value: selected)
        .help(color.hexString)
    }
}

struct LumaButton: View {
    enum Kind {
        case secondary
        case primary
        case destructive
        case quiet
    }

    let title: String
    var systemImage: String?
    var kind: Kind = .secondary
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 13)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(stroke, lineWidth: 0.8)
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }

    private var foreground: Color {
        switch kind {
        case .secondary: return Palette.textPrimary
        case .primary: return Palette.onAccent
        case .destructive: return Palette.destructive
        case .quiet: return Palette.textSecondary
        }
    }

    private var fill: Color {
        switch kind {
        case .secondary: return hovering ? Palette.fieldBg : Palette.card
        case .primary: return Palette.accent.opacity(hovering ? 0.88 : 1)
        case .destructive: return Palette.destructive.opacity(hovering ? 0.16 : 0.09)
        case .quiet: return hovering ? Palette.hoverBg : Color.clear
        }
    }

    private var stroke: Color {
        switch kind {
        case .secondary: return Palette.cardBorder
        case .primary: return Color.clear
        case .destructive: return Palette.destructive.opacity(0.28)
        case .quiet: return Color.clear
        }
    }
}

/// Native color well wrapped in the same capsule language as the rest of Settings.
/// Clicking the hex value opens an RGB / hex editor for exact numeric input.
/// Custom colors are reported through `onCommit` once the pick settles (or when the
/// system color panel closes), so a drag through the color wheel saves a single entry
/// instead of every intermediate shade.
struct ColorWellControl: View {
    @Binding var color: RGBAColor
    let label: String
    var doneTitle: String = "Done"
    var editHelp: String = "Edit RGB / Hex"
    var hint: String = ""
    var onCommit: ((RGBAColor) -> Void)? = nil

    @State private var pendingColor: RGBAColor?
    @State private var commitTask: Task<Void, Never>?
    @State private var showingEditor = false
    @State private var redField = ""
    @State private var greenField = ""
    @State private var blueField = ""
    @State private var hexField = ""

    var body: some View {
        HStack(spacing: 7) {
            ColorPicker("", selection: colorBinding, supportsOpacity: false)
                .labelsHidden()
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Palette.textPrimary)
                Button(action: openEditor) {
                    HStack(spacing: 3) {
                        Text(color.hexString)
                            .font(.system(size: 10.5, weight: .medium).monospaced())
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 8, weight: .semibold))
                    }
                    .foregroundStyle(Palette.textTertiary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(editHelp)
                .accessibilityLabel(editHelp)
                .popover(isPresented: $showingEditor, arrowEdge: .bottom) {
                    editorPopover
                        .onDisappear {
                            commitEditorFields()
                            flushPendingCommit()
                        }
                }
            }
        }
        .padding(.leading, 7)
        .padding(.trailing, 10)
        .frame(height: 34)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Palette.fieldBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(Palette.fieldBorder, lineWidth: 0.8)
        )
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { notification in
            if notification.object is NSColorPanel {
                flushPendingCommit()
            }
        }
        .onDisappear {
            flushPendingCommit()
        }
    }

    // MARK: - RGB / hex editor

    private var editorPopover: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(color.color)
                    .frame(width: 30, height: 30)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Color.black.opacity(0.18), lineWidth: 0.8)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(color.hexString)
                        .font(.system(size: 13, weight: .semibold).monospaced())
                        .foregroundStyle(Palette.textPrimary)
                    Text("RGB \(redValue), \(greenValue), \(blueValue)")
                        .font(.system(size: 10.5).monospacedDigit())
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer(minLength: 0)
            }

            HStack(alignment: .bottom, spacing: 8) {
                rgbField("R", text: $redField)
                rgbField("G", text: $greenField)
                rgbField("B", text: $blueField)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("HEX")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                TextField("#RRGGBB", text: $hexField)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, weight: .medium).monospaced())
                    .onSubmit { commitEditorFields() }
            }

            if !hint.isEmpty {
                Text(hint)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()
                Button(doneTitle) {
                    commitEditorFields()
                    showingEditor = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14)
        .frame(width: 236)
        .onChange(of: redField) { _, _ in rgbFieldsChanged() }
        .onChange(of: greenField) { _, _ in rgbFieldsChanged() }
        .onChange(of: blueField) { _, _ in rgbFieldsChanged() }
        .onChange(of: hexField) { _, newValue in hexFieldChanged(newValue) }
    }

    private var redValue: Int { Int((color.red * 255).rounded()) }
    private var greenValue: Int { Int((color.green * 255).rounded()) }
    private var blueValue: Int { Int((color.blue * 255).rounded()) }

    private func rgbField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
            TextField("0–255", text: text)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .multilineTextAlignment(.center)
                .frame(width: 60)
        }
    }

    private func openEditor() {
        syncFields(from: color)
        showingEditor = true
    }

    private func syncFields(from value: RGBAColor) {
        redField = "\(Int((value.red * 255).rounded()))"
        greenField = "\(Int((value.green * 255).rounded()))"
        blueField = "\(Int((value.blue * 255).rounded()))"
        hexField = value.hexString
    }

    private func syncRGBFields(from value: RGBAColor) {
        let red = "\(Int((value.red * 255).rounded()))"
        let green = "\(Int((value.green * 255).rounded()))"
        let blue = "\(Int((value.blue * 255).rounded()))"
        if redField != red { redField = red }
        if greenField != green { greenField = green }
        if blueField != blue { blueField = blue }
    }

    private func rgbFieldsChanged() {
        guard let candidate = RGBInput.color(red: redField, green: greenField, blue: blueField),
              candidate.hexString != color.hexString else { return }
        applyEditedColor(candidate)
        if hexField != candidate.hexString { hexField = candidate.hexString }
    }

    private func hexFieldChanged(_ newValue: String) {
        // While typing, only a complete 6-digit value is applied. The text field is
        // never rewritten here, so lowercase input, deleting a digit or typing a
        // 3-character prefix cannot corrupt what the user is entering.
        guard let parsed = RGBInput.exactColor(hex: newValue), parsed.hexString != color.hexString else { return }
        applyEditedColor(parsed)
        syncRGBFields(from: parsed)
    }

    /// Applies a live edit without touching the hex text field. Saved custom colors
    /// are committed once when the popover closes, so intermediate keystrokes never
    /// flood the recent-color list.
    private func applyEditedColor(_ candidate: RGBAColor) {
        color = candidate
        guard onCommit != nil else { return }
        pendingColor = candidate
        commitTask?.cancel()
        commitTask = nil
    }

    /// Finalizes the editor when Done is pressed, Return is hit or the popover closes:
    /// accepts 3-digit shorthand, then rewrites HEX and RGB fields from the final color
    /// so invalid leftovers (e.g. "12" or "300") snap back to the applied value.
    private func commitEditorFields() {
        var finalColor = color
        if let parsed = RGBInput.color(hex: hexField), parsed.hexString != color.hexString {
            finalColor = parsed
            color = parsed
            if onCommit != nil { pendingColor = parsed }
        }
        let normalizedHex = finalColor.hexString
        if hexField != normalizedHex { hexField = normalizedHex }
        syncRGBFields(from: finalColor)
    }

    private var colorBinding: Binding<Color> {
        Binding(
            get: { color.color },
            set: { newColor in
                let picked = RGBAColor(color: newColor)
                guard picked != color else { return }
                color = picked
                guard onCommit != nil else { return }
                pendingColor = picked
                commitTask?.cancel()
                commitTask = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 650_000_000)
                    guard !Task.isCancelled else { return }
                    flushPendingCommit()
                }
            }
        )
    }

    private func flushPendingCommit() {
        commitTask?.cancel()
        commitTask = nil
        guard let picked = pendingColor else { return }
        pendingColor = nil
        onCommit?(picked)
    }
}

/// Left-to-right wrapping layout for color swatches: built-in swatches first, then
/// the most recently used custom colors, flowing onto extra rows as the list grows.
struct ColorFlowLayout: Layout {
    var spacing: CGFloat = 3
    var rowSpacing: CGFloat = 1

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widestRow: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth + 0.5 {
                x = 0
                y += rowHeight + rowSpacing
                rowHeight = 0
            }
            x += size.width + spacing
            widestRow = max(widestRow, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        let width = maxWidth.isFinite ? min(widestRow, maxWidth) : widestRow
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth + 0.5 {
                x = 0
                y += rowHeight + rowSpacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: bounds.minX + x, y: bounds.minY + y),
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
