import AppKit

/// 화면 권한 없이 확인할 수 있는 검사와 검증용 도우미.
enum SelfTest {
    /// 그리기·합성·실행 취소·클립보드(임시 보드)를 검사한다. 사용자 클립보드는 건드리지 않는다.
    static func run() -> Bool {
        _ = NSApplication.shared
        var ok = true
        func check(_ cond: Bool, _ name: String) {
            print(cond ? "통과  \(name)" : "실패  \(name)")
            if !cond { ok = false }
        }

        // 레티나 캡처 흉내: 400x300 픽셀, 200x150 포인트, 회색 바탕
        let base = makeImage(width: 400, height: 300, gray: 0.5)
        let editor = EditorWindowController(image: base, pointSize: CGSize(width: 200, height: 150))
        let canvas = editor.canvas
        canvas.onChange = nil  // 검사 중에는 사용자 클립보드에 자동 복사하지 않는다
        let red = EditorWindowController.colors[0].1
        canvas.add(Annotation(tool: .pen, color: red, width: 4, points: [CGPoint(x: 20, y: 20), CGPoint(x: 180, y: 20)]))
        canvas.add(Annotation(tool: .highlighter, color: .yellow, width: 4, points: [CGPoint(x: 20, y: 60), CGPoint(x: 180, y: 60)]))
        canvas.add(Annotation(tool: .rect, color: red, width: 4, points: [CGPoint(x: 40, y: 90), CGPoint(x: 160, y: 140)]))
        canvas.add(Annotation(tool: .arrow, color: red, width: 4, points: [CGPoint(x: 20, y: 120), CGPoint(x: 120, y: 120)]))

        guard let out = canvas.renderImage() else { check(false, "합성 이미지 생성"); return false }
        check(out.width == 400 && out.height == 300, "결과가 원본 픽셀 크기(400x300) 유지")

        let pen = pixel(out, x: 200, y: 40)          // 포인트 (100,20) → 픽셀 (200,40)
        check(pen.r > 0.85 && pen.g < 0.35, "펜 선이 빨강으로 그려짐 \(pen)")
        let hl = pixel(out, x: 200, y: 120)          // 형광펜: 회색 위 반투명 노랑
        check(hl.r > 0.6 && hl.b < 0.45 && hl.r < 0.95, "형광펜이 반투명으로 겹쳐짐 \(hl)")
        let rectEdge = pixel(out, x: 200, y: 180)    // 사각형 아래 변 (y=90pt)
        check(rectEdge.r > 0.85 && rectEdge.g < 0.35, "사각형 테두리 \(rectEdge)")
        let rectInside = pixel(out, x: 200, y: 230)  // 사각형 안쪽은 비어 있음
        check(abs(rectInside.r - 0.5) < 0.05, "사각형 안쪽은 원본 그대로 \(rectInside)")
        let tip = pixel(out, x: 212, y: 250)         // 화살촉 안쪽, 선 바깥 (106pt,125pt)
        check(tip.r > 0.85 && tip.g < 0.35, "화살촉이 채워짐 \(tip)")
        let empty = pixel(out, x: 380, y: 10)
        check(abs(empty.r - 0.5) < 0.02 && abs(empty.b - 0.5) < 0.02, "표시 없는 곳은 원본 그대로 \(empty)")

        canvas.undo()
        check(canvas.annotations.count == 3, "실행 취소")
        canvas.redo()
        check(canvas.annotations.count == 4, "다시 실행")

        let pb = NSPasteboard(name: NSPasteboard.Name("TouchCapture.selftest.\(UUID().uuidString)"))
        editor.copyToClipboard(pb)
        let rep = pb.data(forType: .png).flatMap { NSBitmapImageRep(data: $0) }
        check(rep?.pixelsWide == 400 && rep?.pixelsHigh == 300, "클립보드에 PNG(400x300) 들어감")
        check(pb.data(forType: .tiff) != nil, "클립보드에 TIFF 도 들어감")
        pb.releaseGlobally()

        print(ok ? "전체 통과" : "실패 있음")
        return ok
    }

    /// --demo: 화면 확인용 예시 표시.
    /// --marks: [{"tool":"pen|highlighter|rect|arrow","color":0~5,"width":0~2,"points":[[x,y],...]}]
    /// 좌표는 0~1 정규화, 왼쪽 위 원점. README 예시 화면을 다시 만들 때 쓴다.
    static func addMarks(from url: URL, to editor: EditorWindowController) {
        struct Mark: Decodable { var tool: String; var color: Int; var width: Int; var points: [[Double]] }
        guard let data = try? Data(contentsOf: url), let marks = try? JSONDecoder().decode([Mark].self, from: data) else {
            FileHandle.standardError.write("표시 파일을 읽을 수 없음: \(url.path)\n".data(using: .utf8)!)
            return
        }
        let s = editor.canvas.imageSize
        let tools: [String: Tool] = ["pen": .pen, "highlighter": .highlighter, "rect": .rect, "arrow": .arrow]
        for m in marks {
            let pts = m.points.compactMap { $0.count == 2 ? CGPoint(x: s.width * $0[0], y: s.height * (1 - $0[1])) : nil }
            let color = EditorWindowController.colors[min(max(m.color, 0), 5)].1
            let width = EditorWindowController.widths[min(max(m.width, 0), 2)].1
            editor.canvas.add(Annotation(tool: tools[m.tool] ?? .pen, color: color, width: width, points: pts))
        }
    }

    static func addDemoMarks(to editor: EditorWindowController) {
        let s = editor.canvas.imageSize
        let red = EditorWindowController.colors[0].1
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: s.width * x, y: s.height * y) }
        let wave = (0...40).map { i -> CGPoint in
            let t = CGFloat(i) / 40
            return p(0.1 + 0.35 * t, 0.2 + 0.05 * sin(t * 12))
        }
        editor.canvas.add(Annotation(tool: .pen, color: red, width: 4, points: wave))
        editor.canvas.add(Annotation(tool: .highlighter, color: EditorWindowController.colors[1].1, width: 4,
                                     points: [p(0.1, 0.5), p(0.6, 0.5)]))
        editor.canvas.add(Annotation(tool: .rect, color: red, width: 4, points: [p(0.55, 0.15), p(0.9, 0.4)]))
        editor.canvas.add(Annotation(tool: .arrow, color: EditorWindowController.colors[3].1, width: 4,
                                     points: [p(0.3, 0.85), p(0.55, 0.65)]))
    }

    /// 창 내용(툴바 포함)을 PNG 로 저장. 화면 기록 권한이 필요 없다.
    static func snapshot(editor: EditorWindowController, to path: String) {
        guard let view = editor.window?.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        print("스냅샷 저장: \(path)")
    }

    // MARK: 도우미

    static func makeImage(width: Int, height: Int, gray: CGFloat) -> CGImage {
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(srgbRed: gray, green: gray, blue: gray, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()!
    }

    /// (x, y) 는 왼쪽 아래 원점 픽셀 좌표. sRGB 0~1 값.
    static func pixel(_ img: CGImage, x: Int, y: Int) -> (r: Double, g: Double, b: Double) {
        var buf = [UInt8](repeating: 0, count: 4)
        let ctx = CGContext(data: &buf, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(img, in: CGRect(x: -x, y: -y, width: img.width, height: img.height))
        func r2(_ v: UInt8) -> Double { (Double(v) / 255 * 100).rounded() / 100 }
        return (r2(buf[0]), r2(buf[1]), r2(buf[2]))
    }
}
