// TouchCapture 앱 아이콘 생성기. Xcode 없이 CoreGraphics 로 각 크기 PNG → AppIcon.iconset.
// 실행: swift scripts/make_icon.swift [출력 iconset 경로]
// 이후: iconutil -c icns <iconset> -o Resources/AppIcon.icns
// 디자인: 터치랩스 주황(#F09010) 바탕에 흰 가위 + 빨간 펜 자국.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func drawIcon(size: CGFloat) -> NSImage {
    NSImage(size: CGSize(width: size, height: size), flipped: false) { _ in
        let inset = size * 0.1
        let body = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
        let path = NSBezierPath(roundedRect: body, xRadius: body.width * 0.22, yRadius: body.width * 0.22)
        NSGradient(starting: NSColor(srgbRed: 0.98, green: 0.62, blue: 0.13, alpha: 1),
                   ending: NSColor(srgbRed: 0.90, green: 0.45, blue: 0.02, alpha: 1))!.draw(in: path, angle: -90)

        // 펜 자국(형광펜 느낌의 흰 반투명 곡선)
        let stroke = NSBezierPath()
        stroke.move(to: CGPoint(x: body.minX + body.width * 0.18, y: body.minY + body.height * 0.24))
        stroke.curve(to: CGPoint(x: body.maxX - body.width * 0.18, y: body.minY + body.height * 0.28),
                     controlPoint1: CGPoint(x: body.midX - body.width * 0.1, y: body.minY + body.height * 0.12),
                     controlPoint2: CGPoint(x: body.midX + body.width * 0.1, y: body.minY + body.height * 0.40))
        stroke.lineWidth = body.width * 0.07
        stroke.lineCapStyle = .round
        NSColor(srgbRed: 0.96, green: 0.20, blue: 0.20, alpha: 1).setStroke()
        stroke.stroke()

        let cfg = NSImage.SymbolConfiguration(pointSize: body.width * 0.48, weight: .semibold)
            .applying(.init(paletteColors: [.white]))
        if let sym = NSImage(systemSymbolName: "scissors", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
            let s = sym.size
            sym.draw(in: CGRect(x: body.midX - s.width / 2, y: body.midY - s.height / 2 + body.height * 0.08,
                                width: s.width, height: s.height))
        }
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
