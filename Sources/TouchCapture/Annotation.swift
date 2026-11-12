import AppKit

/// 편집 도구. rawValue 는 툴바 순서와 같다.
enum Tool: Int, CaseIterable {
    case pen, highlighter, rect, arrow

    var title: String {
        switch self {
        case .pen: "펜"
        case .highlighter: "형광펜"
        case .rect: "사각형"
        case .arrow: "화살표"
        }
    }
}

/// 캡처 위에 그린 표시 하나. 좌표는 이미지 포인트 좌표(원점 왼쪽 아래).
struct Annotation {
    var tool: Tool
    var color: NSColor
    var width: CGFloat
    var points: [CGPoint]

    /// ctx 는 이미지 포인트 좌표계로 맞춰져 있어야 한다.
    func draw(in ctx: CGContext) {
        guard let first = points.first else { return }
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)

        switch tool {
        case .pen, .highlighter:
            let isHL = tool == .highlighter
            let lineWidth = isHL ? width * 4 : width
            ctx.setStrokeColor(color.withAlphaComponent(isHL ? 0.4 : 1).cgColor)
            ctx.setLineWidth(lineWidth)
            if isHL { ctx.setLineCap(.square) }
            if points.count == 1 {
                // 클릭만 한 경우 점 하나
                let r = lineWidth / 2
                ctx.setFillColor(color.withAlphaComponent(isHL ? 0.4 : 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: first.x - r, y: first.y - r, width: r * 2, height: r * 2))
                return
            }
            // 한 번의 경로로 그려야 형광펜 겹친 부분이 진해지지 않는다
            ctx.addPath(smoothPath(points))
            ctx.strokePath()

        case .rect:
            guard let last = points.last, points.count >= 2 else { return }
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineJoin(.miter)
            ctx.stroke(rectFrom(first, last))

        case .arrow:
            guard let last = points.last, points.count >= 2 else { return }
            let dx = last.x - first.x, dy = last.y - first.y
            let len = hypot(dx, dy)
            guard len > 1 else { return }
            let ux = dx / len, uy = dy / len
            let head = min(max(width * 4, 12), len * 0.6)
            let halfW = head * 0.55
            let base = CGPoint(x: last.x - ux * head, y: last.y - uy * head)
            ctx.setStrokeColor(color.cgColor)
            ctx.setFillColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.move(to: first)
            ctx.addLine(to: base)
            ctx.strokePath()
            ctx.move(to: last)
            ctx.addLine(to: CGPoint(x: base.x - uy * halfW, y: base.y + ux * halfW))
            ctx.addLine(to: CGPoint(x: base.x + uy * halfW, y: base.y - ux * halfW))
            ctx.closePath()
            ctx.fillPath()
        }
    }
}

func rectFrom(_ a: CGPoint, _ b: CGPoint) -> CGRect {
    CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
}

/// 점들을 중점 기준 2차 곡선으로 이어 손떨림 각을 줄인다.
func smoothPath(_ pts: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    path.move(to: pts[0])
    if pts.count == 2 {
        path.addLine(to: pts[1])
        return path
    }
    for i in 1..<pts.count - 1 {
        let mid = CGPoint(x: (pts[i].x + pts[i + 1].x) / 2, y: (pts[i].y + pts[i + 1].y) / 2)
        path.addQuadCurve(to: mid, control: pts[i])
    }
    path.addLine(to: pts[pts.count - 1])
    return path
}
