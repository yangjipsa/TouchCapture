import AppKit

/// 캡처 이미지를 보여 주고 그 위에 펜·형광펜·사각형·화살표를 그리는 뷰.
final class CanvasView: NSView {
    let image: CGImage
    /// 이미지의 포인트 크기(레티나면 픽셀의 1/2). 표시 좌표의 기준.
    let imageSize: CGSize

    var tool: Tool = .pen
    var color: NSColor = .systemRed
    var lineWidth: CGFloat = 4

    private(set) var annotations: [Annotation] = []
    private var redoStack: [Annotation] = []
    private var current: Annotation?

    /// 표시가 하나 끝날 때마다(그리기·실행 취소·다시 실행) 호출된다.
    var onChange: (() -> Void)?

    init(image: CGImage, pointSize: CGSize) {
        self.image = image
        self.imageSize = pointSize
        super.init(frame: CGRect(origin: .zero, size: pointSize))
    }

    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// 뷰 안에서 이미지가 그려지는 영역(비율 유지, 확대는 하지 않음).
    var imageRect: CGRect {
        let s = min(1, bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * s, h = imageSize.height * s
        return CGRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h)
    }

    override func resetCursorRects() {
        addCursorRect(imageRect, cursor: .crosshair)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        let r = imageRect
        ctx.saveGState()
        ctx.clip(to: r)
        ctx.translateBy(x: r.minX, y: r.minY)
        ctx.scaleBy(x: r.width / imageSize.width, y: r.height / imageSize.height)
        drawContent(in: ctx)
        ctx.restoreGState()
    }

    /// 이미지 포인트 좌표계에서 원본 + 모든 표시를 그린다. 화면과 내보내기가 같이 쓴다.
    private func drawContent(in ctx: CGContext) {
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(origin: .zero, size: imageSize))
        for a in annotations { a.draw(in: ctx) }
        current?.draw(in: ctx)
    }

    /// 원본 픽셀 해상도로 합성한 결과.
    func renderImage() -> CGImage? {
        guard let ctx = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.scaleBy(x: CGFloat(image.width) / imageSize.width, y: CGFloat(image.height) / imageSize.height)
        drawContent(in: ctx)
        return ctx.makeImage()
    }

    // MARK: 마우스

    private func imagePoint(_ event: NSEvent) -> CGPoint {
        let p = convert(event.locationInWindow, from: nil)
        let r = imageRect
        let x = (p.x - r.minX) * imageSize.width / r.width
        let y = (p.y - r.minY) * imageSize.height / r.height
        return CGPoint(x: min(max(x, 0), imageSize.width), y: min(max(y, 0), imageSize.height))
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        current = Annotation(tool: tool, color: color, width: lineWidth, points: [imagePoint(event)])
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard var a = current else { return }
        let p = imagePoint(event)
        switch a.tool {
        case .pen, .highlighter:
            var p = p
            // ⇧ 를 누르면 시작점 기준 수평·수직 직선
            if event.modifierFlags.contains(.shift), let s = a.points.first {
                p = abs(p.x - s.x) > abs(p.y - s.y) ? CGPoint(x: p.x, y: s.y) : CGPoint(x: s.x, y: p.y)
                a.points = [s, p]
            } else if let last = a.points.last, hypot(p.x - last.x, p.y - last.y) >= 1 {
                a.points.append(p)
            }
        case .rect, .arrow:
            a.points = [a.points[0], p]
        }
        current = a
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard let a = current else { return }
        current = nil
        // 사각형·화살표를 클릭만 하고 끝낸 경우는 버린다
        if (a.tool == .rect || a.tool == .arrow) && a.points.count < 2 {
            needsDisplay = true
            return
        }
        add(a)
    }

    func add(_ a: Annotation) {
        annotations.append(a)
        redoStack.removeAll()
        needsDisplay = true
        onChange?()
    }

    func undo() {
        guard let a = annotations.popLast() else { NSSound.beep(); return }
        redoStack.append(a)
        needsDisplay = true
        onChange?()
    }

    func redo() {
        guard let a = redoStack.popLast() else { NSSound.beep(); return }
        annotations.append(a)
        needsDisplay = true
        onChange?()
    }
}
