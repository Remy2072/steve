import AppKit

let canvas: CGFloat = 1024
let lime = NSColor(srgbRed: 0xF1 / 255, green: 0xF1 / 255, blue: 0x70 / 255, alpha: 1)
let olive = NSColor(srgbRed: 0x64 / 255, green: 0x67 / 255, blue: 0x29 / 255, alpha: 1)

func shadowed(_ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowColor = NSColor.black.withAlphaComponent(0.22)
    s.shadowBlurRadius = 28
    s.shadowOffset = NSSize(width: 0, height: -12)
    s.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

func steveIcon(_ s: CGFloat, awake: Bool) {
    typealias Blob = (x: CGFloat, y: CGFloat, r: CGFloat)
    let u = s / 100
    func fill(_ p: NSBezierPath) {
        var q = [NSPoint](repeating: .zero, count: 3)
        for i in 0..<p.elementCount {
            let e = p.element(at: i, associatedPoints: &q)
            if e == .closePath { continue }
            for j in 0..<(e == .moveTo || e == .lineTo ? 1 : 3) {
                let a = q[j]
                q[j] = NSPoint(x: (a.x + 1.5 * sin(a.y / 9 + 1)) * u, y: (a.y + 1.5 * sin(a.x / 11 + 4)) * u)
            }
            p.setAssociatedPoints(&q, at: i)
        }
        p.fill()
    }
    func oval(_ b: Blob, _ r: CGFloat) -> NSRect { NSRect(x: b.x - r, y: b.y - r, width: r * 2, height: r * 2) }
    func neck(_ a: Blob, _ b: Blob, _ n: CGFloat) {
        let dx = b.x - a.x, dy = b.y - a.y, d = hypot(dx, dy), m = (a.r + b.r) / 2
        let g = (d * d / 4 + n * n - m * m) / (2 * (m - n)), ga = a.r + g, gb = b.r + g
        let t = (ga * ga - gb * gb + d * d) / (2 * d), h = (ga * ga - t * t).squareRoot()
        let p = NSBezierPath()
        for k: CGFloat in [1, -1] {
            let qx = a.x + (t * dx - k * h * dy) / d, qy = a.y + (t * dy + k * h * dx) / d
            let e1 = NSPoint(x: a.x + (qx - a.x) * a.r / ga, y: a.y + (qy - a.y) * a.r / ga)
            let e2 = NSPoint(x: b.x + (qx - b.x) * b.r / gb, y: b.y + (qy - b.y) * b.r / gb)
            let mx = (e1.x + e2.x) / 2 - qx, my = (e1.y + e2.y) / 2 - qy, f = g * g / (mx * mx + my * my)
            let c = NSPoint(x: qx + mx * f, y: qy + my * f)
            let (from, to) = k > 0 ? (e1, e2) : (e2, e1)
            if k > 0 { p.move(to: from) } else { p.line(to: from) }
            p.curve(to: to, controlPoint1: NSPoint(x: (from.x + 2 * c.x) / 3, y: (from.y + 2 * c.y) / 3),
                    controlPoint2: NSPoint(x: (to.x + 2 * c.x) / 3, y: (to.y + 2 * c.y) / 3))
        }
        p.close()
        fill(p)
    }
    let blobs: [Blob] = [(25.5, 50.5, 17), (74.5, 50.5, 17), (75, 82, 8.5), (51, 87.5, 10), (27, 82.5, 8.5),
                         (27, 18.5, 9.5), (50, 10.5, 8), (73, 19, 9.5)]
    for (i, b) in blobs.enumerated() {
        let p = NSBezierPath(ovalIn: oval(b, b.r))
        if i < 2 && !awake { p.appendOval(in: oval(b, 9.5)); p.windingRule = .evenOdd }
        fill(p)
    }
    for (a, b, n) in [(0, 1, 4.5), (3, 4, 3.5), (5, 6, 3.5), (6, 7, 3.5)] { neck(blobs[a], blobs[b], n) }
}


let image = NSImage(size: NSSize(width: canvas, height: canvas), flipped: false) { _ in
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    shadowed {
        NSColor(srgbRed: 0xF7 / 255, green: 0xF7 / 255, blue: 0xF7 / 255, alpha: 1).setFill()
        NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185).fill()
    }
    let cg = NSGraphicsContext.current!.cgContext
    cg.beginTransparencyLayer(auxiliaryInfo: nil)
    cg.saveGState()
    cg.translateBy(x: 222, y: 222)
    NSColor.white.set()
    steveIcon(580, awake: false)
    cg.restoreGState()
    cg.setBlendMode(.sourceIn)
    func c(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
    NSGradient(colors: [c(56, 124, 199), c(151, 201, 234), c(182, 187, 74), c(241, 241, 112)], atLocations: [0, 0.4, 0.75, 1], colorSpace: .sRGB)!.draw(in: NSRect(x: 222, y: 222, width: 580, height: 580), angle: 40)
    cg.endTransparencyLayer()
    return true
}

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let iconset = out.deletingPathExtension().appendingPathExtension("iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                   bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = NSSize(width: px, height: px)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
        NSGraphicsContext.restoreGraphicsState()
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
    }
}
