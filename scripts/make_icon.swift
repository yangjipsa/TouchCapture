// TouchCapture 앱 아이콘 생성기. Xcode 없이 CoreGraphics 도형만으로 그린다(기호 글꼴·SF Symbols 사용 안 함).
// 실행: swift scripts/make_icon.swift [출력 iconset 경로]
// 이후: iconutil -c icns <iconset> -o Resources/AppIcon.icns
// 디자인: 주황 바탕에 흰 캡처 테두리(네 모서리 꺾쇠) + 빨간 펜 자국 + 노란 형광펜 줄.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

func drawIcon(size: CGFloat) -> NSImage {
    NSImage(size: CGSize(width: size, height: size), flipped: false) { _ in
        let inset = size * 0.1
        let body = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
        let u = body.width
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: body.minX + x * u, y: body.minY + y * u) }

        // 바탕
        let bg = NSBezierPath(roundedRect: body, xRadius: u * 0.22, yRadius: u * 0.22)
        NSGradient(starting: rgb(250, 160, 40), ending: rgb(232, 112, 8))!.draw(in: bg, angle: -90)

        // 노란 형광펜 줄(반투명, 납작한 끝)
        let hl = NSBezierPath()
        hl.move(to: pt(0.30, 0.56))
        hl.line(to: pt(0.70, 0.56))
        hl.lineWidth = u * 0.11
        hl.lineCapStyle = .butt
        rgb(255, 236, 60, 0.85).setStroke()
        hl.stroke()

        // 빨간 펜 자국
        let pen = NSBezierPath()
        pen.move(to: pt(0.29, 0.36))
        pen.curve(to: pt(0.71, 0.40), controlPoint1: pt(0.42, 0.24), controlPoint2: pt(0.56, 0.50))
        pen.lineWidth = u * 0.065
        pen.lineCapStyle = .round
        rgb(225, 30, 40).setStroke()
        pen.stroke()

        // 흰 캡처 테두리: 네 모서리 꺾쇠
        let frame = NSBezierPath()
        let (l, r, b, t) = (0.18 as CGFloat, 0.82 as CGFloat, 0.18 as CGFloat, 0.82 as CGFloat)
        let arm: CGFloat = 0.17
        for (cx, cy, dx, dy) in [(l, t, 1.0, -1.0), (r, t, -1.0, -1.0), (r, b, -1.0, 1.0), (l, b, 1.0, 1.0)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            frame.move(to: pt(cx + dx * arm, cy))
            frame.line(to: pt(cx, cy))
            frame.line(to: pt(cx, cy + dy * arm))
        }
        frame.lineWidth = u * 0.07
        frame.lineCapStyle = .round
        frame.lineJoinStyle = .round
        NSColor.white.setStroke()
        frame.stroke()
        return true
    }
}

for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128),
                   ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    let img = drawIcon(size: CGFloat(px))
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = CGSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    img.draw(in: CGRect(x: 0, y: 0, width: px, height: px))
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(outDir)/icon_\(name).png"))
}
print("아이콘 생성: \(outDir)")
