import AppKit
import UniformTypeIdentifiers

/// 캡처 한 장을 편집하는 창. 표시가 바뀔 때마다 결과를 클립보드에 자동으로 넣는다.
final class EditorWindowController: NSWindowController, NSWindowDelegate {
    let canvas: CanvasView
    private let toolControl = NSSegmentedControl()
    private let colorControl = NSSegmentedControl()
    private let widthControl = NSSegmentedControl()
    private let statusLabel = NSTextField(labelWithString: "")
    private let createdAt = Date()

    /// 창이 닫히면 호출(앱이 참조를 놓도록).
    var onClose: ((EditorWindowController) -> Void)?

    static let colors: [(String, NSColor)] = [
        ("빨강", NSColor(srgbRed: 0.96, green: 0.20, blue: 0.20, alpha: 1)),
        ("노랑", NSColor(srgbRed: 1.00, green: 0.84, blue: 0.00, alpha: 1)),
        ("초록", NSColor(srgbRed: 0.20, green: 0.78, blue: 0.35, alpha: 1)),
        ("하늘", NSColor(srgbRed: 0.38, green: 0.81, blue: 1.00, alpha: 1)),
        ("검정", NSColor(srgbRed: 0.10, green: 0.10, blue: 0.10, alpha: 1)),
        ("흰색", NSColor(srgbRed: 1.00, green: 1.00, blue: 1.00, alpha: 1)),
    ]
    static let widths: [(String, CGFloat)] = [("얇게", 2), ("보통", 4), ("굵게", 8)]

    init(image: CGImage, pointSize: CGSize) {
        canvas = CanvasView(image: image, pointSize: pointSize)

        let toolbarHeight: CGFloat = 44
        let screen = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let s = min(1, screen.width * 0.9 / pointSize.width, (screen.height * 0.9 - toolbarHeight) / pointSize.height)
        let contentSize = CGSize(width: max(700, pointSize.width * s),
                                 height: max(200, pointSize.height * s) + toolbarHeight)

        let window = EditorWindow(
            contentRect: CGRect(origin: .zero, size: contentSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false)
        window.title = "TouchCapture"
        window.isReleasedWhenClosed = false
        window.contentMinSize = CGSize(width: 700, height: 200)
        super.init(window: window)
        window.delegate = self

        buildUI(toolbarHeight: toolbarHeight)
        canvas.onChange = { [weak self] in self?.copyToClipboard() }
        window.center()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func buildUI(toolbarHeight: CGFloat) {
        guard let content = window?.contentView else { return }

        toolControl.segmentCount = Tool.allCases.count
        let symbols = ["pencil.tip", "highlighter", "rectangle", "arrow.up.right"]
        for t in Tool.allCases {
            toolControl.setImage(NSImage(systemSymbolName: symbols[t.rawValue], accessibilityDescription: t.title), forSegment: t.rawValue)
            toolControl.setToolTip("\(t.title) (\(t.rawValue + 1))", forSegment: t.rawValue)
            toolControl.setWidth(36, forSegment: t.rawValue)
        }
        toolControl.trackingMode = .selectOne
        toolControl.selectedSegment = 0
        toolControl.target = self
        toolControl.action = #selector(toolChanged)

        colorControl.segmentCount = Self.colors.count
        for (i, (name, c)) in Self.colors.enumerated() {
            colorControl.setImage(Self.swatch(c), forSegment: i)
            colorControl.setToolTip(name, forSegment: i)
            colorControl.setWidth(28, forSegment: i)
        }
        colorControl.trackingMode = .selectOne
        colorControl.selectedSegment = 0
        colorControl.target = self
        colorControl.action = #selector(colorChanged)

        widthControl.segmentCount = Self.widths.count
        for (i, (name, _)) in Self.widths.enumerated() { widthControl.setLabel(name, forSegment: i) }
        widthControl.trackingMode = .selectOne
        widthControl.selectedSegment = 1
        widthControl.target = self
        widthControl.action = #selector(widthChanged)

        let undoButton = NSButton(image: NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: "실행 취소")!,
                                  target: self, action: #selector(undoMark(_:)))
        undoButton.toolTip = "실행 취소 (⌘Z)"
        let copyButton = NSButton(title: "복사", target: self, action: #selector(copy(_:)))
        copyButton.toolTip = "클립보드에 복사 (⌘C, 그릴 때마다 자동 복사됨)"
        let saveButton = NSButton(title: "저장", target: self, action: #selector(saveDocument(_:)))
        saveButton.toolTip = "PNG 파일로 저장 (⌘S)"

        statusLabel.textColor = .secondaryLabelColor
        statusLabel.font = .systemFont(ofSize: 12)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let bar = NSStackView(views: [toolControl, colorControl, widthControl, undoButton, spacer, statusLabel, copyButton, saveButton])
        bar.orientation = .horizontal
        bar.spacing = 10
        bar.edgeInsets = NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        bar.setCustomSpacing(16, after: widthControl)

        for v in [bar, canvas] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(v)
        }
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: content.topAnchor),
            bar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: toolbarHeight),
            canvas.topAnchor.constraint(equalTo: bar.bottomAnchor),
            canvas.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            canvas.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
    }

    private static func swatch(_ c: NSColor) -> NSImage {
        NSImage(size: CGSize(width: 14, height: 14), flipped: false) { r in
            let p = NSBezierPath(ovalIn: r.insetBy(dx: 1, dy: 1))
            c.setFill(); p.fill()
            NSColor.gray.setStroke(); p.lineWidth = 1; p.stroke()
            return true
        }
    }

    func show() {
        showWindow(nil)
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(canvas)
        copyToClipboard()
    }

    // MARK: 도구 선택

    @objc private func toolChanged() { selectTool(Tool(rawValue: toolControl.selectedSegment) ?? .pen) }
    @objc private func colorChanged() { canvas.color = Self.colors[colorControl.selectedSegment].1 }
    @objc private func widthChanged() { canvas.lineWidth = Self.widths[widthControl.selectedSegment].1 }

    func selectTool(_ t: Tool) {
        canvas.tool = t
        toolControl.selectedSegment = t.rawValue
        // 형광펜은 노랑이 기본
        if t == .highlighter && colorControl.selectedSegment == 0 {
            colorControl.selectedSegment = 1
            colorChanged()
        }
    }

    // MARK: 명령 (메뉴 단축키도 응답 체인을 따라 여기로 온다)
    // undo:/redo: 는 NSWindow 가 먼저 가로채므로 이름을 따로 쓴다

    @objc func undoMark(_ sender: Any?) { canvas.undo() }
    @objc func redoMark(_ sender: Any?) { canvas.redo() }

    @objc func copy(_ sender: Any?) { copyToClipboard() }

    @objc func saveDocument(_ sender: Any?) {
        guard let window, let img = canvas.renderImage(), let data = Self.pngData(img) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        panel.nameFieldStringValue = "캡처 \(f.string(from: createdAt)).png"
        panel.directoryURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
        panel.beginSheetModal(for: window) { [weak self] resp in
            guard resp == .OK, let url = panel.url else { return }
            do {
                try data.write(to: url)
                self?.setStatus("저장됨: \(url.lastPathComponent)")
            } catch {
                NSAlert(error: error).beginSheetModal(for: window)
            }
        }
    }

    override func cancelOperation(_ sender: Any?) { window?.performClose(nil) }

    /// 스냅샷 검증 때는 사용자 클립보드를 덮어쓰지 않도록 끈다.
    static var autoCopy = true

    func copyToClipboard(_ pb: NSPasteboard = .general) {
        guard pb != .general || Self.autoCopy else { return }
        guard let img = canvas.renderImage(), let png = Self.pngData(img) else { return }
        pb.clearContents()
        // PNG 와 TIFF 를 함께 넣어야 붙여넣는 앱마다 잘 받는다
        pb.setData(png, forType: .png)
        if let tiff = NSBitmapImageRep(cgImage: img).tiffRepresentation { pb.setData(tiff, forType: .tiff) }
        setStatus("클립보드에 복사됨")
    }

    private func setStatus(_ s: String) {
        statusLabel.stringValue = s
    }

    static func pngData(_ img: CGImage) -> Data? {
        NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
    }

    func windowWillClose(_ notification: Notification) {
        onClose?(self)
    }
}

/// 숫자 1~4 로 도구를 바꾸는 창.
final class EditorWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty,
           let ch = event.charactersIgnoringModifiers, let n = Int(ch), (1...Tool.allCases.count).contains(n),
           let wc = windowController as? EditorWindowController {
            wc.selectTool(Tool(rawValue: n - 1)!)
            return
        }
        super.keyDown(with: event)
    }
}
