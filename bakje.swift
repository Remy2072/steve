import AppKit
import Quartz
import QuickLookThumbnailing
import SwiftUI

struct Pen {
    let u: CGFloat

    private func mix(_ a: NSPoint, _ b: NSPoint, _ f: CGFloat) -> NSPoint { NSPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f) }

    func shape(_ pts: [(CGFloat, CGFloat, CGFloat)], x: CGFloat = 0, y: CGFloat = 0, deg: CGFloat = 0) -> NSBezierPath {
        let n = pts.count
        func v(_ i: Int) -> NSPoint { NSPoint(x: pts[(i + n) % n].0, y: pts[(i + n) % n].1) }
        func cut(_ i: Int, _ j: Int) -> NSPoint { mix(v(i), v(j), pts[(i + n) % n].2 / hypot(v(j).x - v(i).x, v(j).y - v(i).y)) }
        let p = NSBezierPath()
        var last = cut(-1, 0)
        p.move(to: last)
        for i in 0..<n {
            let a = cut(i, i - 1), b = cut(i, i + 1), parts = max(1, Int(hypot(a.x - last.x, a.y - last.y) / 14))
            for k in 0..<parts {
                let f = CGFloat(k) / CGFloat(parts), g = 1 / CGFloat(parts) / 3
                p.curve(to: mix(last, a, f + 3 * g), controlPoint1: mix(last, a, f + g), controlPoint2: mix(last, a, f + 2 * g))
            }
            p.curve(to: b, controlPoint1: mix(a, v(i), 0.55), controlPoint2: mix(b, v(i), 0.55))
            last = b
        }
        p.close()
        var t = AffineTransform(translationByX: x, byY: y)
        t.rotate(byDegrees: deg)
        p.transform(using: t)
        var q = [NSPoint](repeating: .zero, count: 3)
        for i in 0..<p.elementCount where p.element(at: i, associatedPoints: &q) != .closePath {
            for j in 0..<(p.element(at: i) == .moveTo ? 1 : 3) {
                let a = q[j]
                q[j] = NSPoint(x: (a.x + 1.5 * sin(a.y / 9 + 1)) * u, y: (a.y + 1.5 * sin(a.x / 11 + 4)) * u)
            }
            p.setAssociatedPoints(&q, at: i)
        }
        return p
    }

    func file(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ deg: CGFloat, r: CGFloat, ear: CGFloat = 0) -> NSBezierPath {
        let a = w / 2, b = h / 2
        let top: [(CGFloat, CGFloat, CGFloat)] = ear > 0 ? [(a - ear, b, ear * 0.4), (a, b - ear, ear * 0.4)] : [(a, b, r)]
        return shape([(-a, b, r)] + top + [(a, -b, r), (-a, -b, r)], x: x, y: y, deg: deg)
    }
}

enum Bak {
    static func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: a)
    }
    static let palet: [String: (licht: NSColor, donker: NSColor)] = [
        "vlak": (hex(0xF5F5F5), hex(0x000000)),
        "kaart": (hex(0xFFFFFF), hex(0x2B2B2B)),
        "tekst": (hex(0x000000), hex(0xFFFFFF)),
        "tekstZacht": (hex(0x000000, 0.65), hex(0xFFFFFF, 0.65)),
        "knopZacht": (hex(0xDFDFDF), hex(0x4D4D4D)),
        "knopHover": (hex(0xCCCCCC), hex(0x666666)),
        "knopPressed": (hex(0xB8B8B8), hex(0x737373)),
        "aan": (hex(0x000000), hex(0xF1F170)),
        "rand": (hex(0x000000, 0), hex(0xFFFFFF, 0.17)),
    ]
    static func duo(_ naam: String) -> NSColor {
        let (licht, donker) = palet[naam]!
        return NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? donker : licht }
    }
    static let vlak = duo("vlak")
    static let kaart = duo("kaart")
    static let tekst = duo("tekst")
    static let tekstZacht = duo("tekstZacht")
    static let knopZacht = duo("knopZacht")
    static let knopHover = duo("knopHover")
    static let knopPressed = duo("knopPressed")
    static let aan = duo("aan")
    static let rand = duo("rand")
    static let lime = hex(0xF1F170)
    static let limeHover = hex(0xE4E45F)
    static let selectie = lime.blended(withFraction: 0.35, of: .white)!
    static let licht = NSAppearance(named: .aqua)

    static let weergaven = ["Systeem", "Licht", "Donker"]
    static func appearance(_ w: String) -> NSAppearance? {
        w == "Licht" ? NSAppearance(named: .aqua) : w == "Donker" ? NSAppearance(named: .darkAqua) : nil
    }

    static func lin(_ v: CGFloat) -> Double {
        let v = Double(v)
        return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
    }

    static func over(_ top: NSColor, _ under: NSColor) -> NSColor {
        let t = top.usingColorSpace(.sRGB) ?? top, u = under.usingColorSpace(.sRGB) ?? under, a = t.alphaComponent
        return NSColor(srgbRed: t.redComponent * a + u.redComponent * (1 - a), green: t.greenComponent * a + u.greenComponent * (1 - a),
                       blue: t.blueComponent * a + u.blueComponent * (1 - a), alpha: 1)
    }

    static func contrast(_ fg: NSColor, _ bg: NSColor) -> Double {
        let b = over(bg, .white), f = over(fg, b)
        let l = [f, b].map { 0.2126 * lin($0.redComponent) + 0.7152 * lin($0.greenComponent) + 0.0722 * lin($0.blueComponent) }
        return (l.max()! + 0.05) / (l.min()! + 0.05)
    }

    static func font(_ file: String, _ size: CGFloat) -> NSFont {
        guard let url = Bundle.main.url(forResource: file, withExtension: "woff2"),
              let desc = (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor])?.first
        else { return .systemFont(ofSize: size) }
        return CTFontCreateWithFontDescriptor(desc, size, nil) as NSFont
    }

    static let label = font("SuisseIntl-Regular", 13)

    static func label(_ text: String, _ font: NSFont, _ color: NSColor = tekst) -> NSTextField {
        let l = NSTextField(labelWithString: text)
        l.font = font
        l.textColor = color
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }

    static func box(_ color: NSColor, radius: CGFloat) -> Box {
        let v = Box()
        v.wantsLayer = true
        v.color = color
        v.layer?.cornerRadius = radius
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }

    static func roundButton(_ symbol: String, _ label: String, _ target: AnyObject, _ action: Selector, size: CGFloat = RoundButton.size) -> RoundButton {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .semibold)) ?? NSImage()
        let b = RoundButton(image: image, target: target, action: action)
        b.isBordered = false
        b.bezelStyle = .shadowlessSquare
        b.imagePosition = .imageOnly
        b.imageScaling = .scaleNone
        b.contentTintColor = tekst
        b.toolTip = label
        b.wantsLayer = true
        b.base = knopZacht
        b.side = size
        b.layer?.cornerRadius = size / 2
        b.translatesAutoresizingMaskIntoConstraints = false
        b.setContentHuggingPriority(.required, for: .horizontal)
        b.setContentHuggingPriority(.required, for: .vertical)
        b.setContentCompressionResistancePriority(.required, for: .horizontal)
        b.setContentCompressionResistancePriority(.required, for: .vertical)
        NSLayoutConstraint.activate([
            b.widthAnchor.constraint(equalToConstant: size),
            b.heightAnchor.constraint(equalToConstant: size),
        ])
        return b
    }

    static func roundedBottom(_ r: CGRect, _ radius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY), radius: radius)
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: radius)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }

    static func menuBarIcon(active: Bool = false) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current else { return false }
            NSColor.black.set()
            let pen = Pen(u: 0.18)
            pen.file(32, 56, 26, 40, 9, r: 4).fill()
            let front = pen.file(54.7, 56.5, 31.5, 46.4, 1, r: 5, ear: 11.5)
            front.lineWidth = 13 * pen.u
            front.lineJoinStyle = .round
            ctx.compositingOperation = .clear
            front.stroke()
            ctx.compositingOperation = .sourceOver
            front.fill()
            pen.shape([(5.6, 55.6, 5.4), (16.7, 55.6, 5.4), (16.7, 27.8, 5.5), (83.3, 27.8, 5.5), (83.3, 55.6, 5.4), (94.4, 55.6, 5.4), (94.4, 16.7, 17), (5.6, 16.7, 17)]).fill()
            if active { pen.file(85.5, 84.5, 20, 25, -18, r: 5).fill() }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Bakje"
        return image
    }

    static func bytes(_ n: Int64) -> String {
        let f = ByteCountFormatter()
        f.countStyle = .file
        f.allowsNonnumericFormatting = false
        return f.string(fromByteCount: n)
    }
    static func count(_ n: Int) -> String { n == 1 ? "1 onderdeel" : "\(n) onderdelen" }

    static func middle(_ s: String, width: CGFloat, font: NSFont = label) -> String {
        func w(_ t: String) -> CGFloat { (t as NSString).size(withAttributes: [.font: font]).width }
        guard w(s) > width else { return s }
        var a = Array(s.prefix(s.count / 2)), b = Array(s.suffix(s.count - s.count / 2))
        while a.count > 1, b.count > 1, w(String(a) + "…" + String(b)) > width {
            if a.count >= b.count { a.removeLast() } else { b.removeFirst() }
        }
        return String(a) + "…" + String(b)
    }
}

@MainActor
enum Thumbs {
    static let cache: NSCache<NSURL, NSImage> = {
        let c = NSCache<NSURL, NSImage>()
        c.countLimit = 200
        return c
    }()

    static func image(for url: URL, update: @escaping @MainActor (NSImage) -> Void) -> NSImage {
        if let cached = cache.object(forKey: url as NSURL) { return cached }
        let scale = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 128, height: 128),
                                                   scale: scale, representationTypes: .thumbnail)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { rep, _ in
            guard let image = rep?.nsImage else { return }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    cache.setObject(image, forKey: url as NSURL)
                    update(image)
                }
            }
        }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    static func fitted(_ size: NSSize, in box: NSRect) -> NSRect {
        guard size.width > 0, size.height > 0 else { return box }
        let k = min(box.width / size.width, box.height / size.height)
        let w = size.width * k, h = size.height * k
        return NSRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h)
    }
}

enum Store {
    static let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Bakje", isDirectory: true)
    static let archive = root.appendingPathComponent("Archief", isDirectory: true)
    static let received = root.appendingPathComponent("Ontvangen", isDirectory: true)
    static let promises: OperationQueue = {
        let q = OperationQueue()
        q.qualityOfService = .userInitiated
        return q
    }()

    static func orphans(in folder: URL, keep: [URL]) -> [URL] {
        let kept = keep.map { $0.standardizedFileURL.path }
        let items = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return items.filter { item in
            let path = item.standardizedFileURL.path
            return !kept.contains { $0 == path || $0.hasPrefix(path + "/") }
        }
    }
}

func resolveBookmark(_ data: Data) -> (url: URL, stale: Bool)? {
    var stale = false
    guard let url = try? URL(resolvingBookmarkData: data, options: [.withoutUI, .withoutMounting], bookmarkDataIsStale: &stale),
          FileManager.default.fileExists(atPath: url.path), !url.path.contains("/.Trash") else { return nil }
    return (url, stale)
}

func dropOperation(_ mask: NSDragOperation) -> NSDragOperation {
    mask.contains(.generic) ? .generic : mask.contains(.copy) ? .copy : mask.contains(.link) ? .link : []
}

extension NSDraggingInfo {
    var shelfOperation: NSDragOperation {
        draggingSource == nil && draggingPasteboard.hasFiles ? dropOperation(draggingSourceOperationMask) : []
    }
}

extension NSPasteboard {
    static let fileTypes: [PasteboardType] = [.fileURL] + NSFilePromiseReceiver.readableDraggedTypes.map { PasteboardType($0) }
    var hasFiles: Bool { types?.contains { Self.fileTypes.contains($0) } == true }
    var fileURLs: [URL] { readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? [] }
    var promises: [NSFilePromiseReceiver] { readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver] ?? [] }
}

extension NSView {
    func trackHover() {
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    var donker: Bool { effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }

    func cg(_ color: NSColor) -> CGColor {
        var out = color.cgColor
        effectiveAppearance.performAsCurrentDrawingAppearance { out = color.cgColor }
        return out
    }
}

final class Box: NSView {
    var color: NSColor = .clear { didSet { paint() } }
    var border: NSColor? { didSet { paint() } }

    func paint() {
        layer?.backgroundColor = cg(color)
        layer?.borderColor = border.map(cg)
        layer?.borderWidth = border == nil ? 0 : 1
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        paint()
    }
}

enum Zipper {
    static let queue = DispatchQueue(label: "nl.rmd.bakje.zip", qos: .userInitiated)

    static func zip(_ urls: [URL], done: @escaping @MainActor (Result<URL, Error>) -> Void) {
        queue.async {
            let result = Result { try make(urls, in: Store.archive) }
            DispatchQueue.main.async { MainActor.assumeIsolated { done(result) } }
        }
    }

    static func make(_ urls: [URL], in folder: URL) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let base = urls.count == 1 ? urls[0].lastPathComponent : "Archief"
        var out = folder.appendingPathComponent(base + ".zip")
        var n = 2
        while fm.fileExists(atPath: out.path) {
            out = folder.appendingPathComponent("\(base) \(n).zip")
            n += 1
        }
        let stage = fm.temporaryDirectory.appendingPathComponent("bakje-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: stage, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stage) }
        var names: [String] = []
        for url in urls {
            let stem = url.deletingPathExtension().lastPathComponent
            let ext = url.pathExtension.isEmpty ? "" : "." + url.pathExtension
            var name = url.lastPathComponent
            var k = 2
            while names.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                name = "\(stem) \(k)\(ext)"
                k += 1
            }
            names.append(name)
            try fm.copyItem(at: url, to: stage.appendingPathComponent(name))
        }
        let zip = Process()
        zip.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        zip.currentDirectoryURL = stage
        zip.arguments = ["-r", "-q", "-X", "-y", out.path] + names.map { "./" + $0 } + ["-x", "*.DS_Store", "*/__MACOSX/*"]
        zip.standardOutput = FileHandle.nullDevice
        zip.standardError = FileHandle.nullDevice
        try zip.run()
        zip.waitUntilExit()
        guard zip.terminationStatus == 0, fm.fileExists(atPath: out.path) else {
            try? fm.removeItem(at: out)
            throw CocoaError(.fileWriteUnknown)
        }
        return out
    }
}

func consoleLogin() -> Date? {
    setutxent()
    defer { endutxent() }
    var latest: Date?
    while var entry = getutxent()?.pointee {
        let text = { (bytes: UnsafeRawBufferPointer) in String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self) }
        guard entry.ut_type == USER_PROCESS, withUnsafeBytes(of: &entry.ut_line, text) == "console",
              withUnsafeBytes(of: &entry.ut_user, text) == NSUserName() else { continue }
        let date = Date(timeIntervalSince1970: TimeInterval(entry.ut_tv.tv_sec))
        latest = max(latest ?? date, date)
    }
    return latest
}

func popUp(_ menu: NSMenu, under button: NSView) {
    menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
}

final class RoundButton: NSButton {
    static let size: CGFloat = 30
    var side = RoundButton.size
    var base: NSColor? = Bak.knopZacht { didSet { paint(hovering ? Bak.knopHover : base) } }
    private var hovering = false

    override var intrinsicContentSize: NSSize { NSSize(width: side, height: side) }
    override var alignmentRectInsets: NSEdgeInsets { NSEdgeInsetsZero }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    private func paint(_ color: NSColor?) { layer?.backgroundColor = color.map(cg) }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        paint(hovering ? Bak.knopHover : base)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackHover()
    }

    override func mouseEntered(with event: NSEvent) {
        hovering = true
        paint(Bak.knopHover)
    }

    override func mouseExited(with event: NSEvent) {
        hovering = false
        paint(base)
    }

    override func mouseDown(with event: NSEvent) {
        paint(Bak.knopPressed)
        super.mouseDown(with: event)
        paint(hovering ? Bak.knopHover : base)
    }
}

final class BakjePanel: NSPanel {
    var onSpace: () -> Bool = { false }
    override var canBecomeKey: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49, !(firstResponder is NSTextView), onSpace() { return }
        super.keyDown(with: event)
    }
}

final class ClickPill: NSView {
    private let text = Bak.label("", Bak.label)
    private var fill: NSColor = .clear
    private var hovering = false
    var onClick: () -> Void = {}
    var clickable = false {
        didSet {
            window?.invalidateCursorRects(for: self)
            paint()
        }
    }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 15
        translatesAutoresizingMaskIntoConstraints = false
        addSubview(text)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 30),
            text.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            text.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            text.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { nil }

    func set(_ title: String, fill: NSColor, color: NSColor = Bak.tekst) {
        text.stringValue = title
        text.textColor = color
        self.fill = fill
        appearance = fill == Bak.lime ? Bak.licht : nil
        paint()
    }

    private func paint(pressed: Bool = false) {
        layer?.backgroundColor = cg(pressed ? Bak.knopPressed : hovering && clickable ? Bak.limeHover : fill)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        paint()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func resetCursorRects() { if clickable { addCursorRect(bounds, cursor: .pointingHand) } }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackHover()
    }

    override func mouseEntered(with event: NSEvent) {
        hovering = true
        paint()
    }

    override func mouseExited(with event: NSEvent) {
        hovering = false
        paint()
    }

    override func mouseDown(with event: NSEvent) { if clickable { paint(pressed: true) } }

    override func mouseUp(with event: NSEvent) {
        paint()
        if clickable, bounds.contains(convert(event.locationInWindow, from: nil)) { onClick() }
    }
}

final class DropOverlay: NSView {
    private let border = CAShapeLayer()
    private let text = Bak.label("Laat los", Bak.label)

    init() {
        super.init(frame: .zero)
        appearance = Bak.licht
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        layer?.backgroundColor = Bak.lime.cgColor
        layer?.cornerRadius = 12
        border.fillColor = nil
        border.strokeColor = NSColor.black.withAlphaComponent(0.8).cgColor
        border.lineWidth = 2
        border.lineDashPattern = [7, 5]
        layer?.addSublayer(border)
        let icon = NSImageView(image: NSImage(systemSymbolName: "arrow.down.doc", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 36, weight: .light)) ?? NSImage())
        icon.contentTintColor = .black
        icon.unregisterDraggedTypes()
        let stack = NSStackView(views: [icon, text])
        stack.orientation = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: centerXAnchor), stack.centerYAnchor.constraint(equalTo: centerYAnchor)])
    }

    required init?(coder: NSCoder) { nil }

    func set(_ title: String) { text.stringValue = title }

    override func layout() {
        super.layout()
        border.frame = bounds
        border.path = CGPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerWidth: 11, cornerHeight: 11, transform: nil)
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

final class PileView: NSView, NSDraggingSource {
    static let iconSide: CGFloat = 84
    var urls: () -> [URL] = { [] }
    var onDropped: () -> Void = {}
    var onClick: () -> Void = {}
    private var icons: [CALayer] = []
    private var didDrag = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("Bestanden in bakje, sleep om alles te verplaatsen")
    }

    required init?(coder: NSCoder) { nil }

    func show(_ urls: [URL]) {
        icons.forEach { $0.removeFromSuperlayer() }
        let angles: [CGFloat] = [0, -8, 7]
        let scale = window?.backingScaleFactor ?? NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        icons = urls.prefix(3).enumerated().reversed().map { i, url in
            let l = CALayer()
            let render: (NSImage) -> CGImage? = { image in
                var rect = NSRect(x: 0, y: 0, width: Self.iconSide * scale, height: Self.iconSide * scale)
                return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
            }
            l.contents = render(Thumbs.image(for: url) { [weak l] image in l?.contents = render(image) })
            l.contentsScale = scale
            l.contentsGravity = .resizeAspect
            l.setAffineTransform(CGAffineTransform(rotationAngle: angles[i] * .pi / 180))
            l.shadowOpacity = donker ? 0.6 : 0.18
            l.shadowRadius = 4
            l.shadowOffset = CGSize(width: 0, height: -1)
            layer?.addSublayer(l)
            return l
        }
        needsLayout = true
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        icons.forEach { $0.shadowOpacity = donker ? 0.6 : 0.18 }
    }

    override func layout() {
        super.layout()
        let side = max(0, min(PileView.iconSide, bounds.height - 8))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for l in icons {
            l.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            l.position = CGPoint(x: bounds.midX, y: bounds.midY)
        }
        CATransaction.commit()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    override func mouseDown(with event: NSEvent) { didDrag = false }
    override func mouseUp(with event: NSEvent) { if !didDrag { onClick() } }

    override func mouseDragged(with event: NSEvent) {
        guard !didDrag else { return }
        didDrag = true
        let at = convert(event.locationInWindow, from: nil)
        let items = urls().enumerated().map { i, url in
            let item = NSDraggingItem(pasteboardWriter: url as NSURL)
            let o = CGFloat(min(i, 4)) * 4
            item.setDraggingFrame(NSRect(x: at.x - 24 + o, y: at.y - 24 - o, width: 48, height: 48),
                                  contents: NSWorkspace.shared.icon(forFile: url.path))
            return item
        }
        guard !items.isEmpty else { return }
        beginDraggingSession(with: items, event: event, source: self).draggingFormation = .pile
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? [.move, .copy] : []
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        if !operation.isEmpty { onDropped() }
    }
}

class GridCell: NSView {
    static let tileSize = NSSize(width: 108, height: 128)
    static let rowHeight: CGFloat = 44
    let icon = NSImageView()
    var title: String { didSet { showTitle() } }
    private var list = false
    let name: NSTextField
    let detail: NSTextField
    var gridConstraints: [NSLayoutConstraint] = []
    var listConstraints: [NSLayoutConstraint] = []

    init(title: String, subtitle: String, image: NSImage) {
        self.title = title
        name = Bak.label(title, Bak.label)
        detail = Bak.label(subtitle, Bak.label, Bak.tekstZacht)
        super.init(frame: NSRect(origin: .zero, size: Self.tileSize))
        wantsLayer = true
        layer?.cornerRadius = 10
        icon.image = image
        icon.unregisterDraggedTypes()
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.wantsLayer = true
        shade()
        name.lineBreakMode = .byTruncatingMiddle
        name.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        detail.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        [icon, name, detail].forEach(addSubview)
        gridConstraints = [
            icon.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            icon.centerXAnchor.constraint(equalTo: centerXAnchor),
            icon.widthAnchor.constraint(equalToConstant: 56),
            icon.heightAnchor.constraint(equalToConstant: 56),
            name.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 4),
            name.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            name.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            detail.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 1),
            detail.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            detail.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
        ]
        listConstraints = [
            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 32),
            icon.heightAnchor.constraint(equalToConstant: 32),
            name.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            name.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -40),
            name.bottomAnchor.constraint(equalTo: centerYAnchor),
            detail.leadingAnchor.constraint(equalTo: name.leadingAnchor),
            detail.trailingAnchor.constraint(equalTo: name.trailingAnchor),
            detail.topAnchor.constraint(equalTo: centerYAnchor),
        ]
        setListStyle(false)
    }

    required init?(coder: NSCoder) { nil }

    func setListStyle(_ list: Bool) {
        self.list = list
        NSLayoutConstraint.deactivate(list ? gridConstraints : listConstraints)
        NSLayoutConstraint.activate(list ? listConstraints : gridConstraints)
        name.alignment = list ? .left : .center
        detail.alignment = list ? .left : .center
        name.maximumNumberOfLines = list ? 1 : 2
        name.cell?.wraps = !list
        name.cell?.isScrollable = false
        name.cell?.truncatesLastVisibleLine = true
        name.lineBreakMode = list ? .byTruncatingMiddle : .byWordWrapping
        name.preferredMaxLayoutWidth = list ? 0 : Self.tileSize.width - 8
        showTitle()
    }

    func showTitle() {
        name.stringValue = list ? title : Bak.middle(title, width: (Self.tileSize.width - 8) * 1.7)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackHover()
    }

    override func mouseEntered(with event: NSEvent) { hover(true) }
    override func mouseExited(with event: NSEvent) { hover(false) }

    private var hovering = false
    var selected = false {
        didSet {
            appearance = selected ? Bak.licht : nil
            paint()
        }
    }

    func hover(_ on: Bool) {
        hovering = on
        paint()
    }

    private func paint() {
        layer?.backgroundColor = selected ? Bak.selectie.cgColor : hovering ? cg(Bak.knopZacht) : nil
    }

    private func shade() {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(donker ? 0.6 : 0.22)
        shadow.shadowBlurRadius = 3
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        icon.shadow = shadow
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        paint()
        shade()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        if hit is NSButton || hit is NSTextView || (hit as? NSTextField)?.isEditable == true { return hit }
        return frame.contains(point) ? self : nil
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
}

final class TileView: GridCell, NSDraggingSource, NSTextFieldDelegate {
    private static var counter = 0
    private(set) var url: URL
    private(set) var bookmark: Data?
    let added: Int
    private(set) var bytes: Int64?
    let isFolder: Bool
    var onSized: () -> Void = {}
    var onDropped: (TileView) -> Void = { _ in }
    var onRemove: (TileView) -> Void = { _ in }
    var onRenamed: () -> Void = {}
    private var more: NSButton?
    private var moreGrid: [NSLayoutConstraint] = []
    private var moreList: [NSLayoutConstraint] = []

    init(url: URL) {
        self.url = url
        bookmark = try? url.bookmarkData()
        Self.counter += 1
        added = Self.counter
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .localizedTypeDescriptionKey])
        isFolder = values?.isDirectory == true
        bytes = isFolder ? nil : Int64(values?.fileSize ?? 0)
        super.init(title: url.lastPathComponent, subtitle: isFolder ? values?.localizedTypeDescription ?? "Map" : Bak.bytes(bytes ?? 0), image: NSImage())
        name.delegate = self
        icon.image = Thumbs.image(for: url) { [weak self] image in self?.icon.image = image }
        let more = Bak.roundButton("ellipsis", "Meer acties", self, #selector(showActions(_:)))
        more.isHidden = true
        addSubview(more)
        self.more = more
        moreGrid = [more.topAnchor.constraint(equalTo: topAnchor, constant: 2),
                    more.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2)]
        moreList = [more.centerYAnchor.constraint(equalTo: centerYAnchor),
                    more.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8)]
        setListStyle(false)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(url.lastPathComponent)
        toolTip = url.path
        if isFolder {
            DispatchQueue.global(qos: .utility).async {
                let size = Self.size(url)
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { [weak self] in
                        self?.bytes = size
                        self?.onSized()
                    }
                }
            }
        }
    }

    nonisolated static func size(_ url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.fileSizeKey]
        var total: Int64 = 0
        let e = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys))
        while let u = e?.nextObject() as? URL { total += Int64((try? u.resourceValues(forKeys: keys).fileSize) ?? 0) }
        return total
    }

    required init?(coder: NSCoder) { nil }

    override func setListStyle(_ list: Bool) {
        super.setListStyle(list)
        NSLayoutConstraint.deactivate(list ? moreGrid : moreList)
        NSLayoutConstraint.activate(list ? moreList : moreGrid)
    }

    override func hover(_ on: Bool) {
        super.hover(on)
        more?.isHidden = !on
    }

    var onSelect: (TileView) -> Void = { _ in }

    override func mouseDown(with event: NSEvent) {
        window?.makeKey()
        if event.clickCount == 2 { open() } else { onSelect(self) }
    }

    var iconFrameOnScreen: NSRect? {
        guard let window else { return nil }
        let frame = Thumbs.fitted(icon.image?.size ?? icon.frame.size, in: icon.frame)
        return window.convertToScreen(convert(frame, to: nil))
    }

    override func mouseDragged(with event: NSEvent) {
        guard relocate() else { return onRemove(self) }
        let item = NSDraggingItem(pasteboardWriter: url as NSURL)
        item.setDraggingFrame(Thumbs.fitted(icon.image?.size ?? icon.frame.size, in: icon.frame), contents: icon.image)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? [.move, .copy] : []
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        if !operation.isEmpty { onDropped(self) }
    }

    @objc func open() { NSWorkspace.shared.open(url) }
    @objc func revealInFinder() { NSWorkspace.shared.activateFileViewerSelecting([url]) }
    @objc func removeFromShelf() { onRemove(self) }

    @objc func openWithApp(_ sender: NSMenuItem) {
        guard let app = sender.representedObject as? URL else { return }
        NSWorkspace.shared.open([url], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
    }

    @objc func rename() {
        name.stringValue = url.lastPathComponent
        name.isEditable = true
        name.isSelectable = true
        name.drawsBackground = true
        name.backgroundColor = Bak.kaart
        window?.makeKey()
        window?.makeFirstResponder(name)
        let base = (url.lastPathComponent as NSString).deletingPathExtension as NSString
        name.currentEditor()?.selectedRange = NSRange(location: 0, length: base.length)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard selector == #selector(NSResponder.cancelOperation(_:)) else { return false }
        name.stringValue = url.lastPathComponent
        window?.makeFirstResponder(nil)
        return true
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        name.isEditable = false
        name.isSelectable = false
        name.drawsBackground = false
        let newName = name.stringValue.trimmingCharacters(in: .whitespaces)
        guard newName != url.lastPathComponent else { return showTitle() }
        do {
            guard !newName.isEmpty, !newName.contains("/"), !newName.hasPrefix(".") else {
                throw CocoaError(.fileWriteInvalidFileName)
            }
            let target = url.deletingLastPathComponent().appendingPathComponent(newName)
            try FileManager.default.moveItem(at: url, to: target)
            moved(to: target)
            bookmark = (try? target.bookmarkData()) ?? bookmark
            onRenamed()
        } catch {
            showTitle()
            NSSound.beep()
        }
    }

    private func moved(to target: URL) {
        Thumbs.cache.removeObject(forKey: url as NSURL)
        url = target
        title = target.lastPathComponent
        toolTip = target.path
        setAccessibilityLabel(target.lastPathComponent)
    }

    func relocate() -> Bool {
        if FileManager.default.fileExists(atPath: url.path) { return true }
        guard let bookmark, let found = resolveBookmark(bookmark) else { return false }
        moved(to: found.url)
        if found.stale { self.bookmark = (try? found.url.bookmarkData()) ?? bookmark }
        onRenamed()
        return true
    }

    private func actionsMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Open", action: #selector(open), keyEquivalent: "").target = self
        let openWith = NSMenuItem(title: "Open met", action: nil, keyEquivalent: "")
        openWith.submenu = NSMenu()
        for app in NSWorkspace.shared.urlsForApplications(toOpen: url) {
            let item = NSMenuItem(title: FileManager.default.displayName(atPath: app.path), action: #selector(openWithApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = app
            let appIcon = NSWorkspace.shared.icon(forFile: app.path)
            appIcon.size = NSSize(width: 16, height: 16)
            item.image = appIcon
            openWith.submenu?.addItem(item)
        }
        menu.addItem(openWith)
        menu.addItem(withTitle: "Toon in Finder", action: #selector(revealInFinder), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Hernoem", action: #selector(rename), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Verwijder uit bakje", action: #selector(removeFromShelf), keyEquivalent: "").target = self
        return menu
    }

    @objc func showActions(_ sender: NSButton) { popUp(actionsMenu(), under: sender) }
    override func menu(for event: NSEvent) -> NSMenu? { actionsMenu() }
}

final class GridView: NSView {
    override var isFlipped: Bool { true }
    var cells: [GridCell] = [] { didSet { needsLayout = true } }
    var list = false {
        didSet {
            cells.forEach { $0.setListStyle(list) }
            needsLayout = true
        }
    }
    var height: NSLayoutConstraint!
    var onLayout: () -> Void = {}

    override func layout() {
        super.layout()
        defer { onLayout() }
        let gap: CGFloat = list ? 2 : 6
        if list {
            for (i, cell) in cells.enumerated() {
                cell.frame = NSRect(x: 0, y: CGFloat(i) * (GridCell.rowHeight + gap), width: bounds.width, height: GridCell.rowHeight)
            }
            height.constant = max(0, CGFloat(cells.count) * (GridCell.rowHeight + gap) - gap)
            return
        }
        let s = GridCell.tileSize
        let cols = max(1, Int((bounds.width + gap) / (s.width + gap)))
        let used = CGFloat(cols) * s.width + CGFloat(cols - 1) * gap
        let inset = max(0, (bounds.width - used) / 2)
        for (i, cell) in cells.enumerated() {
            cell.frame = NSRect(x: inset + CGFloat(i % cols) * (s.width + gap),
                                y: CGFloat(i / cols) * (s.height + gap), width: s.width, height: s.height)
        }
        height.constant = max(0, CGFloat((cells.count + cols - 1) / cols) * (s.height + gap) - gap)
    }
}

final class ViewToggle: NSView {
    var onChange: (Bool) -> Void = { _ in }
    private var gridButton: RoundButton!
    private var listButton: RoundButton!

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = cg(Bak.knopZacht)
        layer?.cornerRadius = RoundButton.size / 2
        translatesAutoresizingMaskIntoConstraints = false
        gridButton = Bak.roundButton("square.grid.2x2", "Rasterweergave", self, #selector(pickGrid), size: 26)
        listButton = Bak.roundButton("list.bullet", "Lijstweergave", self, #selector(pickList), size: 26)
        [gridButton, listButton].forEach(addSubview)
        NSLayoutConstraint.activate([
            gridButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            gridButton.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            gridButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            listButton.leadingAnchor.constraint(equalTo: gridButton.trailingAnchor),
            listButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            listButton.topAnchor.constraint(equalTo: topAnchor, constant: 2),
        ])
    }

    required init?(coder: NSCoder) { nil }

    func select(list: Bool) {
        gridButton.base = list ? nil : Bak.kaart
        listButton.base = list ? Bak.kaart : nil
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        layer?.backgroundColor = cg(Bak.knopZacht)
    }

    @objc func pickGrid() { select(list: false); onChange(false) }
    @objc func pickList() { select(list: true); onChange(true) }
}

enum SortMode: String, CaseIterable {
    case added = "Toegevoegd op"
    case nameAsc = "Naam (A-Z)"
    case nameDesc = "Naam (Z-A)"
    case kind = "Soort"
    case size = "Grootte (grootste eerst)"
}

/// Finder zegt niet waar een gesleept bestand landt, dus na het slepen kijkt dit welke nieuwe bestanden met
/// dezelfde naam in een cloudmap (Google Drive, Dropbox, iCloud Drive) verschijnen en volgt hun upload.
@MainActor
final class UploadWatch {
    static let roots = ["~/Library/CloudStorage", "~/Library/Mobile Documents/com~apple~CloudDocs"]
        .map { NSString(string: $0).expandingTildeInPath }
        .filter { FileManager.default.fileExists(atPath: $0) }
    var onUpdate: (Double) -> Void = { _ in }
    var onEnd: (_ uploaded: Bool) -> Void = { _ in }
    private var names: Set<String> = []
    private var files: Set<String> = []
    private var live: [String: Progress] = [:]
    private var subscribers: [Any] = []
    private var stream: FSEventStreamRef?
    private var timer: Timer?
    private var deadline = Date()
    private var lastSeen = Date.distantPast

    func watch(_ dropped: [String]) {
        guard !Self.roots.isEmpty, !dropped.isEmpty else { return }
        names.formUnion(dropped)
        deadline = Date().addingTimeInterval(60)
        guard stream == nil else { return }
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passRetained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let callback: FSEventStreamCallback = { _, info, count, paths, _, _ in
            guard let info, let paths = unsafeBitCast(paths, to: NSArray.self) as? [String] else { return }
            let me = Unmanaged<UploadWatch>.fromOpaque(info).takeUnretainedValue()
            MainActor.assumeIsolated { paths.prefix(count).forEach(me.seen) }
        }
        guard let s = FSEventStreamCreate(nil, callback, &context, Self.roots as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.3,
                                          FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes))
        else { return Unmanaged.passUnretained(self).release() }
        stream = s
        FSEventStreamSetDispatchQueue(s, .main)
        FSEventStreamStart(s)
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
    }

    func stop() {
        guard let s = stream else { return }
        FSEventStreamStop(s)
        FSEventStreamInvalidate(s)
        FSEventStreamRelease(s)
        stream = nil
        Unmanaged.passUnretained(self).release()
        timer?.invalidate()
        subscribers.forEach(Progress.removeSubscriber)
        subscribers = []
        names = []
        files = []
        live = [:]
    }

    static func matches(_ path: String, _ names: Set<String>) -> Bool {
        guard let root = roots.first(where: { path.hasPrefix($0 + "/") }) else { return false }
        let parts = path.dropFirst(root.count + 1).split(separator: "/").map(String.init)
        return !parts.contains(".Trash") && !(parts.last ?? ".").hasPrefix(".") && parts.contains(where: names.contains)
    }

    private func seen(_ path: String) {
        guard Self.matches(path, names) else { return }
        lastSeen = Date()
        let url = URL(fileURLWithPath: path)
        // op dezelfde schijf (iCloud Drive) verplaatst Finder een map in één keer: dan komt er alleen een melding voor de map
        if (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
            let inside = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
            return (inside?.allObjects as? [URL] ?? []).forEach { follow($0) }
        }
        follow(url)
    }

    private func follow(_ url: URL) {
        let path = url.path
        guard !files.contains(path), (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true else { return }
        files.insert(path)
        subscribers.append(Progress.addSubscriber(forFileURL: url) { [weak self] p in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.live[path] = p } }
            return { DispatchQueue.main.async { MainActor.assumeIsolated { self?.live[path] = nil } } }
        })
    }

    private func tick() {
        guard !files.isEmpty else {
            if Date() > deadline { stop(); onEnd(false) }
            return
        }
        var total = 0.0, done = 0.0, all = true
        for path in files {
            guard let v = try? URL(fileURLWithPath: path).resourceValues(forKeys: [.fileSizeKey, .ubiquitousItemIsUploadedKey]) else {
                files.remove(path)
                continue
            }
            let size = Double(max(v.fileSize ?? 0, 1))
            total += size
            if v.ubiquitousItemIsUploaded == true { done += size } else {
                all = false
                done += size * min(max(live[path]?.fractionCompleted ?? 0, 0), 0.99)
            }
        }
        // een map komt bestand voor bestand binnen: pas klaar als er even niets nieuws meer bij komt
        if all, !files.isEmpty, Date().timeIntervalSince(lastSeen) > 3 {
            stop()
            onUpdate(1)
            onEnd(true)
        } else if total > 0 {
            onUpdate(done / total)
        }
    }
}

final class UploadRing: NSView {
    private let track = CAShapeLayer()
    private let arc = CAShapeLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        for l in [track, arc] {
            l.fillColor = nil
            l.lineWidth = 4
            l.lineCap = .round
            layer?.addSublayer(l)
        }
        arc.strokeEnd = 0
        paint()
    }

    required init?(coder: NSCoder) { nil }

    func set(_ fraction: Double) { arc.strokeEnd = CGFloat(fraction) }

    private func paint() {
        track.strokeColor = cg(Bak.tekst.withAlphaComponent(0.15))
        arc.strokeColor = cg(Bak.tekst)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        paint()
    }

    override func layout() {
        super.layout()
        let r = bounds.insetBy(dx: 3, dy: 3)
        // met de klok mee vanaf boven, zoals het cirkeltje in Finder
        var t = CGAffineTransform(translationX: r.midX, y: r.midY).rotated(by: .pi / 2).scaledBy(x: 1, y: -1)
        let path = CGPath(ellipseIn: r.offsetBy(dx: -r.midX, dy: -r.midY), transform: &t)
        for l in [track, arc] {
            l.frame = bounds
            l.path = path
        }
    }
}

final class ShelfView: NSView {
    static let compactSize = NSSize(width: 198, height: 207)
    static let expandedWidth: CGFloat = 418
    static let listTop: CGFloat = 420
    static let headerHeight: CGFloat = 46
    static let settingsChanged = Notification.Name("BakjeWeergave")
    var onClose: () -> Void = {}
    var onWillClose: ([(data: Data, name: String)]) -> Void = { _ in }
    var onChange: () -> Void = {}
    var onResize: (NSSize, Bool) -> Void = { _, _ in }
    private(set) var expanded = false
    private(set) var receiving = 0
    private var tiles: [TileView] = []
    private var selected: TileView? {
        didSet {
            oldValue?.selected = false
            selected?.selected = true
        }
    }

    var previewURLs: [URL] { tiles.map(\.url) }
    var bookmarks: [(data: Data, name: String)] {
        tiles.sorted { $0.added < $1.added }.compactMap { t in t.bookmark.map { (data: $0, name: t.url.lastPathComponent) } }
    }
    var previewStartIndex: Int { selected.flatMap { s in tiles.firstIndex { $0 === s } } ?? 0 }

    func previewFrame(for url: URL) -> NSRect {
        if expanded, let tile = tiles.first(where: { $0.url == url }), let frame = tile.iconFrameOnScreen { return frame }
        guard let window = pile.window else { return .zero }
        return window.convertToScreen(pile.convert(pile.bounds, to: nil))
    }
    private var sort = SortMode(rawValue: UserDefaults.standard.string(forKey: "sort") ?? "") ?? .added {
        didSet { UserDefaults.standard.set(sort.rawValue, forKey: "sort") }
    }
    private var listView = UserDefaults.standard.bool(forKey: "listView") {
        didSet { UserDefaults.standard.set(listView, forKey: "listView") }
    }
    private let compact = NSView()
    private let full = NSView()
    private let pile = PileView()
    private let hint = Bak.label("Sleep bestanden hierheen", Bak.label, Bak.tekstZacht)
    private let hintIcon = NSImageView(image: NSImage(systemSymbolName: "arrow.down.doc", accessibilityDescription: nil)?
        .withSymbolConfiguration(.init(pointSize: 36, weight: .light)) ?? NSImage())
    private let drop = DropOverlay()
    private let ring = UploadRing()
    private let upload = UploadWatch()
    private var uploaded: Double?
    private let count = ClickPill()
    private let titleCount = Bak.label("", Bak.label)
    private let titleSize = Bak.label("", Bak.label, Bak.tekstZacht)
    private let titleStack = NSStackView()
    private let surface = Bak.box(Bak.kaart, radius: 10)
    private let scroll = NSScrollView()
    private let thumb = Bak.box(Bak.tekst.withAlphaComponent(0.18), radius: 2)
    private let grid = GridView()
    private let toggle = ViewToggle()
    private let grabber = Bak.box(Bak.tekst.withAlphaComponent(0.18), radius: 2.5)
    private var closeButton: NSButton!
    private var backButton: NSButton!
    private var sortButton: NSButton!
    private var shareButton: NSButton!
    private var menuButton: NSButton!

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        paint()
        layer?.cornerRadius = 20
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        registerForDraggedTypes(NSPasteboard.fileTypes)

        closeButton = Bak.roundButton("xmark", "Sluit bakje", self, #selector(closeShelf))
        backButton = Bak.roundButton("chevron.left", "Terug", self, #selector(collapse))
        sortButton = Bak.roundButton("arrow.up.arrow.down", "Sorteer", self, #selector(showSort(_:)))
        shareButton = Bak.roundButton("square.and.arrow.up", "Deel", self, #selector(share(_:)))
        menuButton = Bak.roundButton("ellipsis", "Meer", self, #selector(showMenu(_:)))
        toggle.select(list: listView)
        toggle.onChange = { [weak self] list in
            self?.listView = list
            NotificationCenter.default.post(name: Self.settingsChanged, object: nil)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(syncSettings), name: Self.settingsChanged, object: nil)
        titleStack.orientation = .horizontal
        titleStack.alignment = .firstBaseline
        titleStack.spacing = 6
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        [titleCount, titleSize].forEach {
            $0.lineBreakMode = .byTruncatingTail
            $0.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            titleStack.addArrangedSubview($0)
        }
        grabber.alphaValue = 0

        [compact, full].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }
        let tools = NSStackView(views: [toggle, sortButton, shareButton, menuButton])
        tools.spacing = 8
        tools.translatesAutoresizingMaskIntoConstraints = false
        [closeButton, backButton, tools, titleStack, grabber, drop].forEach(addSubview)
        drop.isHidden = true

        pile.translatesAutoresizingMaskIntoConstraints = false
        pile.urls = { [weak self] in
            self?.reconcile()
            return self?.tiles.map(\.url) ?? []
        }
        pile.onDropped = { [weak self] in
            guard let self else { return }
            self.upload.watch(self.tiles.map(\.url.lastPathComponent))
            self.clear()
        }
        upload.onUpdate = { [weak self] in
            self?.uploaded = $0
            self?.showUpload()
        }
        upload.onEnd = { [weak self] ok in
            guard let self else { return }
            guard ok else {
                self.uploaded = nil
                return self.showUpload()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, self.uploaded == 1 else { return }
                    self.uploaded = nil
                    if self.tiles.isEmpty { self.closeShelf() } else { self.showUpload() }
                }
            }
        }
        pile.onClick = { [weak self] in self?.expand() }
        count.onClick = { [weak self] in self?.expand() }
        hintIcon.translatesAutoresizingMaskIntoConstraints = false
        hintIcon.contentTintColor = Bak.tekst
        hintIcon.unregisterDraggedTypes()
        [pile, hint, hintIcon, ring, count].forEach(compact.addSubview)

        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.hasVerticalScroller = false
        scroll.drawsBackground = false
        scroll.contentView.postsBoundsChangedNotifications = true
        scroll.contentView.postsFrameChangedNotifications = true
        for name in [NSView.boundsDidChangeNotification, NSView.frameDidChangeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(placeThumb), name: name, object: scroll.contentView)
        }
        thumb.translatesAutoresizingMaskIntoConstraints = true
        grid.onLayout = { [weak self] in self?.placeThumb() }
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.height = grid.heightAnchor.constraint(equalToConstant: 0)
        grid.list = listView
        scroll.documentView = grid
        full.addSubview(surface)
        surface.addSubview(scroll)
        surface.addSubview(thumb)

        let h = Self.headerHeight
        NSLayoutConstraint.activate([
            grabber.widthAnchor.constraint(equalToConstant: 36),
            grabber.heightAnchor.constraint(equalToConstant: 5),
            grabber.centerXAnchor.constraint(equalTo: centerXAnchor),
            grabber.topAnchor.constraint(equalTo: topAnchor, constant: 6),

            closeButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            closeButton.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            backButton.leadingAnchor.constraint(equalTo: closeButton.leadingAnchor),
            backButton.topAnchor.constraint(equalTo: closeButton.topAnchor),
            tools.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            tools.topAnchor.constraint(equalTo: closeButton.topAnchor),
            titleStack.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 8),
            titleStack.centerYAnchor.constraint(equalTo: backButton.centerYAnchor),
            titleStack.trailingAnchor.constraint(lessThanOrEqualTo: tools.leadingAnchor, constant: -8),
            drop.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            drop.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            drop.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            drop.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),

            compact.topAnchor.constraint(equalTo: topAnchor, constant: h),
            compact.centerXAnchor.constraint(equalTo: centerXAnchor),
            compact.widthAnchor.constraint(equalToConstant: Self.compactSize.width),
            compact.heightAnchor.constraint(equalToConstant: Self.compactSize.height - h),
            full.topAnchor.constraint(equalTo: topAnchor, constant: h),
            full.centerXAnchor.constraint(equalTo: centerXAnchor),
            full.widthAnchor.constraint(equalToConstant: Self.expandedWidth),
            full.bottomAnchor.constraint(equalTo: bottomAnchor),

            pile.leadingAnchor.constraint(equalTo: compact.leadingAnchor, constant: 12),
            pile.trailingAnchor.constraint(equalTo: compact.trailingAnchor, constant: -12),
            pile.topAnchor.constraint(equalTo: compact.topAnchor),
            pile.bottomAnchor.constraint(equalTo: count.topAnchor, constant: -10),
            hintIcon.centerXAnchor.constraint(equalTo: centerXAnchor),
            hintIcon.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -8),
            ring.centerXAnchor.constraint(equalTo: hintIcon.centerXAnchor),
            ring.centerYAnchor.constraint(equalTo: hintIcon.centerYAnchor, constant: -8),
            ring.widthAnchor.constraint(equalToConstant: 44),
            ring.heightAnchor.constraint(equalToConstant: 44),
            hint.centerXAnchor.constraint(equalTo: centerXAnchor),
            hint.topAnchor.constraint(equalTo: hintIcon.bottomAnchor, constant: 10),
            count.centerXAnchor.constraint(equalTo: compact.centerXAnchor),
            count.bottomAnchor.constraint(equalTo: compact.bottomAnchor, constant: -16),

            surface.leadingAnchor.constraint(equalTo: full.leadingAnchor, constant: 16),
            surface.trailingAnchor.constraint(equalTo: full.trailingAnchor, constant: -16),
            surface.topAnchor.constraint(equalTo: full.topAnchor, constant: 12),
            surface.bottomAnchor.constraint(equalTo: full.bottomAnchor, constant: -16),
            scroll.leadingAnchor.constraint(equalTo: surface.leadingAnchor, constant: 6),
            scroll.trailingAnchor.constraint(equalTo: surface.trailingAnchor, constant: -6),
            scroll.topAnchor.constraint(equalTo: surface.topAnchor, constant: 6),
            scroll.bottomAnchor.constraint(equalTo: surface.bottomAnchor, constant: -6),
            grid.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            grid.height,
        ])
        full.isHidden = true
        applyChrome()
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func paint() {
        layer?.backgroundColor = cg(Bak.vlak)
        layer?.borderColor = cg(Bak.rand)
        layer?.borderWidth = donker ? 1 : 0
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        paint()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackHover()
    }

    override func mouseEntered(with event: NSEvent) {
        grabber.animator().alphaValue = 1
        reconcile()
    }
    override func mouseExited(with event: NSEvent) { grabber.animator().alphaValue = 0 }

    private func applyChrome() {
        closeButton.isHidden = expanded
        backButton.isHidden = !expanded
        titleStack.isHidden = !expanded
        toggle.isHidden = !expanded
        sortButton.isHidden = !expanded || tiles.count < 2
        shareButton.isHidden = tiles.isEmpty
        menuButton.isHidden = tiles.isEmpty
    }

    var expandedSize: NSSize {
        layoutSubtreeIfNeeded()
        return NSSize(width: Self.expandedWidth, height: Self.headerHeight + 12 + min(max(grid.height.constant, 40) + 12, Self.listTop) + 16)
    }

    func setExpanded(_ on: Bool, animated: Bool = true) {
        guard on != expanded else { return }
        expanded = on
        applyChrome()
        full.isHidden = !on
        compact.isHidden = on
        onResize(on ? expandedSize : Self.compactSize, animated)
    }

    private func fitHeight() {
        if expanded { onResize(expandedSize, true) }
    }

    @objc private func placeThumb() {
        let visible = scroll.contentView.bounds.height, content = grid.height.constant, card = surface.bounds.height
        thumb.isHidden = content <= visible + 1
        guard !thumb.isHidden else { return }
        let h = max(card * visible / content, 24), room = card - h - 12
        let f = min(max(scroll.contentView.bounds.minY / (content - visible), 0), 1)
        thumb.frame = NSRect(x: surface.bounds.width - 8, y: card - 6 - room * f - h, width: 4, height: h)
    }

    @objc private func syncSettings() {
        let defaults = UserDefaults.standard
        let pickedSort = SortMode(rawValue: defaults.string(forKey: "sort") ?? "") ?? .added
        let pickedList = defaults.bool(forKey: "listView")
        if pickedSort != sort {
            sort = pickedSort
            sortItems()
        }
        if pickedList != grid.list {
            toggle.select(list: pickedList)
            listView = pickedList
            grid.list = pickedList
            fitHeight()
        }
    }

    @objc func expand() { if !tiles.isEmpty { setExpanded(true) } }
    @objc func collapse() { setExpanded(false) }

    private func refresh() {
        let n = tiles.count
        showUpload()
        pile.isHidden = n == 0
        pile.show(tiles.sorted { $0.added > $1.added }.map(\.url))
        count.isHidden = n == 0
        count.set("\(Bak.count(n))  ›", fill: Bak.lime)
        count.clickable = n > 0
        titleCount.stringValue = Bak.count(n)
        showSize()
        if expanded && n == 0 { setExpanded(false) }
        applyChrome()
        fitHeight()
        onChange()
    }

    private func showUpload() {
        let empty = tiles.isEmpty
        hint.isHidden = !empty
        hintIcon.isHidden = !empty || uploaded != nil
        ring.isHidden = !empty || uploaded == nil
        ring.set(uploaded ?? 0)
        hint.stringValue = uploaded.map { $0 >= 1 ? "Geüpload" : "Uploaden… \(Int($0 * 100))%" } ?? "Sleep bestanden hierheen"
    }

    private func showSize() {
        let sizes = tiles.map(\.bytes)
        titleSize.stringValue = sizes.contains(nil) ? "" : Bak.bytes(sizes.reduce(0) { $0 + ($1 ?? 0) })
    }

    private func layoutCells() {
        grid.cells = tiles
        grid.list = listView
    }

    func add(_ urls: [URL]) {
        for url in urls where !tiles.contains(where: { $0.url == url }) {
            let tile = TileView(url: url)
            tile.onDropped = { [weak self] in
                self?.upload.watch([$0.url.lastPathComponent])
                self?.remove($0)
            }
            tile.onRemove = { [weak self] in self?.remove($0) }
            tile.onRenamed = { [weak self] in
                self?.sortItems()
                self?.onChange()
            }
            tile.onSelect = { [weak self] in self?.selected = $0 }
            tile.onSized = { [weak self] in self?.showSize() }
            tiles.append(tile)
            grid.addSubview(tile)
        }
        sortItems()
        refresh()
    }

    func take(_ pasteboard: NSPasteboard) -> Bool {
        let urls = pasteboard.fileURLs
        if !urls.isEmpty {
            add(urls)
            return true
        }
        let promises = pasteboard.promises
        guard !promises.isEmpty else { return false }
        let folder = Store.received.appendingPathComponent(UUID().uuidString, isDirectory: true)
        guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else { return false }
        for promise in promises {
            receiving += max(1, promise.fileTypes.count)
            promise.receivePromisedFiles(atDestination: folder, options: [:], operationQueue: Store.promises) { url, error in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { [weak self] in
                        guard let self else { return }
                        self.receiving = max(0, self.receiving - 1)
                        if error == nil { self.add([url]) } else { NSSound.beep() }
                    }
                }
            }
        }
        return true
    }

    @discardableResult func reconcile() -> [String] {
        let gone = tiles.filter { !$0.relocate() }
        gone.forEach(remove)
        return gone.map(\.url.lastPathComponent)
    }

    private func remove(_ tile: TileView) {
        if selected === tile { selected = nil }
        Thumbs.cache.removeObject(forKey: tile.url as NSURL)
        tile.removeFromSuperview()
        tiles.removeAll { $0 === tile }
        layoutCells()
        refresh()
    }

    @objc private func clear() {
        selected = nil
        tiles.forEach {
            Thumbs.cache.removeObject(forKey: $0.url as NSURL)
            $0.removeFromSuperview()
        }
        tiles = []
        layoutCells()
        refresh()
    }

    @objc func closeShelf() {
        upload.stop()
        uploaded = nil
        onWillClose(bookmarks)
        clear()
        onClose()
    }

    private func sortItems() {
        let key: (TileView) -> String = { $0.url.lastPathComponent }
        let byName: (TileView, TileView) -> Bool = { key($0).localizedStandardCompare(key($1)) == .orderedAscending }
        switch sort {
        case .added:
            tiles.sort { $0.added > $1.added }
        case .nameAsc:
            tiles.sort(by: byName)
        case .nameDesc:
            tiles.sort { byName($1, $0) }
        case .kind:
            tiles.sort {
                let (a, b) = ($0.url.pathExtension.lowercased(), $1.url.pathExtension.lowercased())
                return a == b ? byName($0, $1) : a < b
            }
        case .size:
            tiles.sort { ($0.bytes ?? 0) == ($1.bytes ?? 0) ? byName($0, $1) : ($0.bytes ?? 0) > ($1.bytes ?? 0) }
        }
        layoutCells()
    }

    @objc func pickSort(_ sender: NSMenuItem) {
        guard let mode = sender.representedObject as? String, let picked = SortMode(rawValue: mode) else { return }
        sort = picked
        sortItems()
        NotificationCenter.default.post(name: Self.settingsChanged, object: nil)
    }

    @objc func showSort(_ sender: NSButton) {
        let menu = NSMenu()
        menu.addItem(.sectionHeader(title: "Sorteer op"))
        for mode in SortMode.allCases {
            let item = NSMenuItem(title: mode.rawValue, action: #selector(pickSort(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mode.rawValue
            item.state = mode == sort ? .on : .off
            menu.addItem(item)
        }
        popUp(menu, under: sender)
    }

    private var zipping = false

    @objc func zipAll() {
        guard !zipping else { return }
        let gone = reconcile()
        guard gone.isEmpty else {
            NSApp.activate()
            let alert = NSAlert()
            alert.messageText = "Niets gecomprimeerd"
            alert.informativeText = "Niet meer gevonden: \(gone.joined(separator: ", ")). Het bakje is bijgewerkt."
            alert.runModal()
            return
        }
        let urls = previewURLs
        guard !urls.isEmpty else { return }
        zipping = true
        count.set("Comprimeren…", fill: .clear, color: Bak.tekstZacht)
        count.clickable = false
        Zipper.zip(urls) { [weak self] result in
            guard let self else { return }
            self.zipping = false
            switch result {
            case .success(let zip):
                self.tiles.filter { urls.contains($0.url) }.forEach(self.remove)
                self.add([zip])
            case .failure(let error):
                self.refresh()
                NSApp.activate()
                NSAlert(error: error).runModal()
            }
        }
    }

    @objc func trashAll() {
        reconcile()
        guard !tiles.isEmpty else { return }
        if tiles.count > 1 || tiles.contains(where: \.isFolder) {
            NSApp.activate()
            let alert = NSAlert()
            alert.messageText = tiles.count == 1 ? "“\(tiles[0].url.lastPathComponent)” naar de prullenmand verplaatsen?"
                : "Alle \(tiles.count) naar de prullenmand verplaatsen?"
            alert.informativeText = "Dit verplaatst de bestanden zelf, niet alleen wat er in het bakje ligt."
            alert.addButton(withTitle: "Verplaats naar prullenmand")
            alert.addButton(withTitle: "Annuleer")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
        }
        NSWorkspace.shared.recycle(previewURLs) { trashed, error in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { [weak self] in
                    guard let self else { return }
                    self.tiles.filter { trashed[$0.url] != nil }.forEach(self.remove)
                    if !trashed.isEmpty {
                        NSSound(contentsOfFile: "/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/finder/move to trash.aif",
                                byReference: true)?.play()
                    }
                    if error != nil { NSSound.beep() }
                }
            }
        }
    }

    @objc func revealAll() { NSWorkspace.shared.activateFileViewerSelecting(tiles.map(\.url)) }

    @objc func share(_ sender: NSButton) {
        reconcile()
        guard !tiles.isEmpty else { return NSSound.beep() }
        NSApp.activate()
        NSSharingServicePicker(items: previewURLs).show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
    }

    @objc func showMenu(_ sender: NSButton) {
        let menu = NSMenu()
        if !tiles.isEmpty {
            let zipTitle = tiles.count == 1 ? "Comprimeer tot zip" : "Comprimeer \(tiles.count) bestanden tot zip"
            let zipItem = NSMenuItem(title: zipTitle, action: zipping ? nil : #selector(zipAll), keyEquivalent: "")
            zipItem.target = self
            menu.addItem(zipItem)
            menu.addItem(withTitle: "Toon alles in Finder", action: #selector(revealAll), keyEquivalent: "").target = self
            menu.addItem(withTitle: "Maak bakje leeg", action: #selector(clear), keyEquivalent: "").target = self
            menu.addItem(.separator())
            let trashTitle = tiles.count == 1 ? "Verplaats naar prullenmand" : "Verplaats alle \(tiles.count) naar prullenmand"
            menu.addItem(withTitle: trashTitle, action: #selector(trashAll), keyEquivalent: "").target = self
        }
        popUp(menu, under: sender)
    }

    private func highlight(_ on: Bool) {
        drop.set(tiles.isEmpty ? "Laat los" : "Laat los om toe te voegen")
        drop.isHidden = !on
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let op = sender.shelfOperation
        if !op.isEmpty { highlight(true) }
        return op
    }

    override func draggingExited(_ sender: NSDraggingInfo?) { highlight(false) }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        highlight(false)
        return take(sender.draggingPasteboard)
    }
}

final class NotchView: NSView {
    static let pad: CGFloat = 28
    var onDrop: (NSPasteboard) -> Bool = { _ in false }
    var notchFill: NSColor = .black { didSet { base.fillColor = notchFill.cgColor } }
    var notchLocal: CGRect = .zero { didSet { needsLayout = true } }
    private let base = CAShapeLayer()
    private let lit = CAShapeLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        base.fillColor = notchFill.cgColor
        lit.fillColor = Bak.lime.cgColor
        lit.shadowColor = Bak.lime.cgColor
        lit.shadowOffset = .zero
        lit.shadowRadius = 14
        lit.shadowOpacity = 1
        lit.opacity = 0
        layer?.addSublayer(base)
        layer?.addSublayer(lit)
        registerForDraggedTypes(NSPasteboard.fileTypes)
    }

    required init?(coder: NSCoder) { nil }

    static func frame(around notch: NSRect) -> NSRect {
        let x = (notch.minX - pad).rounded(.down), y = (notch.minY - pad).rounded(.down)
        return NSRect(x: x, y: y, width: (notch.maxX + pad).rounded(.up) - x, height: notch.maxY.rounded(.up) - y)
    }

    static func ring(_ notch: CGRect) -> CGRect {
        CGRect(x: notch.minX - 3, y: notch.minY - 3, width: notch.width + 6, height: notch.height + 3)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        base.path = Bak.roundedBottom(notchLocal, 12)
        lit.path = Bak.roundedBottom(Self.ring(notchLocal), 15)
        CATransaction.commit()
    }

    private func light(_ on: Bool) {
        CATransaction.begin()
        CATransaction.setAnimationDuration(on ? 0.15 : 0.25)
        lit.opacity = on ? 1 : 0
        CATransaction.commit()
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let op = sender.shelfOperation
        if !op.isEmpty { light(true) }
        return op
    }

    override func draggingExited(_ sender: NSDraggingInfo?) { light(false) }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        light(false)
        return onDrop(sender.draggingPasteboard)
    }
}

struct ShakeDetector {
    var minSwing: CGFloat = 40
    var window: TimeInterval = 0.8
    var reversalsNeeded = 3
    private var lastX: CGFloat = 0
    private var swingStart: CGFloat = 0
    private var direction: CGFloat = 0
    private var reversals: [TimeInterval] = []

    mutating func reset(at x: CGFloat) {
        lastX = x
        swingStart = x
        direction = 0
        reversals = []
    }

    mutating func feed(x: CGFloat, time: TimeInterval) -> Bool {
        let d: CGFloat = x > lastX ? 1 : (x < lastX ? -1 : direction)
        if d != direction {
            if direction != 0, abs(lastX - swingStart) >= minSwing { reversals.append(time) }
            swingStart = lastX
            direction = d
        }
        lastX = x
        reversals.removeAll { time - $0 > window }
        guard reversals.count >= reversalsNeeded else { return false }
        reversals = []
        return true
    }
}

@MainActor
final class ShelfController: NSObject, NSWindowDelegate {
    static let margin: CGFloat = 18
    let panel = BakjePanel(
        contentRect: NSRect(x: 0, y: 0, width: ShelfView.compactSize.width + 2 * ShelfController.margin,
                            height: ShelfView.compactSize.height + 2 * ShelfController.margin),
        styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered, defer: false)
    let shelf = ShelfView()
    var onClosed: (ShelfController) -> Void = { _ in }
    var onWillClose: ([(data: Data, name: String)]) -> Void = { _ in }
    var onChange: () -> Void = {}
    var onItems: () -> Void = {}
    var onSpace: (ShelfController) -> Bool = { _ in false }

    override init() {
        super.init()
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.sharingType = .none
        panel.delegate = self
        let container = NSView()
        panel.contentView = container
        panel.onSpace = { [weak self] in
            guard let self else { return false }
            return self.onSpace(self)
        }
        container.addSubview(shelf)
        shelf.frame = container.bounds.insetBy(dx: Self.margin, dy: Self.margin)
        shelf.autoresizingMask = [.width, .height]
        shelf.onClose = { [weak self] in self?.dismiss() }
        shelf.onResize = { [weak self] size, animated in self?.resize(to: size, animated: animated) }
        shelf.onChange = { [weak self] in
            self?.onChange()
            self?.onItems()
        }
        shelf.onWillClose = { [weak self] items in self?.onWillClose(items) }
    }

    func windowDidMove(_ notification: Notification) { onChange() }

    var isEmpty: Bool { shelf.previewURLs.isEmpty && shelf.receiving == 0 }
    var cardFrame: NSRect { panel.frame.insetBy(dx: Self.margin, dy: Self.margin) }

    func resize(to size: NSSize, animated: Bool) {
        let f = panel.frame
        let target = NSRect(x: f.midX - size.width / 2, y: f.maxY - Self.margin - size.height,
                            width: size.width, height: size.height).insetBy(dx: -Self.margin, dy: -Self.margin)
        guard target != f else { return }
        panel.setFrame(target, display: true, animate: animated && panel.isVisible)
        restoreShadow()
    }

    func restoreShadow() {
        panel.hasShadow = true
        panel.invalidateShadow()
    }

    func show(at card: NSRect) {
        panel.setFrame(card.insetBy(dx: -Self.margin, dy: -Self.margin), display: true)
        panel.orderFrontRegardless()
    }

    func present(_ card: NSRect, from pivot: CGPoint) {
        panel.setFrame(card.insetBy(dx: -Self.margin, dy: -Self.margin), display: true)
        panel.alphaValue = 0
        panel.hasShadow = false
        panel.orderFrontRegardless()
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            MainActor.assumeIsolated { self?.restoreShadow() }
        }
        defer { CATransaction.commit() }
        if let layer = shelf.layer {
            var start = CATransform3DMakeTranslation(pivot.x, pivot.y, 0)
            start = CATransform3DScale(start, 0.6, 0.6, 1)
            start = CATransform3DTranslate(start, -pivot.x, -pivot.y, 0)
            let pop = CASpringAnimation(keyPath: "transform")
            pop.fromValue = start
            pop.toValue = CATransform3DIdentity
            pop.mass = 1
            pop.stiffness = 320
            pop.damping = 20
            pop.duration = pop.settlingDuration
            layer.add(pop, forKey: "pop")
        }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            panel.animator().alphaValue = 1
        }
    }

    func dismiss() {
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.18
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.panel.orderOut(nil)
                self.panel.alphaValue = 1
                self.onClosed(self)
            }
        })
    }
}

@MainActor
final class Bakje: NSObject, NSWindowDelegate, NSDraggingDestination,
    @preconcurrency QLPreviewPanelDataSource, @preconcurrency QLPreviewPanelDelegate {
    let notch = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let notchView = NotchView()
    var notchRect = NSRect.zero
    var shelves: [ShelfController] = []
    var previewShelf: ShelfController?
    var shake = ShakeDetector()
    var shakeY = ShakeDetector()
    var dragChangeCount = 0
    var shookThisDrag = false
    weak var shakeShelf: ShelfController?
    var restoring = false
    var launchedAtLogin = false
    var statusItem: NSStatusItem?
    var monitor: Any?
    var herstelIcoon: () -> Void = {}
    var on: Bool { monitor != nil }
    var screenshotWatch: DispatchSourceFileSystemObject?
    var screenshotSeen: Set<String> = []
    weak var screenshotShelf: ShelfController?

    func checkLogin() {
        let event = NSAppleEventManager.shared().currentAppleEvent
        launchedAtLogin = event?.eventID == AEEventID(kAEOpenApplication)
            && event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
            || consoleLogin().map { Date().timeIntervalSince($0) < 60 } == true
    }

    func start() {
        guard !on else { return }
        notch.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1)
        notch.backgroundColor = .clear
        notch.isOpaque = false
        notch.hasShadow = false
        notch.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        notch.contentView = notchView
        notchView.onDrop = { [weak self] pasteboard in
            guard let self, pasteboard.hasFiles else { return false }
            return self.newShelfUnderNotch([]).shelf.take(pasteboard)
        }
        placeNotch()
        notch.orderFrontRegardless()
        NotificationCenter.default.addObserver(
            self, selector: #selector(placeNotch), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            MainActor.assumeIsolated { self?.trackShake(event) }
        }

        statusItem?.button?.window?.registerForDraggedTypes(NSPasteboard.fileTypes)
        statusItem?.button?.window?.delegate = self

        restore()
        launchedAtLogin = false
        watchScreenshots()
    }

    static func screenshotFolder() -> URL {
        let location = CFPreferencesCopyAppValue("location" as CFString, "com.apple.screencapture" as CFString) as? String
        return location.map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
            ?? FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
    }

    static func visibleFiles(in folder: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { !$0.hasPrefix(".") }
    }

    // Watches the folder itself: Spotlight hides Desktop files from apps without Desktop access, and never asks for it
    func watchScreenshots() {
        screenshotWatch?.cancel()
        screenshotWatch = nil
        guard on, UserDefaults.standard.bool(forKey: "screenshots") else { return }
        let folder = Self.screenshotFolder()
        screenshotSeen = Set(Self.visibleFiles(in: folder))
        let fd = Darwin.open(folder.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
        source.setEventHandler { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MainActor.assumeIsolated { self?.screenshotsAdded(in: folder) } }
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        screenshotWatch = source
    }

    func screenshotsAdded(in folder: URL) {
        let new = Self.visibleFiles(in: folder).filter { !screenshotSeen.contains($0) }.map { folder.appendingPathComponent($0) }
            .filter { getxattr($0.path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0) > 0 }
        screenshotSeen.formUnion(new.map(\.lastPathComponent))
        let urls = new.map { url -> URL in
            let folder = Store.received.appendingPathComponent(UUID().uuidString, isDirectory: true)
            let moved = folder.appendingPathComponent(url.lastPathComponent)
            guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil,
                  (try? FileManager.default.moveItem(at: url, to: moved)) != nil else { return url }
            return moved
        }
        guard !urls.isEmpty else { return }
        if let c = screenshotShelf, shelves.contains(where: { $0 === c }) {
            c.shelf.add(urls)
            save()
        } else {
            screenshotShelf = newShelfUnderIcon(urls)
        }
    }

    func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        NotificationCenter.default.removeObserver(self, name: NSApplication.didChangeScreenParametersNotification, object: nil)
        screenshotWatch?.cancel()
        screenshotWatch = nil
        notch.orderOut(nil)
        statusItem?.button?.window?.unregisterDraggedTypes()
        shelves.forEach { $0.panel.orderOut(nil) }
        shelves = []
        previewShelf = nil
        if QLPreviewPanel.sharedPreviewPanelExists() { QLPreviewPanel.shared()?.orderOut(nil) }
    }

    func makeShelf() -> ShelfController {
        let c = ShelfController()
        c.onClosed = { [weak self] closed in
            self?.shelves.removeAll { $0 === closed }
            if self?.previewShelf === closed { self?.previewShelf = nil }
            self?.save()
            self?.syncPreview()
        }
        c.onChange = { [weak self] in self?.save() }
        c.onItems = { [weak self, weak c] in if c != nil, self?.previewShelf === c { self?.syncPreview() } }
        c.onWillClose = { [weak self] items in self?.remember(items) }
        c.onSpace = { [weak self] c in self?.togglePreview(for: c) ?? false }
        shelves.append(c)
        return c
    }

    func compactCard(topCenter: NSPoint) -> NSRect {
        let s = ShelfView.compactSize
        return NSRect(x: topCenter.x - s.width / 2, y: topCenter.y - s.height, width: s.width, height: s.height)
    }

    func cascade(_ card: NSRect) -> NSRect {
        let others = shelves.filter(\.panel.isVisible).map(\.cardFrame)
        let screen = NSScreen.screens.first { $0.frame.intersects(card) }?.visibleFrame ?? card
        var r = card
        while let hit = others.first(where: { $0.intersects(r) }) {
            r.origin.x = hit.maxX + 12
            if r.maxX > screen.maxX { break }
        }
        guard r.maxX > screen.maxX else { return r }
        r = card
        while others.contains(where: { abs($0.minX - r.minX) < 4 && abs($0.maxY - r.maxY) < 4 }), r.minY - 24 > screen.minY {
            r = r.offsetBy(dx: 24, dy: -24)
        }
        return r
    }

    @discardableResult func newShelf(_ urls: [URL], card: NSRect, pivot: CGPoint) -> ShelfController {
        let c = makeShelf()
        c.present(cascade(card), from: pivot)
        if !urls.isEmpty { c.shelf.add(urls) }
        return c
    }

    @discardableResult func newShelfCentered(_ urls: [URL]) -> ShelfController {
        let m = NSEvent.mouseLocation
        let v = (NSScreen.screens.first(where: { $0.frame.contains(m) }) ?? NSScreen.main)?.visibleFrame ?? .zero
        let s = ShelfView.compactSize
        return newShelf(urls, card: NSRect(x: v.midX - s.width / 2, y: v.midY - s.height / 2, width: s.width, height: s.height),
                        pivot: CGPoint(x: s.width / 2, y: s.height / 2))
    }

    @discardableResult func newShelfUnderIcon(_ urls: [URL]) -> ShelfController {
        guard let icon = statusItem?.button?.window, let screen = icon.screen else { return newShelfCentered(urls) }
        let v = screen.visibleFrame
        let s = ShelfView.compactSize
        let x = min(max(icon.frame.midX, v.minX + 8 + s.width / 2), v.maxX - 8 - s.width / 2)
        return newShelf(urls, card: compactCard(topCenter: NSPoint(x: x, y: v.maxY - 8)),
                        pivot: CGPoint(x: icon.frame.midX - (x - s.width / 2), y: s.height))
    }

    func newShelfUnderNotch(_ urls: [URL]) -> ShelfController {
        let top = (notch.screen ?? NSScreen.main)?.visibleFrame.maxY ?? 0
        let s = ShelfView.compactSize
        return newShelf(urls, card: compactCard(topCenter: NSPoint(x: notchRect.midX, y: top - 8)),
                        pivot: CGPoint(x: s.width / 2, y: s.height))
    }

    func save() {
        guard on, !restoring else { return }
        let data: [[String: Any]] = shelves.map { c in
            ["frame": NSStringFromRect(c.cardFrame), "items": c.shelf.bookmarks.map(\.data)]
        }.filter { ($0["items"] as? [Data])?.isEmpty == false }
        UserDefaults.standard.set(data, forKey: "shelves")
    }

    func resolve(_ bookmarks: [Data]) -> [(data: Data, url: URL)] {
        bookmarks.compactMap { data in resolveBookmark(data).map { (data: data, url: $0.url) } }
    }

    @objc func clearRecent() { recent = [] }

    var recent: [[String: Any]] {
        get { UserDefaults.standard.array(forKey: "recent") as? [[String: Any]] ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: "recent") }
    }

    static func trimmed(_ list: [[String: Any]]) -> [[String: Any]] {
        var closed = 0
        return list.filter { entry in
            if entry["login"] as? Bool == true { return true }
            closed += 1
            return closed <= 5
        }
    }

    func remember(_ items: [(data: Data, name: String)], atLogin: Bool = false) {
        guard !items.isEmpty else { return }
        var entry: [String: Any] = ["items": items.map(\.data), "names": items.map(\.name), "date": Date()]
        if atLogin { entry["login"] = true }
        recent = Self.trimmed([entry] + recent)
    }

    @objc func reopenRecent(_ sender: NSMenuItem) {
        guard let i = sender.representedObject as? Int, recent.indices.contains(i) else { return }
        var list = recent
        let urls = resolve(list[i]["items"] as? [Data] ?? []).map(\.url)
        guard !urls.isEmpty else { return NSSound.beep() }
        list.remove(at: i)
        recent = list
        newShelfUnderIcon(urls)
    }

    func restore() {
        restoring = true
        let saved = UserDefaults.standard.array(forKey: "shelves") as? [[String: Any]] ?? []
        for entry in saved {
            let found = resolve(entry["items"] as? [Data] ?? [])
            guard !found.isEmpty, let frame = (entry["frame"] as? String).map(NSRectFromString) else { continue }
            if launchedAtLogin {
                remember(found.map { (data: $0.data, name: $0.url.lastPathComponent) }, atLogin: true)
                continue
            }
            var card = compactCard(topCenter: NSPoint(x: frame.midX, y: frame.maxY))
            if !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(card) }), let screen = notch.screen ?? NSScreen.main {
                card = compactCard(topCenter: NSPoint(x: notchRect.midX, y: screen.visibleFrame.maxY - 8))
            }
            let c = makeShelf()
            c.shelf.add(found.map(\.url))
            c.show(at: cascade(card))
        }
        restoring = false
        save()
        cleanUp()
    }

    func cleanUp() {
        let keep = shelves.flatMap(\.shelf.previewURLs) + recent.flatMap { resolve($0["items"] as? [Data] ?? []).map(\.url) }
        for folder in [Store.archive, Store.received] {
            for orphan in Store.orphans(in: folder, keep: keep) { try? FileManager.default.trashItem(at: orphan, resultingItemURL: nil) }
        }
    }

    func addItems(to menu: NSMenu) {
        menu.addItem(withTitle: "Nieuw bakje", action: #selector(openShelf), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Nieuw bakje uit klembord", action: #selector(shelfFromClipboard), keyEquivalent: "").target = self
        if !shelves.isEmpty {
            menu.addItem(withTitle: shelves.count == 1 ? "Sluit bakje" : "Sluit alle \(shelves.count) bakjes",
                         action: #selector(closeAll), keyEquivalent: "").target = self
        }
        let recents = recent
        if !recents.isEmpty {
            let hoofd = menu
            let menu = NSMenu()
            hoofd.addItem(withTitle: "Recente bakjes", action: nil, keyEquivalent: "").submenu = menu
            let when = RelativeDateTimeFormatter()
            when.locale = Locale(identifier: "nl_NL")
            when.dateTimeStyle = .named
            for (i, entry) in recents.enumerated() {
                let names = entry["names"] as? [String] ?? []
                let title = names.last.map { names.count > 1 ? "\($0) + \(names.count - 1)" : $0 } ?? "Bakje"
                let item = NSMenuItem(title: title.count > 40 ? String(title.prefix(20)) + "…" + String(title.suffix(19)) : title,
                                      action: #selector(reopenRecent(_:)), keyEquivalent: "")
                item.toolTip = title
                item.target = self
                item.representedObject = i
                if let date = entry["date"] as? Date {
                    let detail = "\(Bak.count(names.count)) · \(when.localizedString(for: date, relativeTo: Date()))"
                    item.subtitle = detail
                }
                if let url = (entry["items"] as? [Data])?.last.flatMap(resolveBookmark)?.url {
                    let icon = NSWorkspace.shared.icon(forFile: url.path)
                    icon.size = NSSize(width: 32, height: 32)
                    item.image = icon
                }
                menu.addItem(item)
            }
            menu.addItem(.separator())
            menu.addItem(withTitle: "Wis recente bakjes", action: #selector(clearRecent), keyEquivalent: "").target = self
        }
    }

    func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let op = sender.shelfOperation
        if !op.isEmpty { statusItem?.button?.image = Bak.menuBarIcon(active: true) }
        return op
    }

    func draggingExited(_ sender: NSDraggingInfo?) { herstelIcoon() }

    func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        herstelIcoon()
        guard sender.draggingPasteboard.hasFiles else { return false }
        return newShelfUnderIcon([]).shelf.take(sender.draggingPasteboard)
    }

    func syncPreview() {
        guard QLPreviewPanel.sharedPreviewPanelExists(), let ql = QLPreviewPanel.shared(), ql.isVisible else { return }
        let count = previewShelf?.shelf.previewURLs.count ?? 0
        guard count > 0 else { return ql.orderOut(nil) }
        ql.reloadData()
        ql.currentPreviewItemIndex = min(ql.currentPreviewItemIndex, count - 1)
    }

    func togglePreview(for c: ShelfController) -> Bool {
        guard !c.shelf.previewURLs.isEmpty, let ql = QLPreviewPanel.shared() else { return false }
        if QLPreviewPanel.sharedPreviewPanelExists(), ql.isVisible, previewShelf === c {
            ql.orderOut(nil)
            return true
        }
        previewShelf = c
        NSApp.activate()
        ql.level = NSWindow.Level(rawValue: c.panel.level.rawValue + 1)
        if ql.isVisible {
            ql.reloadData()
            ql.currentPreviewItemIndex = c.shelf.previewStartIndex
        }
        ql.makeKeyAndOrderFront(nil)
        if let screen = c.panel.screen, ql.screen != screen {
            let v = screen.visibleFrame
            ql.setFrameOrigin(NSPoint(x: v.midX - ql.frame.width / 2, y: v.midY - ql.frame.height / 2))
        }
        return true
    }

    override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { true }

    override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
        panel.dataSource = self
        panel.delegate = self
        panel.currentPreviewItemIndex = previewShelf?.shelf.previewStartIndex ?? 0
    }

    override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
        panel.dataSource = nil
        panel.delegate = nil
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { previewShelf?.shelf.previewURLs.count ?? 0 }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
        guard let urls = previewShelf?.shelf.previewURLs, urls.indices.contains(index) else { return nil }
        return urls[index] as NSURL
    }

    func previewPanel(_ panel: QLPreviewPanel!, sourceFrameOnScreenFor item: QLPreviewItem!) -> NSRect {
        guard let url = item.previewItemURL, let shelf = previewShelf?.shelf else { return .zero }
        return shelf.previewFrame(for: url)
    }

    @objc func openShelf() { newShelfUnderIcon([]) }

    @objc func closeAll() { shelves.forEach { $0.shelf.closeShelf() } }

    @objc func shelfFromClipboard() {
        let urls = NSPasteboard.general.fileURLs
        guard !urls.isEmpty else { return NSSound.beep() }
        newShelfUnderIcon(urls)
    }

    func open(_ urls: [URL]) {
        newShelfCentered(urls)
    }



    @objc func placeNotch() {
        guard let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main else { return }
        let f = screen.frame
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            let h = screen.safeAreaInsets.top
            notchRect = NSRect(x: left.maxX, y: f.maxY - h, width: right.minX - left.maxX, height: h)
            notchView.notchFill = .black
        } else {
            let h = max(f.maxY - screen.visibleFrame.maxY, 24)
            notchRect = NSRect(x: f.midX - 100, y: f.maxY - h, width: 200, height: h)
            notchView.notchFill = NSColor.black.withAlphaComponent(0.01)
        }
        notch.ignoresMouseEvents = true
        notch.setFrame(NotchView.frame(around: notchRect), display: false)
        notchView.notchLocal = notchRect.offsetBy(dx: -notch.frame.minX, dy: -notch.frame.minY)
    }

    func trackShake(_ event: NSEvent) {
        let drag = NSPasteboard(name: .drag)
        let m = NSEvent.mouseLocation
        if event.type == .leftMouseDown {
            dragChangeCount = drag.changeCount
            shookThisDrag = false
            shake.reset(at: m.x)
            shakeY.reset(at: m.y)
            notch.ignoresMouseEvents = true
            return
        }
        if event.type == .leftMouseUp {
            notch.ignoresMouseEvents = true
            if let c = shakeShelf {
                shakeShelf = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self, weak c] in
                    MainActor.assumeIsolated {
                        guard let self, let c, c.isEmpty, self.shelves.contains(where: { $0 === c }) else { return }
                        c.shelf.closeShelf()
                    }
                }
            }
            return
        }
        guard drag.changeCount != dragChangeCount, drag.hasFiles else { return }
        notch.ignoresMouseEvents = false
        guard !shookThisDrag else { return }
        let horizontal = shake.feed(x: m.x, time: event.timestamp)
        let vertical = shakeY.feed(x: m.y, time: event.timestamp)
        guard horizontal || vertical, let screen = NSScreen.screens.first(where: { $0.frame.contains(m) }) else { return }
        shookThisDrag = true
        let v = screen.visibleFrame
        let size = ShelfView.compactSize
        let gap: CGFloat = 28
        let onRight = m.x + gap + size.width <= v.maxX
        let x = onRight ? m.x + gap : m.x - gap - size.width
        let y = min(max(m.y - size.height / 2, v.minY), v.maxY - size.height)
        shakeShelf = newShelf([], card: NSRect(x: x, y: y, width: size.width, height: size.height),
                              pivot: CGPoint(x: onRight ? 0 : size.width, y: m.y - y))
    }
}


@MainActor
func bakjeSelftest() {
    var s = ShakeDetector()
    s.reset(at: 0)
    let wiggle: [CGFloat] = [0, 50, 100, 50, 0, 50, 100, 50, 0]
    precondition(wiggle.enumerated().map { s.feed(x: $1, time: Double($0) * 0.05) }.contains(true), "shake should trigger after three reversals")
    var slow = ShakeDetector()
    slow.reset(at: 0)
    precondition(![0, 10, 20, 10, 0, 10, 20].enumerated().map { slow.feed(x: CGFloat($1), time: Double($0) * 0.05) }.contains(true),
                 "small wiggles must not trigger")
    precondition(consoleLogin().map { $0 <= Date() } == true, "console login time should be readable")
    if let root = UploadWatch.roots.first {
        let n: Set = ["Beelden", "a.mov"]
        precondition(UploadWatch.matches(root + "/X/Mijn Drive/Beelden/1.mov", n) && UploadWatch.matches(root + "/X/a.mov", n)
                     && !UploadWatch.matches(root + "/X/.Trash/a.mov", n) && !UploadWatch.matches(root + "/X/Beelden/.DS_Store", n)
                     && !UploadWatch.matches(root + "/X/b.mov", n) && !UploadWatch.matches("/tmp/a.mov", n), "upload match")
    }

    let fm = FileManager.default
    let tmp = fm.temporaryDirectory.appendingPathComponent("bakje-selftest-\(UUID().uuidString)", isDirectory: true)
    let out = tmp.appendingPathComponent("uit", isDirectory: true)
    func write(_ path: String) -> URL {
        let url = tmp.appendingPathComponent(path)
        try! fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! Data(path.utf8).write(to: url)
        return url
    }
    func run(_ tool: String, _ args: [String]) -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        try! p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
    func entries(_ zip: URL) -> Set<String> { Set(run("/usr/bin/zipinfo", ["-1", zip.path]).split(separator: "\n").map(String.init)) }

    let plain = write("a/gewoon.txt")
    let dashed = try! Zipper.make([write("a/-streep.txt"), plain], in: out)
    precondition(entries(dashed) == ["-streep.txt", "gewoon.txt"], "a name with a leading dash is a file, not a zip option")
    let twins = try! Zipper.make([write("b/Notitie.txt"), write("c/notitie.txt")], in: out)
    precondition(entries(twins) == ["Notitie.txt", "notitie 2.txt"] && twins.lastPathComponent == "Archief 2.zip", "names differing in case both end up in the zip")
    let gone = write("d/weg.txt")
    try! fm.removeItem(at: gone)
    let zipsBefore = try! fm.contentsOfDirectory(atPath: out.path)
    do {
        _ = try Zipper.make([plain, gone], in: out)
        preconditionFailure("a vanished file must stop the zip")
    } catch {
        precondition(error.localizedDescription.contains("weg.txt"), "the error names the missing file")
    }
    precondition(try! fm.contentsOfDirectory(atPath: out.path) == zipsBefore, "a failed zip leaves nothing behind")
    _ = write("map/in.txt")
    try! fm.createSymbolicLink(atPath: tmp.appendingPathComponent("map/lus").path, withDestinationPath: "..")
    try! fm.createSymbolicLink(atPath: tmp.appendingPathComponent("map/hosts").path, withDestinationPath: "/etc/hosts")
    let linked = try! Zipper.make([tmp.appendingPathComponent("map")], in: out)
    precondition(entries(linked) == ["map/", "map/in.txt", "map/lus", "map/hosts"], "symlinks in a folder are not followed")
    let links = run("/usr/bin/zipinfo", [linked.path]).split(separator: "\n").filter { $0.hasPrefix("l") }
    precondition(links.count == 2 && links.allSatisfy { $0.hasSuffix(" map/lus") || $0.hasSuffix(" map/hosts") }, "symlinks stay symlinks")

    precondition(dropOperation(.every) == .generic && dropOperation([.copy, .move]) == .copy && dropOperation(.link) == .link
                 && dropOperation(.move).isEmpty && dropOperation([]).isEmpty, "drop never asks the source to move")

    let names = ["een.txt", "twee.txt", "drie.txt"]
    let files = names.map { write("e/" + $0) }
    let shelf = ShelfView()
    files.forEach { shelf.add([$0]) }
    precondition(shelf.bookmarks.map(\.name) == names, "saved oldest first")
    let again = ShelfView()
    again.add(shelf.bookmarks.compactMap { resolveBookmark($0.data)?.url })
    precondition(again.bookmarks.map(\.name) == names, "order survives a restart")
    try! fm.moveItem(at: files[0], to: tmp.appendingPathComponent("e/een nieuw.txt"))
    try! fm.removeItem(at: files[1])
    precondition(again.reconcile() == ["twee.txt"], "a deleted file leaves the shelf")
    precondition(again.previewURLs.map(\.lastPathComponent).sorted() == ["drie.txt", "een nieuw.txt"], "a renamed file is followed")
    precondition(again.bookmarks.map(\.name) == ["een nieuw.txt", "drie.txt"], "a renamed file keeps its place")

    let login: [String: Any] = ["login": true], closed: [String: Any] = [:]
    let trimmed = Bakje.trimmed([closed, login] + Array(repeating: closed, count: 6) + [login])
    precondition(trimmed.count == 7 && trimmed.filter { $0["login"] != nil }.count == 2, "only shelves you close yourself are capped at five")

    let keepZip = write("store/a.zip"), keepPromise = write("store/promise/b.png")
    _ = write("store/oud.zip")
    _ = write("store/leeg/c.png")
    precondition(Store.orphans(in: tmp.appendingPathComponent("store"), keep: [keepZip, keepPromise]).map(\.lastPathComponent).sorted() == ["leeg", "oud.zip"],
                 "only files no shelf points to are cleaned up")

    try? fm.removeItem(at: tmp)

    for (donker, look) in [(false, NSAppearance(named: .aqua)!), (true, NSAppearance(named: .darkAqua)!)] {
        func kleur(_ n: String) -> NSColor { donker ? Bak.palet[n]!.donker : Bak.palet[n]!.licht }
        for (voor, achter) in [("tekst", "vlak"), ("tekst", "kaart"), ("tekstZacht", "vlak"), ("tekstZacht", "kaart"), ("tekst", "knopZacht"),
                               ("tekst", "knopHover"), ("tekst", "knopPressed")] {
            let c = Bak.contrast(kleur(voor), kleur(achter))
            precondition(c >= 4.5, "\(voor) on \(achter) passes AA in \(donker ? "dark" : "light"), got \(c)")
        }
        look.performAsCurrentDrawingAppearance {
            precondition(Bak.palet.keys.allSatisfy { Bak.duo($0).cgColor == kleur($0).cgColor }, "tokens follow the appearance")
        }
    }
    for bg in [Bak.lime, Bak.limeHover, Bak.selectie] {
        precondition(Bak.contrast(Bak.palet["tekstZacht"]!.licht, bg) >= 4.5, "black text on lime stays readable")
    }
    precondition(Bak.appearance("Systeem") == nil && Bak.appearance("Licht")?.name == .aqua && Bak.appearance("Donker")?.name == .darkAqua
                 && Bak.appearance("onzin") == nil && Bak.weergaven.count == 3, "weergave maps to an appearance, Systeem follows the Mac")
    let notchFrame = NotchView.frame(around: NSRect(x: 762.5, y: 1073.5, width: 185, height: 33.5))
    let notchLocal = NSRect(x: 762.5, y: 1073.5, width: 185, height: 33.5).offsetBy(dx: -notchFrame.minX, dy: -notchFrame.minY)
    let ring = NotchView.ring(notchLocal)
    precondition(notchFrame == notchFrame.integral && notchFrame.minX == 734 && notchFrame.maxX == 976 && notchFrame.maxY == 1107
                 && notchLocal.minX - ring.minX == 3 && ring.maxX - notchLocal.maxX == 3 && notchLocal.minY - ring.minY == 3,
                 "the notch ring sits 3pt outside a half-point notch on both sides")
    let pill = ClickPill()
    pill.set("x", fill: Bak.lime)
    precondition(pill.appearance?.name == .aqua, "the lime pill stays light")
    pill.set("x", fill: .clear)
    precondition(pill.appearance == nil, "the plain pill follows the appearance")
    let tile = again.previewURLs.first.map(TileView.init)!
    tile.selected = true
    precondition(tile.appearance?.name == .aqua, "a selected tile stays light")
    tile.selected = false
    precondition(tile.appearance == nil, "an unselected tile follows the appearance")
}
