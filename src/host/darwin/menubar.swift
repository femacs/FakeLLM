// AppKit projection only. Service & backend logic live in the Eliscript controller.
import AppKit
import CoreServices
import Darwin

func menuIcon(size: CGFloat = 18) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { bounds in
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        let scale = NSAffineTransform()
        scale.scaleX(by: bounds.width / 128, yBy: bounds.height / 128)
        scale.concat()
        NSColor.black.setStroke()
        NSColor.black.setFill()

        let ring = NSBezierPath()
        ring.lineWidth = 6
        ring.setLineDash([12, 8], count: 2, phase: 0)
        ring.appendOval(in: NSRect(x: 14, y: 14, width: 100, height: 100))
        ring.stroke()

        let prism = NSBezierPath()
        prism.lineWidth = 7.5
        prism.lineJoinStyle = .round
        prism.move(to: NSPoint(x: 64, y: 26))
        prism.line(to: NSPoint(x: 102, y: 64))
        prism.line(to: NSPoint(x: 64, y: 102))
        prism.line(to: NSPoint(x: 26, y: 64))
        prism.close()
        prism.stroke()

        let parens = NSBezierPath()
        parens.lineWidth = 7.5
        parens.lineCapStyle = .round
        parens.move(to: NSPoint(x: 54, y: 46))
        parens.curve(to: NSPoint(x: 54, y: 82), controlPoint1: NSPoint(x: 44, y: 56), controlPoint2: NSPoint(x: 44, y: 72))
        parens.move(to: NSPoint(x: 74, y: 46))
        parens.curve(to: NSPoint(x: 74, y: 82), controlPoint1: NSPoint(x: 84, y: 56), controlPoint2: NSPoint(x: 84, y: 72))
        parens.stroke()

        let dot = NSBezierPath()
        dot.appendOval(in: NSRect(x: 58, y: 58, width: 12, height: 12))
        dot.fill()
        return true
    }
    image.isTemplate = true
    return image
}

func makeSymbolImage(_ name: String, pointSize: CGFloat, weight: NSFont.Weight = .medium, small: Bool = false) -> NSImage? {
    if #available(macOS 11.0, *) {
        let base = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        let cfg = small ? base.applying(NSImage.SymbolConfiguration(scale: .small)) : base
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg)
    }
    return nil
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class FakeLLMPanelView: NSView {
    weak var popover: NSPopover?
    override var acceptsFirstResponder: Bool { true }
    override func cancelOperation(_ sender: Any?) { popover?.performClose(nil) }
}

final class HairlineDivider: NSView {
    override var wantsUpdateLayer: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: 1) }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        heightAnchor.constraint(equalToConstant: 1).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func updateLayer() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = NSColor.separatorColor.withAlphaComponent(0.55).cgColor
        }
    }
}

final class StatusPillView: NSView {
    private let dot = NSView()
    private let label = NSTextField(labelWithString: "检查中")
    private var stateName = "stopped"

    override var wantsUpdateLayer: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.cornerRadius = 10

        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.wantsLayer = true
        dot.layer?.cornerRadius = 3.5

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10.5, weight: .semibold)
        label.lineBreakMode = .byTruncatingTail
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)

        let stack = NSStackView(views: [dot, label])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 5
        addSubview(stack)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 20),
            dot.widthAnchor.constraint(equalToConstant: 7),
            dot.heightAnchor.constraint(equalToConstant: 7),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -9),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        updateAppearance()
    }
    required init?(coder: NSCoder) { fatalError() }

    func update(state: String, text: String) {
        stateName = state
        label.stringValue = text
        invalidateIntrinsicContentSize()
        updateAppearance()
    }

    private func tintColor() -> NSColor {
        switch stateName {
        case "running": return .systemGreen
        case "starting": return .systemOrange
        case "error": return .systemRed
        default: return .tertiaryLabelColor
        }
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            let color = tintColor()
            layer?.backgroundColor = color.withAlphaComponent(stateName == "running" ? 0.14 : 0.12).cgColor
            dot.layer?.backgroundColor = color.cgColor
            label.textColor = (stateName == "stopped" || stateName == "uninstalled") ? .secondaryLabelColor : color
        }
    }

    override func updateLayer() { updateAppearance() }
}

final class BadgeView: NSView {
    static let fixedWidth: CGFloat = 52
    static let fixedHeight: CGFloat = 20

    private let label = NSTextField(labelWithString: "")
    private var isVirtual = false

    override var wantsUpdateLayer: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.cornerRadius = 5

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10, weight: .medium)
        label.alignment = .center
        label.lineBreakMode = .byClipping
        addSubview(label)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: Self.fixedWidth),
            heightAnchor.constraint(equalToConstant: Self.fixedHeight),
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(text: String, virtual: Bool) {
        isVirtual = virtual
        label.stringValue = text
        updateAppearance()
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            if isVirtual {
                layer?.backgroundColor = NSColor.systemOrange.withAlphaComponent(0.14).cgColor
                label.textColor = .systemOrange
            } else {
                layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.07).cgColor
                label.textColor = .secondaryLabelColor
            }
        }
    }

    override func updateLayer() { updateAppearance() }
}

final class BackendRowView: NSControl {
    var backendID = ""
    var isActiveBackend = false { didSet { updateAppearance() } }
    var isPending = false { didSet { updateAppearance() } }
    private var hovered = false { didSet { updateAppearance() } }
    private var pressed = false { didSet { updateAppearance() } }
    private var tracking: NSTrackingArea?

    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let badge = BadgeView(frame: .zero)

    override var wantsUpdateLayer: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.masksToBounds = true

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyDown
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = .systemFont(ofSize: 10.5, weight: .regular)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.lineBreakMode = .byTruncatingTail
        subtitleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let textStack = NSStackView(views: [titleLabel, subtitleLabel])
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.orientation = .vertical
        textStack.alignment = .leading
        textStack.spacing = 1.5
        textStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        addSubview(iconView)
        addSubview(textStack)
        addSubview(badge)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 46),
            iconView.widthAnchor.constraint(equalToConstant: 16),
            iconView.heightAnchor.constraint(equalToConstant: 16),
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            badge.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            badge.centerYAnchor.constraint(equalTo: centerYAnchor),
            textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 9),
            textStack.trailingAnchor.constraint(equalTo: badge.leadingAnchor, constant: -8),
            textStack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(id: String, title: String, subtitle: String, badgeText: String?, isVirtual: Bool, active: Bool) {
        backendID = id
        isActiveBackend = active
        isPending = false

        titleLabel.stringValue = title
        titleLabel.font = .systemFont(ofSize: 12.5, weight: active ? .semibold : .medium)
        subtitleLabel.stringValue = subtitle

        if let b = badgeText, !b.isEmpty {
            badge.isHidden = false
            badge.configure(text: b, virtual: isVirtual)
        } else {
            badge.isHidden = true
        }

        updateAppearance()
        setAccessibilityLabel(title)
        setAccessibilityRole(.radioButton)
        setAccessibilityValue(active ? 1 : 0)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        tracking = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        if let t = tracking { addTrackingArea(t) }
    }

    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false; pressed = false }
    override func mouseDown(with event: NSEvent) { pressed = true }
    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        pressed = false
        if inside && isEnabled {
            sendAction(action, to: target)
        }
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            let accent = NSColor.controlAccentColor
            if isActiveBackend {
                layer?.backgroundColor = accent.withAlphaComponent(pressed ? 0.22 : (hovered ? 0.18 : 0.13)).cgColor
                layer?.borderWidth = 1
                layer?.borderColor = accent.withAlphaComponent(0.38).cgColor
                titleLabel.textColor = .labelColor
                subtitleLabel.textColor = .secondaryLabelColor
                iconView.image = makeSymbolImage("checkmark.circle.fill", pointSize: 15, weight: .medium)
                iconView.contentTintColor = accent
            } else {
                let bgAlpha: CGFloat = pressed ? 0.11 : (hovered ? 0.06 : (isPending ? 0.05 : 0.0))
                layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(bgAlpha).cgColor
                layer?.borderWidth = isPending ? 1 : 0
                layer?.borderColor = accent.withAlphaComponent(0.30).cgColor
                titleLabel.textColor = .labelColor
                subtitleLabel.textColor = .secondaryLabelColor
                iconView.image = makeSymbolImage(isPending ? "circle.dotted" : "circle", pointSize: 15, weight: .medium)
                iconView.contentTintColor = isPending ? accent : .tertiaryLabelColor
            }
        }
    }

    override func updateLayer() { updateAppearance() }
}

final class PillActionButton: NSControl {
    enum Style {
        case subtle
        case ghost
        case destructiveGhost
        case caption
    }

    private let style: Style
    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private var hovered = false { didSet { updateAppearance() } }
    private var pressed = false { didSet { updateAppearance() } }
    private var tracking: NSTrackingArea?
    private var symbolName: String
    private var smallSymbol: Bool
    private var customTint: NSColor?

    override var wantsUpdateLayer: Bool { true }
    override var isEnabled: Bool { didSet { updateAppearance() } }

    init(
        title: String,
        symbol: String,
        style: Style = .subtle,
        height: CGFloat = 30,
        smallSymbol: Bool = false,
        horizontalPadding: CGFloat = 8,
        centered: Bool = true
    ) {
        self.style = style
        self.symbolName = symbol
        self.smallSymbol = smallSymbol
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.cornerRadius = (style == .caption || style == .destructiveGhost) ? 5 : 7

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyDown
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.stringValue = title
        titleLabel.font = (style == .caption)
            ? .monospacedSystemFont(ofSize: 10.5, weight: .regular)
            : .systemFont(ofSize: 11.5, weight: .medium)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let stack = NSStackView(views: [iconView, titleLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = (style == .caption) ? 5 : 4.5
        addSubview(stack)

        let iconBox: CGFloat = (style == .caption) ? 12 : 13
        var constraints: [NSLayoutConstraint] = [
            heightAnchor.constraint(equalToConstant: height),
            iconView.widthAnchor.constraint(equalToConstant: iconBox),
            iconView.heightAnchor.constraint(equalToConstant: iconBox),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ]
        if centered {
            constraints.append(contentsOf: [
                stack.centerXAnchor.constraint(equalTo: centerXAnchor),
                stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: horizontalPadding),
                stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -horizontalPadding),
            ])
        } else {
            constraints.append(contentsOf: [
                stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: horizontalPadding),
                stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -horizontalPadding),
            ])
        }
        NSLayoutConstraint.activate(constraints)
        updateAppearance()
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
    }
    required init?(coder: NSCoder) { fatalError() }

    func setTitle(_ title: String, symbol: String? = nil, tint: NSColor? = nil) {
        titleLabel.stringValue = title
        if let s = symbol { symbolName = s }
        customTint = tint
        invalidateIntrinsicContentSize()
        updateAppearance()
        setAccessibilityLabel(title)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        tracking = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        if let t = tracking { addTrackingArea(t) }
    }

    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false; pressed = false }
    override func mouseDown(with event: NSEvent) {
        if isEnabled { pressed = true }
    }
    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        pressed = false
        if inside && isEnabled {
            sendAction(action, to: target)
        }
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            let fgBase: NSColor
            if let ct = customTint {
                fgBase = ct
            } else {
                switch style {
                case .destructiveGhost:
                    fgBase = hovered ? .systemRed : .secondaryLabelColor
                case .caption:
                    fgBase = hovered ? .labelColor : .secondaryLabelColor
                default:
                    fgBase = .labelColor
                }
            }
            let bg: NSColor
            if !isEnabled {
                bg = (style == .subtle) ? NSColor.labelColor.withAlphaComponent(0.03) : .clear
            } else {
                switch style {
                case .subtle:
                    bg = NSColor.labelColor.withAlphaComponent(pressed ? 0.14 : (hovered ? 0.095 : 0.05))
                case .ghost, .caption:
                    bg = NSColor.labelColor.withAlphaComponent(pressed ? 0.12 : (hovered ? 0.065 : 0.0))
                case .destructiveGhost:
                    bg = hovered ? NSColor.systemRed.withAlphaComponent(pressed ? 0.18 : 0.11) : .clear
                }
            }
            layer?.backgroundColor = bg.cgColor
            let alpha: CGFloat = isEnabled ? 1.0 : 0.35
            titleLabel.textColor = fgBase.withAlphaComponent(alpha)
            let ptSize: CGFloat = (style == .caption) ? 10.5 : 11
            if let img = makeSymbolImage(symbolName, pointSize: ptSize, weight: .medium, small: smallSymbol) {
                iconView.image = img
                iconView.contentTintColor = fgBase.withAlphaComponent(alpha)
            }
        }
    }

    override func updateLayer() { updateAppearance() }
}

final class FakeLLMStatusBar: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    let panelWidth: CGFloat = 356
    let pad: CGFloat = 14
    let maxVisibleRows = 7

    var item: NSStatusItem!
    var controllerPanel: NSPopover!
    var panelView: FakeLLMPanelView!
    var rootStack: NSStackView!
    var statusPill: StatusPillView!
    var detailLabel: NSTextField!
    var backendsHost: FlippedView!
    var backendsStack: NSStackView!
    var backendsScroll: NSScrollView!
    var scrollContent: FlippedView!

    var startBtn: PillActionButton!
    var stopBtn: PillActionButton!
    var restartBtn: PillActionButton!
    var reloadBtn: PillActionButton!
    var copyBtn: PillActionButton!

    var backendRows: [BackendRowView] = []
    var backendsStackBottomConstraint: NSLayoutConstraint?
    var backendsScrollBottomConstraint: NSLayoutConstraint?
    var scrollHeightConstraint: NSLayoutConstraint?
    var backend: Process?
    var commands: Pipe?
    var buffer = Data()
    var configPath = ""
    var configDir = ""
    var baseURL = "http://127.0.0.1:8787"
    var renderedKey = ""
    var lockFD: Int32 = -1
    var copyResetWork: DispatchWorkItem?

    func sendJSON(_ obj: [String: Any]) {
        guard backend?.isRunning == true,
              var data = try? JSONSerialization.data(withJSONObject: obj) else { return }
        data.append(0x0a)
        try? commands?.fileHandleForWriting.write(contentsOf: data)
    }

    func sendAction(_ action: String) { sendJSON(["action": action]) }

    @objc func startService(_ sender: Any?) { sendAction("start") }
    @objc func stopService(_ sender: Any?) { sendAction("stop") }
    @objc func restartService(_ sender: Any?) { sendAction("restart") }
    @objc func reloadConfig(_ sender: Any?) { sendAction("reload") }
    @objc func openConsole(_ sender: Any?) {
        controllerPanel.performClose(nil)
        if let url = URL(string: baseURL + "/__fake/ui") {
            NSWorkspace.shared.open(url)
        }
    }
    @objc func openConfigDir(_ sender: Any?) {
        controllerPanel.performClose(nil)
        NSWorkspace.shared.open(URL(fileURLWithPath: configDir, isDirectory: true))
    }
    @objc func copyEndpointURL(_ sender: Any?) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(baseURL, forType: .string)
        copyBtn.setTitle("已复制地址", symbol: "checkmark", tint: .systemGreen)
        copyResetWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.copyBtn.setTitle(self.shortEndpoint(), symbol: "doc.on.doc", tint: nil)
        }
        copyResetWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
    }
    @objc func switchBackend(_ sender: BackendRowView) {
        if sender.isActiveBackend { return }
        for row in backendRows {
            row.isPending = (row.backendID == sender.backendID)
        }
        sendJSON(["action": "switch", "backend_id": sender.backendID])
    }
    @objc func quit(_ sender: Any?) { NSApp.terminate(nil) }

    func shortEndpoint() -> String {
        if let u = URL(string: baseURL), let host = u.host {
            if let p = u.port { return "\(host):\(p)" }
            return host
        }
        return baseURL
    }

    func updatePanelState() {
        item.button?.setAccessibilityValue(controllerPanel.isShown ? "已展开" : "已收起")
    }
    func popoverDidShow(_ notification: Notification) { updatePanelState() }
    func popoverDidClose(_ notification: Notification) { updatePanelState() }

    @objc func toggleMenu(_ sender: Any?) {
        if controllerPanel.isShown { controllerPanel.performClose(nil); return }
        guard let button = item.button else { return }
        sendAction("refresh")
        controllerPanel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        controllerPanel.contentViewController?.view.window?.makeKey()
        controllerPanel.contentViewController?.view.window?.makeFirstResponder(panelView)
    }

    func makeSectionHeader(_ text: String) -> NSTextField {
        let lbl = NSTextField(labelWithString: text)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.font = .systemFont(ofSize: 10.5, weight: .semibold)
        lbl.textColor = .tertiaryLabelColor
        lbl.heightAnchor.constraint(equalToConstant: 15).isActive = true
        return lbl
    }

    func backendSubtitle(_ b: [String: Any]) -> (subtitle: String, badge: String?, isVirtual: Bool) {
        let kind = (b["kind"] as? String ?? "virtual").lowercased()
        let isVirtual = (kind == "virtual")
        let tool = b["tool"] as? String ?? ""
        let model = b["model"] as? String ?? ""
        let effort = b["effort"] as? String ?? ""
        let notes = b["notes"] as? String ?? ""
        if isVirtual {
            let sub = notes.isEmpty ? "离线规则仿真 · 零额度" : notes
            return (sub, "无 AI", true)
        }
        var parts: [String] = []
        if !tool.isEmpty && tool != "generic" { parts.append(tool) }
        if !model.isEmpty { parts.append(model) }
        let sub = parts.isEmpty ? (notes.isEmpty ? "外部驱动" : notes) : parts.joined(separator: " · ")
        let badge = (!effort.isEmpty && effort != "inherit") ? effort.uppercased() : nil
        return (sub, badge, false)
    }

    func populateBackendsStack(in stack: NSStackView, backends: [[String: Any]]) {
        for v in stack.arrangedSubviews {
            stack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        backendRows.removeAll()

        let externals = backends.filter { ($0["kind"] as? String ?? "virtual").lowercased() != "virtual" }
        let virtuals = backends.filter { ($0["kind"] as? String ?? "virtual").lowercased() == "virtual" }

        func addFullWidth(_ view: NSView, afterSpacing: CGFloat = 0) {
            stack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            if afterSpacing > 0 {
                stack.setCustomSpacing(afterSpacing, after: view)
            }
        }

        if backends.isEmpty {
            let empty = NSTextField(labelWithString: "暂无可用后端")
            empty.translatesAutoresizingMaskIntoConstraints = false
            empty.font = .systemFont(ofSize: 12)
            empty.textColor = .secondaryLabelColor
            addFullWidth(empty)
            return
        }

        if !externals.isEmpty {
            addFullWidth(makeSectionHeader("外部 AI 驱动"), afterSpacing: 5)
            for (idx, b) in externals.enumerated() {
                let id = b["id"] as? String ?? ""
                let lbl = b["label"] as? String ?? id
                let active = b["active"] as? Bool ?? false
                let meta = backendSubtitle(b)
                let row = BackendRowView(frame: .zero)
                row.configure(id: id, title: lbl, subtitle: meta.subtitle, badgeText: meta.badge, isVirtual: meta.isVirtual, active: active)
                row.target = self
                row.action = #selector(switchBackend(_:))
                addFullWidth(row, afterSpacing: (idx + 1 < externals.count) ? 4 : 0)
                backendRows.append(row)
            }
        }

        if !externals.isEmpty && !virtuals.isEmpty {
            let sepWrap = FlippedView()
            sepWrap.translatesAutoresizingMaskIntoConstraints = false
            let sep = HairlineDivider(frame: .zero)
            sepWrap.addSubview(sep)
            NSLayoutConstraint.activate([
                sepWrap.heightAnchor.constraint(equalToConstant: 21),
                sep.leadingAnchor.constraint(equalTo: sepWrap.leadingAnchor),
                sep.trailingAnchor.constraint(equalTo: sepWrap.trailingAnchor),
                sep.centerYAnchor.constraint(equalTo: sepWrap.centerYAnchor),
            ])
            addFullWidth(sepWrap)
        }

        if !virtuals.isEmpty {
            addFullWidth(makeSectionHeader("纯模拟（无 AI）"), afterSpacing: 5)
            for (idx, b) in virtuals.enumerated() {
                let id = b["id"] as? String ?? ""
                let lbl = b["label"] as? String ?? id
                let active = b["active"] as? Bool ?? false
                let meta = backendSubtitle(b)
                let row = BackendRowView(frame: .zero)
                row.configure(id: id, title: lbl, subtitle: meta.subtitle, badgeText: meta.badge, isVirtual: meta.isVirtual, active: active)
                row.target = self
                row.action = #selector(switchBackend(_:))
                addFullWidth(row, afterSpacing: (idx + 1 < virtuals.count) ? 4 : 0)
                backendRows.append(row)
            }
        }
    }

    func resizePopoverToFit() {
        if panelView.superview == nil {
            panelView.setFrameSize(NSSize(width: panelWidth, height: max(200, panelView.frame.height)))
        }
        rootStack.layoutSubtreeIfNeeded()
        let fittedH = ceil(rootStack.fittingSize.height) + pad * 2
        let target = NSSize(width: panelWidth, height: max(180, fittedH))
        if panelView.superview == nil {
            panelView.setFrameSize(target)
        }
        if abs(controllerPanel.contentSize.width - target.width) > 0.5 ||
           abs(controllerPanel.contentSize.height - target.height) > 0.5 {
            controllerPanel.contentSize = target
        }
    }

    func layoutPanel(backends: [[String: Any]]) {
        let key = backends.map { b in
            let id = b["id"] as? String ?? ""
            let label = b["label"] as? String ?? id
            let kind = b["kind"] as? String ?? "virtual"
            let model = b["model"] as? String ?? ""
            let effort = b["effort"] as? String ?? ""
            let notes = b["notes"] as? String ?? ""
            let active = (b["active"] as? Bool ?? false) ? "1" : "0"
            return "\(id):\(label):\(kind):\(model):\(effort):\(notes):\(active)"
        }.joined(separator: "|")

        if key != renderedKey {
            renderedKey = key
            let useScroll = backends.count > maxVisibleRows
            if useScroll {
                backendsStack.isHidden = true
                backendsScroll.isHidden = false
                let innerW = panelWidth - pad * 2
                let targetStack = NSStackView()
                targetStack.translatesAutoresizingMaskIntoConstraints = false
                targetStack.orientation = .vertical
                targetStack.alignment = .leading
                targetStack.spacing = 0
                for sub in scrollContent.subviews { sub.removeFromSuperview() }
                scrollContent.addSubview(targetStack)
                NSLayoutConstraint.activate([
                    targetStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor),
                    targetStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor),
                    targetStack.topAnchor.constraint(equalTo: scrollContent.topAnchor),
                    targetStack.bottomAnchor.constraint(equalTo: scrollContent.bottomAnchor),
                    targetStack.widthAnchor.constraint(equalToConstant: innerW),
                ])
                populateBackendsStack(in: targetStack, backends: backends)
                scrollContent.layoutSubtreeIfNeeded()
                let contentH = ceil(targetStack.fittingSize.height)
                scrollContent.frame = NSRect(x: 0, y: 0, width: innerW, height: contentH)
                scrollHeightConstraint?.constant = min(contentH, CGFloat(maxVisibleRows) * 50 + 42)
                backendsStackBottomConstraint?.isActive = false
                backendsScrollBottomConstraint?.isActive = true
                scrollHeightConstraint?.isActive = true
            } else {
                backendsScroll.isHidden = true
                backendsStack.isHidden = false
                populateBackendsStack(in: backendsStack, backends: backends)
                scrollHeightConstraint?.isActive = false
                backendsScrollBottomConstraint?.isActive = false
                backendsStackBottomConstraint?.isActive = true
            }
        }
        resizePopoverToFit()
    }

    func showStatus(_ status: [String: Any]) {
        let state = status["state"] as? String ?? "stopped"
        let lbl = status["label"] as? String ?? "控制器异常"
        let detail = status["detail"] as? String ?? ""
        if let u = status["base_url"] as? String, !u.isEmpty {
            baseURL = u
            if copyResetWork == nil {
                copyBtn.setTitle(shortEndpoint(), symbol: "doc.on.doc", tint: nil)
            }
        }
        statusPill.update(state: state, text: lbl)
        detailLabel.stringValue = detail
        startBtn.isEnabled = status["can_start"] as? Bool ?? false
        stopBtn.isEnabled = status["can_stop"] as? Bool ?? false
        restartBtn.isEnabled = true
        reloadBtn.isEnabled = (state == "running")
        item.button?.toolTip = "FakeLLM — " + lbl + (detail.isEmpty ? "" : "\n" + detail)
        let backends = status["backends"] as? [[String: Any]] ?? []
        layoutPanel(backends: backends)
    }

    func consume(_ data: Data) {
        buffer.append(data)
        guard buffer.count <= 131072 else { backend?.terminate(); buffer.removeAll(); return }
        while let end = buffer.firstIndex(of: 0x0a) {
            let line = Data(buffer[..<end])
            buffer.removeSubrange(...end)
            if let status = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
               status["type"] as? String == "status",
               backend?.isRunning == true {
                showStatus(status)
            }
        }
    }

    func buildPanel() {
        panelView = FakeLLMPanelView(frame: NSRect(x: 0, y: 0, width: panelWidth, height: 360))
        panelView.translatesAutoresizingMaskIntoConstraints = true
        panelView.autoresizingMask = [.width, .height]
        let content = NSViewController()
        content.view = panelView

        rootStack = NSStackView()
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        rootStack.orientation = .vertical
        rootStack.alignment = .leading
        rootStack.spacing = 0
        panelView.addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: panelView.topAnchor, constant: pad),
            rootStack.bottomAnchor.constraint(equalTo: panelView.bottomAnchor, constant: -pad),
            rootStack.leadingAnchor.constraint(equalTo: panelView.leadingAnchor, constant: pad),
            rootStack.trailingAnchor.constraint(equalTo: panelView.trailingAnchor, constant: -pad),
        ])

        func appendFull(_ view: NSView, after: CGFloat = 0) {
            rootStack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: rootStack.widthAnchor).isActive = true
            if after > 0 {
                rootStack.setCustomSpacing(after, after: view)
            }
        }

        // Header top row: logo + title | status pill
        let logoView = NSImageView()
        logoView.translatesAutoresizingMaskIntoConstraints = false
        logoView.image = menuIcon(size: 17)
        logoView.contentTintColor = .labelColor
        logoView.widthAnchor.constraint(equalToConstant: 17).isActive = true
        logoView.heightAnchor.constraint(equalToConstant: 17).isActive = true

        let title = NSTextField(labelWithString: "FakeLLM")
        title.translatesAutoresizingMaskIntoConstraints = false
        title.font = .systemFont(ofSize: 14.5, weight: .semibold)
        title.textColor = .labelColor

        let brandStack = NSStackView(views: [logoView, title])
        brandStack.translatesAutoresizingMaskIntoConstraints = false
        brandStack.orientation = .horizontal
        brandStack.alignment = .centerY
        brandStack.spacing = 7

        statusPill = StatusPillView(frame: .zero)
        statusPill.update(state: "stopped", text: "检查中")

        let headerSpacer = NSView()
        headerSpacer.translatesAutoresizingMaskIntoConstraints = false
        headerSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let headerRow = NSStackView(views: [brandStack, headerSpacer, statusPill])
        headerRow.translatesAutoresizingMaskIntoConstraints = false
        headerRow.orientation = .horizontal
        headerRow.alignment = .centerY
        headerRow.spacing = 8
        headerRow.heightAnchor.constraint(equalToConstant: 22).isActive = true
        appendFull(headerRow, after: 6)

        detailLabel = NSTextField(labelWithString: "")
        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.font = .systemFont(ofSize: 11.5)
        detailLabel.textColor = .secondaryLabelColor
        detailLabel.lineBreakMode = .byTruncatingTail
        detailLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        appendFull(detailLabel, after: 10)

        appendFull(HairlineDivider(frame: .zero), after: 10)

        // Backends container (direct stack for <=7 rows, scrollable beyond 7)
        backendsHost = FlippedView()
        backendsHost.translatesAutoresizingMaskIntoConstraints = false

        backendsStack = NSStackView()
        backendsStack.translatesAutoresizingMaskIntoConstraints = false
        backendsStack.orientation = .vertical
        backendsStack.alignment = .leading
        backendsStack.spacing = 0
        backendsHost.addSubview(backendsStack)

        scrollContent = FlippedView(frame: .zero)
        backendsScroll = NSScrollView(frame: .zero)
        backendsScroll.translatesAutoresizingMaskIntoConstraints = false
        backendsScroll.drawsBackground = false
        backendsScroll.hasHorizontalScroller = false
        backendsScroll.hasVerticalScroller = true
        backendsScroll.autohidesScrollers = true
        backendsScroll.borderType = .noBorder
        backendsScroll.documentView = scrollContent
        backendsScroll.isHidden = true
        backendsHost.addSubview(backendsScroll)

        scrollHeightConstraint = backendsScroll.heightAnchor.constraint(equalToConstant: 200)
        backendsStackBottomConstraint = backendsStack.bottomAnchor.constraint(equalTo: backendsHost.bottomAnchor)
        backendsScrollBottomConstraint = backendsScroll.bottomAnchor.constraint(equalTo: backendsHost.bottomAnchor)
        NSLayoutConstraint.activate([
            backendsStack.topAnchor.constraint(equalTo: backendsHost.topAnchor),
            backendsStack.leadingAnchor.constraint(equalTo: backendsHost.leadingAnchor),
            backendsStack.trailingAnchor.constraint(equalTo: backendsHost.trailingAnchor),

            backendsScroll.topAnchor.constraint(equalTo: backendsHost.topAnchor),
            backendsScroll.leadingAnchor.constraint(equalTo: backendsHost.leadingAnchor),
            backendsScroll.trailingAnchor.constraint(equalTo: backendsHost.trailingAnchor),
        ])
        backendsStackBottomConstraint?.isActive = true
        appendFull(backendsHost, after: 12)

        appendFull(HairlineDivider(frame: .zero), after: 11)

        // Service controls bar (4 mathematically equal buttons)
        startBtn = PillActionButton(title: "启动", symbol: "play.fill", style: .subtle, height: 30, smallSymbol: true)
        startBtn.target = self; startBtn.action = #selector(startService(_:))
        stopBtn = PillActionButton(title: "停止", symbol: "stop.fill", style: .subtle, height: 30, smallSymbol: true)
        stopBtn.target = self; stopBtn.action = #selector(stopService(_:))
        restartBtn = PillActionButton(title: "重启", symbol: "arrow.clockwise", style: .subtle, height: 30)
        restartBtn.target = self; restartBtn.action = #selector(restartService(_:))
        reloadBtn = PillActionButton(title: "重载", symbol: "arrow.triangle.2.circlepath", style: .subtle, height: 30)
        reloadBtn.target = self; reloadBtn.action = #selector(reloadConfig(_:))

        let serviceBar = NSStackView(views: [startBtn, stopBtn, restartBtn, reloadBtn])
        serviceBar.translatesAutoresizingMaskIntoConstraints = false
        serviceBar.orientation = .horizontal
        serviceBar.distribution = .fillEqually
        serviceBar.alignment = .centerY
        serviceBar.spacing = 6
        serviceBar.heightAnchor.constraint(equalToConstant: 30).isActive = true
        appendFull(serviceBar, after: 10)

        appendFull(HairlineDivider(frame: .zero), after: 9)

        // Quick links row (2 mathematically equal buttons)
        let uiBtn = PillActionButton(title: "控制台", symbol: "globe", style: .ghost, height: 28)
        uiBtn.target = self; uiBtn.action = #selector(openConsole(_:))
        let cfgBtn = PillActionButton(title: "配置目录", symbol: "folder", style: .ghost, height: 28)
        cfgBtn.target = self; cfgBtn.action = #selector(openConfigDir(_:))

        let linksRow = NSStackView(views: [uiBtn, cfgBtn])
        linksRow.translatesAutoresizingMaskIntoConstraints = false
        linksRow.orientation = .horizontal
        linksRow.distribution = .fillEqually
        linksRow.alignment = .centerY
        linksRow.spacing = 6
        linksRow.heightAnchor.constraint(equalToConstant: 28).isActive = true
        appendFull(linksRow, after: 9)

        appendFull(HairlineDivider(frame: .zero), after: 8)

        // Footer utility row: copy URL flush-left | quit flush-right
        copyBtn = PillActionButton(
            title: shortEndpoint(),
            symbol: "doc.on.doc",
            style: .caption,
            height: 24,
            horizontalPadding: 2,
            centered: false
        )
        copyBtn.target = self; copyBtn.action = #selector(copyEndpointURL(_:))
        copyBtn.toolTip = "点击复制服务地址"

        let quitBtn = PillActionButton(
            title: "退出图标",
            symbol: "power",
            style: .destructiveGhost,
            height: 24,
            horizontalPadding: 2,
            centered: false
        )
        quitBtn.target = self; quitBtn.action = #selector(quit(_:))
        quitBtn.toolTip = "仅退出状态栏图标，后台服务继续运行"

        let footSpacer = NSView()
        footSpacer.translatesAutoresizingMaskIntoConstraints = false
        footSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let footerRow = NSStackView(views: [copyBtn, footSpacer, quitBtn])
        footerRow.translatesAutoresizingMaskIntoConstraints = false
        footerRow.orientation = .horizontal
        footerRow.alignment = .centerY
        footerRow.spacing = 8
        footerRow.heightAnchor.constraint(equalToConstant: 24).isActive = true
        appendFull(footerRow)

        controllerPanel = NSPopover()
        controllerPanel.delegate = self
        controllerPanel.behavior = .transient
        controllerPanel.animates = true
        controllerPanel.contentViewController = content
        controllerPanel.contentSize = panelView.frame.size
        panelView.popover = controllerPanel
        layoutPanel(backends: [])
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let bundle = Bundle.main
        guard let cfg = bundle.object(forInfoDictionaryKey: "FakeLLMConfigPath") as? String, !cfg.isEmpty,
              let runtime = bundle.object(forInfoDictionaryKey: "FakeLLMRuntimePath") as? String, !runtime.isEmpty else {
            NSApp.terminate(nil); return
        }
        configPath = cfg
        configDir = URL(fileURLWithPath: cfg).deletingLastPathComponent().path
        try? FileManager.default.createDirectory(atPath: configDir, withIntermediateDirectories: true)
        let lockPath = URL(fileURLWithPath: configDir).appendingPathComponent("menubar.lock").path
        lockFD = open(lockPath, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard lockFD >= 0, flock(lockFD, LOCK_EX | LOCK_NB) == 0 else { NSApp.terminate(nil); return }

        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = "FakeLLM.MenuBarController"
        item.isVisible = true
        item.button?.image = menuIcon(size: 18)
        item.button?.setAccessibilityLabel("FakeLLM 服务控制")
        buildPanel()
        updatePanelState()
        item.button?.target = self
        item.button?.action = #selector(toggleMenu(_:))
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])

        let mainMenu = NSMenu(), appMenu = NSMenu()
        let rootItem = NSMenuItem(title: "FakeLLM Control", action: nil, keyEquivalent: "")
        rootItem.submenu = appMenu
        mainMenu.addItem(rootItem)
        let q = NSMenuItem(title: "退出图标（服务继续运行）", action: #selector(quit(_:)), keyEquivalent: "q")
        q.target = self
        appMenu.addItem(q)
        NSApp.mainMenu = mainMenu

        let process = Process(), input = Pipe(), output = Pipe()
        backend = process; commands = input
        process.executableURL = URL(fileURLWithPath: runtime)
        process.arguments = [bundle.resourceURL!.appendingPathComponent("darwin-main.mjs").path, configPath]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        output.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil; return }
            DispatchQueue.main.async { self?.consume(data) }
        }
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                self?.showStatus([
                    "state": "error",
                    "label": "控制器已退出",
                    "detail": "请重新打开 FakeLLM Control；后台服务不受影响",
                    "can_start": false,
                    "can_stop": false,
                    "backends": []
                ])
            }
        }
        do { try process.run() }
        catch {
            showStatus([
                "state": "error",
                "label": "无法启动控制器",
                "detail": "请检查 Bun 运行时路径",
                "can_start": false,
                "can_stop": false,
                "backends": []
            ])
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        item?.isVisible = true
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        copyResetWork?.cancel()
        if backend?.isRunning == true { backend?.terminate() }
        if lockFD >= 0 { Darwin.close(lockFD) }
    }
}

let arguments = CommandLine.arguments
if arguments.count == 2 {
    switch arguments[1] {
    case "--register-app":
        exit(LSRegisterURL(Bundle.main.bundleURL as CFURL, true) == noErr ? 0 : 1)
    case "--quit-existing":
        for running in NSRunningApplication.runningApplications(withBundleIdentifier: "dev.femacs.fakellm.menubar") {
            running.terminate()
            for _ in 0..<80 {
                if kill(running.processIdentifier, 0) != 0 { break }
                Thread.sleep(forTimeInterval: 0.05)
            }
        }
        exit(0)
    default:
        exit(2)
    }
}
guard arguments.count == 1 else { exit(2) }
signal(SIGPIPE, SIG_IGN)
let app = NSApplication.shared
let delegate = FakeLLMStatusBar()
app.delegate = delegate
app.run()
