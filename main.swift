import AppKit
import Carbon
import CoreAudio
import AudioToolbox
import CoreLocation
import CoreWLAN
import SwiftUI
import Quartz
import UniformTypeIdentifiers
import ServiceManagement
import IOKit.ps
import IOKit.pwr_mgt

func steveIcon(_ s: CGFloat, awake: Bool, remote: Bool = false) {
    typealias Blob = (x: CGFloat, y: CGFloat, r: CGFloat)
    let u = s / 100
    func vorm(_ p: NSBezierPath) -> NSBezierPath {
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
        return p
    }
    func fill(_ p: NSBezierPath) { vorm(p).fill() }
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
    for (i, b) in blobs.enumerated() where !remote || !(2...4).contains(i) {
        let p = NSBezierPath(ovalIn: oval(b, b.r))
        if i < 2 && !awake && !remote { p.appendOval(in: oval(b, 9.5)); p.windingRule = .evenOdd }
        fill(p)
    }
    for (a, b, n) in [(0, 1, 4.5), (3, 4, 3.5), (5, 6, 3.5), (6, 7, 3.5)] where !remote || a != 3 { neck(blobs[a], blobs[b], n) }
    if remote {
        let antenne: [Blob] = [(50, 70, 4.5), (50, 93, 10)]
        for b in antenne { fill(NSBezierPath(ovalIn: oval(b, b.r))) }
        neck(antenne[0], antenne[1], 3.5)
    }
}


enum Brand {
    static func hex(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double(v >> 16 & 0xFF) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
    static func ns(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(v >> 16 & 0xFF) / 255, green: CGFloat(v >> 8 & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: a)
    }
    static let palet: [String: (licht: NSColor, donker: NSColor)] = [
        "vlak": (ns(0xF5F5F5), ns(0x000000)),
        "kaart": (ns(0xFFFFFF), ns(0x2B2B2B)),
        "tekst": (ns(0x000000), ns(0xFFFFFF)),
        "tekstZacht": (ns(0x000000, 0.65), ns(0xFFFFFF, 0.65)),
        "knopZacht": (ns(0xDFDFDF), ns(0x4D4D4D)),
        "knopHover": (ns(0xCCCCCC), ns(0x666666)),
        "knopPressed": (ns(0xB8B8B8), ns(0x737373)),
        "aan": (ns(0x000000), ns(0xF1F170)),
        "rand": (ns(0x000000, 0), ns(0xFFFFFF, 0.17)),
        "goed": (ns(0x2E6B2A), ns(0xF1F170)),
        "goedVlak": (ns(0xDDF0DA), ns(0x4A4B22)),
        "fout": (ns(0x9B2C2C), ns(0xFFBDB6)),
        "foutVlak": (ns(0xF7DEDE), ns(0x5C2D27)),
    ]
    static func duo(_ naam: String) -> Color {
        let (licht, donker) = palet[naam]!
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? donker : licht })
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
    static let goed = duo("goed")
    static let goedVlak = duo("goedVlak")
    static let fout = duo("fout")
    static let foutVlak = duo("foutVlak")
    static let lime = hex(0xF1F170)
    static let limeHover = hex(0xE4E45F)

    static let suisse: String? = {
        guard let url = Bundle.main.url(forResource: "SuisseIntl-Regular", withExtension: "woff2"),
              let desc = (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor])?.first else { return nil }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return CTFontDescriptorCopyAttribute(desc, kCTFontNameAttribute) as? String
    }()

    static func font(_ size: CGFloat) -> Font {
        suisse.map { .custom($0, size: size) } ?? .system(size: size)
    }

    static func nsFont(_ size: CGFloat) -> NSFont {
        suisse.flatMap { NSFont(name: $0, size: size) } ?? .systemFont(ofSize: size)
    }

    static func menuBarIcon(awake: Bool = false, remote: Bool = false) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let t = NSAffineTransform()
            t.translateX(by: 1, yBy: 1)
            t.concat()
            steveIcon(16, awake: awake, remote: remote)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Steve"
        return image
    }
}

final class Hover: ObservableObject { @Published var on = false }
final class Hoogte: ObservableObject { @Published var h: CGFloat = 0 }

struct Greep<Content: View>: View {
    let content: Content
    @StateObject var hovering = Hover()

    var body: some View {
        content
            .padding(.top, 6)
            .overlay(alignment: .top) {
                ZStack {
                    SleepVlak()
                    Capsule().fill(Brand.tekst.opacity(0.18)).frame(width: 36, height: 5)
                        .opacity(hovering.on ? 1 : 0)
                        .allowsHitTesting(false)
                }
                .frame(height: 22)
            }
            .onHover { on in withAnimation(.easeOut(duration: 0.2)) { hovering.on = on } }
    }
}

struct OpLime: ViewModifier {
    let on: Bool
    @Environment(\.colorScheme) var scheme
    func body(content: Content) -> some View { content.environment(\.colorScheme, on ? .light : scheme) }
}

struct Knop: ButtonStyle {
    var fill = Brand.knopZacht
    var hover = Brand.knopHover
    var round = false

    func makeBody(configuration: Configuration) -> some View { Vorm(style: self, c: configuration) }

    struct Vorm: View {
        let style: Knop
        let c: ButtonStyleConfiguration
        @StateObject var hovering = Hover()
        @Environment(\.isEnabled) var enabled

        var body: some View {
            c.label
                .font(Brand.font(13))
                .foregroundStyle(Brand.tekst)
                .padding(.horizontal, style.round ? 0 : 14)
                .frame(width: style.round ? 30 : nil, height: 30)
                .background(Capsule().fill(c.isPressed ? Brand.knopPressed : hovering.on && enabled ? style.hover : style.fill))
                .contentShape(Capsule())
                .opacity(enabled ? 1 : 0.5)
                .onHover { hovering.on = $0 }
                .modifier(OpLime(on: style.fill == Brand.lime))
        }
    }
}

struct Segment: ButtonStyle {
    let on: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Brand.font(13))
            .foregroundStyle(Brand.tekst)
            .frame(maxWidth: .infinity, minHeight: 26)
            .background(Capsule().fill(on ? Brand.kaart : configuration.isPressed ? Brand.knopPressed : .clear))
            .contentShape(Capsule())
            .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct RondToggle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: { configuration.label }
            .buttonStyle(Knop(fill: configuration.isOn ? Brand.lime : Brand.knopZacht,
                              hover: configuration.isOn ? Brand.limeHover : Brand.knopHover, round: true))
            .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

struct SluitKnop: View {
    let close: () -> Void
    var body: some View {
        Button(action: close) { Image(systemName: "xmark").fontWeight(.semibold) }
            .buttonStyle(Knop(round: true))
            .keyboardShortcut(.cancelAction)
            .help("Sluit")
    }
}

final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }

    private var resizing = false

    override func setFrame(_ r: NSRect, display flag: Bool) {
        guard !resizing, r.size != frame.size, isVisible, let v = screen?.visibleFrame else { return super.setFrame(r, display: flag) }
        var r = r
        r.origin = NSPoint(x: frame.midX - r.width / 2, y: frame.maxY - r.height)
        if r.width <= v.width - 16 { r.origin.x = min(max(r.minX, v.minX + 8), v.maxX - 8 - r.width) }
        resizing = true
        super.setFrame(r, display: flag, animate: true)
        resizing = false
    }
}

struct SleepVlak: NSViewRepresentable {
    final class Vlak: NSView {
        override var mouseDownCanMoveWindow: Bool { window?.isMovable ?? true }
        override func mouseDown(with event: NSEvent) { if window?.isMovable == true { window?.performDrag(with: event) } }
    }
    func makeNSView(context: Context) -> NSView { Vlak() }
    func updateNSView(_ view: NSView, context: Context) {}
}

extension View {
    func surface() -> some View {
        padding(12).background(RoundedRectangle(cornerRadius: 10).fill(Brand.kaart))
    }
}

enum Plain {
    static let rich: Set<String> = [
        NSPasteboard.PasteboardType.rtf.rawValue, NSPasteboard.PasteboardType.rtfd.rawValue,
        NSPasteboard.PasteboardType.html.rawValue, "com.apple.flat-rtfd", "com.apple.webarchive", "Apple Web Archive pasteboard type",
    ]
    static let handsOff: Set<String> = [
        "org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType",
        NSPasteboard.PasteboardType.fileURL.rawValue, "com.apple.is-remote-clipboard",
    ]
    static let images: Set<String> = ["public.tiff", "public.png", "public.jpeg"]

    static func shouldStrip(_ types: [String]) -> Bool {
        let t = Set(types)
        if !t.isDisjoint(with: images) && !t.contains(NSPasteboard.PasteboardType.rtf.rawValue) { return false }
        return t.contains(NSPasteboard.PasteboardType.string.rawValue) && !t.isDisjoint(with: rich) && t.isDisjoint(with: handsOff)
    }
}

enum ColorFormat: String, CaseIterable {
    case hex = "HEX", rgb = "RGB", hsl = "HSL", hsb = "HSB"

    var sliders: [(String, Double)] {
        let base: [(String, Double)] = switch self {
        case .hex, .rgb: [("R", 255), ("G", 255), ("B", 255)]
        case .hsl: [("H", 360), ("S", 100), ("L", 100)]
        case .hsb: [("H", 360), ("S", 100), ("B", 100)]
        }
        return base + [("A", 100)]
    }
}

enum Kleur {
    static func hex(_ c: NSColor) -> String {
        let c = c.usingColorSpace(.sRGB) ?? c
        let rgb = String(format: "#%02X%02X%02X", byte(c.redComponent), byte(c.greenComponent), byte(c.blueComponent))
        let a = byte(c.alphaComponent)
        return a == 255 ? rgb : rgb + String(format: "%02X", a)
    }

    static func color(hex: String) -> NSColor? {
        var t = hex.trimmingCharacters(in: .whitespaces).uppercased()
        if !t.hasPrefix("#") { t = "#" + t }
        guard t.count == 7 || t.count == 9, let v = UInt32(t.dropFirst(), radix: 16) else { return nil }
        let rgba = t.count == 7 ? v << 8 | 0xFF : v
        return NSColor(srgbRed: CGFloat(rgba >> 24 & 0xFF) / 255, green: CGFloat(rgba >> 16 & 0xFF) / 255,
                       blue: CGFloat(rgba >> 8 & 0xFF) / 255, alpha: CGFloat(rgba & 0xFF) / 255)
    }

    static func values(_ c: NSColor, _ f: ColorFormat) -> [Double] {
        let c = c.usingColorSpace(.sRGB) ?? c
        let h = Double(c.hueComponent) * 360, sv = Double(c.saturationComponent), v = Double(c.brightnessComponent)
        let a = Double(c.alphaComponent) * 100
        switch f {
        case .hex, .rgb: return [c.redComponent, c.greenComponent, c.blueComponent].map { Double($0) * 255 } + [a]
        case .hsb: return [h, sv * 100, v * 100, a]
        case .hsl:
            let l = v * (1 - sv / 2)
            let s = l <= 0 || l >= 1 ? 0 : (v - l) / min(l, 1 - l)
            return [h, s * 100, l * 100, a]
        }
    }

    static func color(_ v: [Double], _ f: ColorFormat) -> NSColor {
        let a = v[3] / 100
        switch f {
        case .hex, .rgb:
            return NSColor(srgbRed: v[0] / 255, green: v[1] / 255, blue: v[2] / 255, alpha: a)
        case .hsb:
            return NSColor(colorSpace: .sRGB, hue: v[0] / 360, saturation: v[1] / 100, brightness: v[2] / 100, alpha: a)
        case .hsl:
            let l = v[2] / 100, b = l + v[1] / 100 * min(l, 1 - l)
            return NSColor(colorSpace: .sRGB, hue: v[0] / 360, saturation: b == 0 ? 0 : 2 * (1 - l / b), brightness: b, alpha: a)
        }
    }

    static func text(_ c: NSColor, _ f: ColorFormat) -> String {
        let all = values(c, f), v = all.map { Int($0.rounded()) }
        let opaque = v[3] >= 100
        let (a, alpha) = (opaque ? "" : "a", opaque ? "" : String(format: ", %g", (all[3]).rounded() / 100))
        switch f {
        case .hex: return hex(c)
        case .rgb: return "rgb\(a)(\(v[0]), \(v[1]), \(v[2])\(alpha))"
        case .hsl: return "hsl\(a)(\(v[0] % 360), \(v[1])%, \(v[2])%\(alpha))"
        case .hsb: return "hsb\(a)(\(v[0] % 360), \(v[1])%, \(v[2])%\(alpha))"
        }
    }

    static func byte(_ v: CGFloat) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }

    static func over(_ top: NSColor, _ under: NSColor) -> NSColor {
        let t = top.usingColorSpace(.sRGB) ?? top, u = under.usingColorSpace(.sRGB) ?? under, a = t.alphaComponent
        return NSColor(srgbRed: t.redComponent * a + u.redComponent * (1 - a), green: t.greenComponent * a + u.greenComponent * (1 - a),
                       blue: t.blueComponent * a + u.blueComponent * (1 - a), alpha: 1)
    }

    static func lin(_ v: CGFloat) -> Double {
        let v = Double(v)
        return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
    }

    static func luminance(_ c: NSColor) -> Double {
        let c = c.usingColorSpace(.sRGB) ?? c
        return 0.2126 * lin(c.redComponent) + 0.7152 * lin(c.greenComponent) + 0.0722 * lin(c.blueComponent)
    }

    static func lab(_ c: NSColor) -> [Double] {
        let c = c.usingColorSpace(.sRGB) ?? c
        let (r, g, b) = (lin(c.redComponent), lin(c.greenComponent), lin(c.blueComponent))
        let f = { (t: Double) -> Double in t > 0.008856 ? cbrt(t) : 7.787 * t + 16 / 116 }
        let x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047)
        let y = f(0.2126 * r + 0.7152 * g + 0.0722 * b)
        let z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883)
        return [116 * y - 16, 500 * (x - y), 200 * (y - z)]
    }

    static func hexInput(_ s: String) -> String {
        "#" + s.trimmingCharacters(in: .whitespaces).drop { $0 == "#" }
    }

    static func parse(_ s: String, _ f: ColorFormat) -> NSColor? {
        if let c = color(hex: s) { return c }
        let lower = s.trimmingCharacters(in: .whitespaces).lowercased()
        if lower.hasPrefix("#") || (f == .hex && !lower.isEmpty && lower.allSatisfy(\.isHexDigit)) { return nil }
        let fmt: ColorFormat = lower.hasPrefix("rgb") ? .rgb : lower.hasPrefix("hsl") ? .hsl : lower.hasPrefix("hsb") ? .hsb : f == .hex ? .rgb : f
        let n = lower.matches(of: try! Regex("[0-9.]+")).compactMap { Double(lower[$0.range]) }
        guard n.count == 3 || n.count == 4 else { return nil }
        let a = n.count == 4 ? (n[3] <= 1 && !lower.contains("%)") ? n[3] * 100 : n[3]) : 100
        return color([n[0], n[1], n[2], min(a, 100)], fmt)
    }

    static func contrast(_ fg: NSColor, _ bg: NSColor) -> Double {
        let b = over(bg, .white), f = over(fg, b)
        let (l1, l2) = (luminance(f), luminance(b))
        return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
    }
}

enum Namen {
    static let all: [(name: String, lab: [Double])] = {
        guard let url = Bundle.main.url(forResource: "colornames", withExtension: "csv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").dropFirst().compactMap { line in
            let f = line.split(separator: ",", omittingEmptySubsequences: false)
            guard f.count >= 3, f[2] == "x", let c = Kleur.color(hex: String(f[1])) else { return nil }
            return (String(f[0]), Kleur.lab(c))
        }
    }()

    static func name(_ c: NSColor) -> String {
        let l = Kleur.lab(c.withAlphaComponent(1))
        let d = { (m: [Double]) in (m[0] - l[0]) * (m[0] - l[0]) + (m[1] - l[1]) * (m[1] - l[1]) + (m[2] - l[2]) * (m[2] - l[2]) }
        return all.min { d($0.lab) < d($1.lab) }?.name ?? ""
    }
}

@MainActor
final class ColorModel: ObservableObject {
    let defaults = UserDefaults.standard
    @Published private(set) var format: ColorFormat
    @Published var values: [Double] { didSet { if !typing { field = Kleur.text(color, format) } } }
    private var typing = false
    @Published var field = ""
    @Published var history: [String] { didSet { defaults.set(history, forKey: "colorHistory") } }
    @Published private(set) var editingBackground = false
    @Published var slidersOn = UserDefaults.standard.bool(forKey: "slidersOn") {
        didSet { defaults.set(slidersOn, forKey: "slidersOn") }
    }
    @Published var contrastOn = UserDefaults.standard.bool(forKey: "contrastOn") {
        didSet {
            defaults.set(contrastOn, forKey: "contrastOn")
            if !contrastOn { edit(background: false) }
        }
    }
    @Published private(set) var other: NSColor { didSet { defaults.set(Kleur.hex(other), forKey: "contrastOther") } }

    var color: NSColor { Kleur.color(values, format) }
    var foreground: NSColor { editingBackground ? other : color }
    var background: NSColor { editingBackground ? color : other }

    init() {
        let f = ColorFormat(rawValue: UserDefaults.standard.string(forKey: "colorFormat") ?? "") ?? .hex
        let h = UserDefaults.standard.stringArray(forKey: "colorHistory") ?? []
        format = f
        history = h
        other = Kleur.color(hex: UserDefaults.standard.string(forKey: "contrastOther") ?? "") ?? .white
        values = Kleur.values(Kleur.color(hex: h.first ?? "") ?? .white, f)
        field = Kleur.text(color, format)
    }

    func setFormat(_ f: ColorFormat) {
        let c = color
        format = f
        values = Kleur.values(c, f)
        defaults.set(f.rawValue, forKey: "colorFormat")
    }

    func show(_ c: NSColor) { values = Kleur.values(c, format) }

    func type(_ text: String) {
        let text = format == .hex ? Kleur.hexInput(text) : text
        field = text
        guard let c = Kleur.parse(text, format) else { return }
        typing = true
        values = Kleur.values(c, format)
        typing = false
    }

    func tidyField() { field = Kleur.text(color, format) }

    func edit(background: Bool) {
        guard background != editingBackground else { return }
        editingBackground = background
        swap()
    }

    func swap() {
        let c = color
        show(other)
        other = c
    }

    @Published private(set) var copied: String?

    func copy(_ c: NSColor? = nil) {
        let c = c ?? color
        let hex = Kleur.hex(c)
        history = Array(([hex] + history.filter { $0 != hex }).prefix(12))
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Kleur.text(c, format), forType: .string)
        withAnimation(.easeOut(duration: 0.15)) { copied = hex }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            MainActor.assumeIsolated { if self.copied == hex { withAnimation(.easeOut(duration: 0.3)) { self.copied = nil } } }
        }
    }
}

struct Ruitjes: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = 6
            for x in 0...Int(size.width / s) {
                for y in 0...Int(size.height / s) where (x + y) % 2 == 0 {
                    ctx.fill(Path(CGRect(x: CGFloat(x) * s, y: CGFloat(y) * s, width: s, height: s)), with: .color(.gray.opacity(0.3)))
                }
            }
        }
    }
}

struct KleurSlider: View {
    @Binding var value: Double
    let range: Double
    let stops: [Color]

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .leading) {
                ZStack {
                    Ruitjes()
                    LinearGradient(colors: stops, startPoint: .leading, endPoint: .trailing)
                }
                .frame(height: 14)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Brand.tekst.opacity(0.1)))
                RoundedRectangle(cornerRadius: 3)
                    .fill(.white)
                    .frame(width: 8, height: 22)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(.black.opacity(0.3)))
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    .offset(x: min(max(CGFloat(value / range) * w - 4, 0), w - 8))
            }
            .frame(height: 22)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value = min(max(Double($0.location.x / w), 0), 1) * range })
        }
        .frame(height: 22)
    }
}

struct Swatch: View {
    let color: NSColor
    var size: CGFloat = 36
    var body: some View {
        ZStack {
            Ruitjes()
            Color(nsColor: color)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Brand.tekst.opacity(0.1)))
        .frame(width: size, height: size)
    }
}

struct WaardeVeld: NSViewRepresentable {
    @ObservedObject var model: ColorModel
    let ink: NSColor
    var vast: String? = nil
    var size: CGFloat = 19

    static func fitSize(_ texts: [String], width: CGFloat) -> CGFloat {
        let widest = texts.map { ($0 as NSString).size(withAttributes: [.font: Brand.nsFont(19)]).width + 8 }.max() ?? 0
        return widest > width ? max(11, floor(19 * width / widest)) : 19
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        let model: ColorModel
        init(_ model: ColorModel) { self.model = model }

        func controlTextDidChange(_ note: Notification) {
            if let f = note.object as? NSTextField { model.type(f.stringValue) }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard selector == #selector(NSResponder.insertNewline(_:)) else { return false }
            model.tidyField()
            return true
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(model) }

    func makeNSView(context: Context) -> NSTextField {
        let f = NSTextField(string: model.field)
        f.isBordered = false
        f.isBezeled = false
        f.drawsBackground = false
        f.focusRingType = .none
        f.font = Brand.nsFont(size)
        f.cell?.usesSingleLineMode = true
        f.lineBreakMode = .byTruncatingTail
        f.isEditable = vast == nil
        f.isSelectable = vast == nil
        f.delegate = context.coordinator
        return f
    }

    func updateNSView(_ f: NSTextField, context: Context) {
        f.textColor = ink
        (f.currentEditor() as? NSTextView)?.insertionPointColor = ink
        let s = vast ?? model.field
        if f.stringValue != s { f.stringValue = s }
        if f.font?.pointSize != size { f.font = Brand.nsFont(size) }
    }
}

struct Tile: View {
    @ObservedObject var model: ColorModel
    let title: String
    let fill: NSColor
    let text: NSColor
    var selected = false
    var editing = true
    var size: CGFloat = 19
    var tap: () -> Void = {}

    var body: some View {
        let ink = Color(nsColor: Kleur.over(text, Kleur.over(fill, .white)))
        let hex = Kleur.hex(fill)
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 10).inset(by: 1).fill(Color(nsColor: Kleur.over(fill, .white)))
                .contentShape(Rectangle())
                .onTapGesture { editing ? model.copy(fill) : tap() }
                .help(editing ? "Klik om \(Kleur.text(fill, model.format)) te kopiëren" : "Klik om deze kleur aan te passen")
            VStack(alignment: .leading, spacing: 2) {
                Text(model.copied == hex ? "✓ Gekopieerd" : title).font(Brand.font(11)).allowsHitTesting(false)
                Spacer(minLength: 6)
                let waarde = editing ? model.field : Kleur.text(fill, model.format)
                WaardeVeld(model: model, ink: Kleur.over(text, Kleur.over(fill, .white)), vast: editing ? nil : waarde, size: size)
                    .frame(maxWidth: max(40, ceil((waarde as NSString).size(withAttributes: [.font: Brand.nsFont(size)]).width) + 8))
                    .fixedSize(horizontal: false, vertical: true)
                    .allowsHitTesting(editing)
                Text(Namen.name(fill)).font(Brand.font(13)).lineLimit(1).allowsHitTesting(false)
            }
            .padding(12)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(
            model.copied == hex ? Brand.lime : selected ? ink : Brand.tekst.opacity(0.1),
            lineWidth: model.copied == hex ? 4 : selected ? 3 : 1))
    }
}

struct ColorPanel: View {
    @ObservedObject var model: ColorModel
    let pick: () -> Void
    let close: () -> Void

    func pill(_ t: String, _ ok: Bool) -> some View {
        Text(t)
            .font(Brand.font(11))
            .strikethrough(!ok)
            .foregroundStyle(ok ? Brand.goed : Brand.fout)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Capsule().fill(ok ? Brand.goedVlak : Brand.foutVlak))
    }

    func level(_ name: String, _ aa: Bool, _ aaa: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(Brand.font(11)).foregroundStyle(Brand.tekstZacht)
            HStack(spacing: 4) { pill("AA", aa); pill("AAA", aaa) }
        }
    }

    func stops(_ i: Int) -> [Color] {
        (0...12).map { t in
            var v = model.values
            v[i] = Double(t) / 12 * model.format.sliders[i].1
            return Color(nsColor: Kleur.color(v, model.format))
        }
    }

    var body: some View {
        let ratio = Kleur.contrast(model.foreground, model.background)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                SluitKnop(close: close)
                HStack(spacing: 0) {
                    ForEach(ColorFormat.allCases, id: \.self) { f in
                        Button(f.rawValue) { model.setFormat(f) }.buttonStyle(Segment(on: model.format == f))
                    }
                }
                .padding(2)
                .background(Capsule().fill(Brand.knopZacht))
                Toggle(isOn: $model.slidersOn) { Image(systemName: "slider.horizontal.3").fontWeight(.semibold) }
                    .toggleStyle(RondToggle())
                    .help("Schuifjes tonen")
                Toggle(isOn: $model.contrastOn) { Image(systemName: "circle.lefthalf.filled").fontWeight(.semibold) }
                    .toggleStyle(RondToggle())
                    .help("Contrast checken")
                Button(action: pick) { Image(systemName: "eyedropper").fontWeight(.semibold) }
                    .buttonStyle(Knop(round: true))
                    .help("Kleur van je scherm kiezen (⌃⌘C)")
            }
            if model.contrastOn {
                let size = WaardeVeld.fitSize([model.field, Kleur.text(model.foreground, model.format), Kleur.text(model.background, model.format)], width: 129)
                HStack(spacing: 6) {
                    Tile(model: model, title: "Voorgrond", fill: model.foreground, text: model.background,
                         selected: !model.editingBackground, editing: !model.editingBackground, size: size) { model.edit(background: false) }
                    Button { model.swap() } label: { Image(systemName: "arrow.left.arrow.right").fontWeight(.semibold) }
                        .buttonStyle(Knop(round: true))
                        .help("Wissel voorgrond en achtergrond")
                    Tile(model: model, title: "Achtergrond", fill: model.background, text: model.foreground,
                         selected: model.editingBackground, editing: model.editingBackground, size: size) { model.edit(background: true) }
                }
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Contrast").font(Brand.font(11)).foregroundStyle(Brand.tekstZacht)
                        Text(ratio.formatted(.number.precision(.fractionLength(2))) + ":1").font(Brand.font(24).monospacedDigit())
                    }
                    Spacer()
                    level("Normaal", ratio >= 4.5, ratio >= 7)
                    level("Groot", ratio >= 3, ratio >= 4.5).padding(.leading, 10)
                }
                .surface()
            } else {
                Tile(model: model, title: "Kleur", fill: model.color,
                     text: Kleur.contrast(.white, model.color) >= Kleur.contrast(.black, model.color) ? .white : .black)
            }
            if model.slidersOn {
                VStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { i in
                        HStack(spacing: 10) {
                            Text(model.format.sliders[i].0).foregroundStyle(Brand.tekstZacht).frame(width: 12)
                            KleurSlider(value: $model.values[i], range: model.format.sliders[i].1, stops: stops(i))
                            Text("\(Int(model.values[i].rounded()))").monospacedDigit().frame(width: 30, alignment: .trailing)
                        }
                    }
                }
                .surface()
            }
            if !model.history.isEmpty {
                HStack {
                    Text("Recente kleuren").foregroundStyle(Brand.tekstZacht)
                    Spacer()
                    Button("Wissen") { model.history = [] }.buttonStyle(Knop())
                }
                .padding(.top, 4)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(38), spacing: 8), count: 7), alignment: .leading, spacing: 8) {
                    ForEach(model.history, id: \.self) { hex in
                        if let c = Kleur.color(hex: hex) {
                            Swatch(color: c, size: 38).help(hex).onTapGesture { model.show(c) }
                        }
                    }
                }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct Meting: Codable, Hashable {
    var date: Date
    var down: Double
    var up: Double
    var ping: Double?
    var wifi: String?
}

enum Snelheid {
    static let dateFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "nl_NL")
        f.dateFormat = "d MMM HH:mm"
        return f
    }()

    static func number(_ pattern: String, in s: String, last: Bool = false) -> Double? {
        let m = s.matches(of: try! Regex(pattern))
        guard let hit = last ? m.last : m.first, let r = hit.output[1].range else { return nil }
        return Double(s[r])
    }

    static func live(_ s: String) -> (down: Double, up: Double)? {
        guard let d = number("Downlink: ([0-9.]+) Mbps", in: s, last: true),
              let u = number("Uplink: ([0-9.]+) Mbps", in: s, last: true) else { return nil }
        return (d, u)
    }

    static func result(_ s: String, at date: Date) -> Meting? {
        guard let d = number("Downlink capacity: ([0-9.]+) Mbps", in: s),
              let u = number("Uplink capacity: ([0-9.]+) Mbps", in: s) else { return nil }
        return Meting(date: date, down: d, up: u, ping: number("Idle Latency: ([0-9.]+) milli", in: s))
    }
}

@MainActor
final class SpeedModel: ObservableObject {
    @Published private(set) var running = false
    @Published private(set) var down = 0.0
    @Published private(set) var up = 0.0
    @Published private(set) var ping: Double?
    @Published private(set) var status = ""
    @Published private(set) var wifi: String?
    @Published private(set) var history: [Meting] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(history), forKey: "speedHistory") }
    }
    private var output = ""

    init() {
        history = (try? JSONDecoder().decode([Meting].self, from: UserDefaults.standard.data(forKey: "speedHistory") ?? Data())) ?? []
        if let m = history.first { (down, up, ping, wifi) = (m.down, m.up, m.ping, m.wifi) }
    }

    func start() {
        guard !running else { return }
        (running, down, up, ping, status, output) = (true, 0, 0, nil, "Testen…", "")
        wifi = CWWiFiClient.shared().interface()?.ssid()
        let p = Process()
        let out = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/script")
        p.arguments = ["-q", "/dev/null", "/usr/bin/networkQuality"]
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        out.fileHandleForReading.readabilityHandler = { h in
            let text = String(decoding: h.availableData, as: UTF8.self)
            DispatchQueue.main.async { MainActor.assumeIsolated { self.received(text) } }
        }
        p.terminationHandler = { _ in
            out.fileHandleForReading.readabilityHandler = nil
            let rest = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self.received(rest)
                    self.finished()
                }
            }
        }
        do { try p.run() } catch { (running, status) = (false, "Test mislukt") }
    }

    func clearHistory() { history = [] }

    private func received(_ text: String) {
        output += text
        if let l = Snelheid.live(String(output.suffix(400))) { (down, up) = l }
    }

    private func finished() {
        running = false
        wifi = CWWiFiClient.shared().interface()?.ssid() ?? wifi
        guard var m = Snelheid.result(output, at: Date()) else { status = "Test mislukt"; return }
        m.wifi = wifi
        history = Array(([m] + history).prefix(10))
        (down, up, ping, status) = (m.down, m.up, m.ping, "")
    }
}

struct DevServer: Identifiable, Hashable {
    let pid: Int32
    let port: Int
    let tool: String
    var folder: String?
    var label = ""
    var id: String { "\(pid):\(port)" }
}

@MainActor
final class DevModel: ObservableObject {
    @Published private(set) var servers: [DevServer] = []
    @Published private(set) var geladen = false
    private var timer: Timer?
    private var busy = false

    nonisolated static let tools = ["hugo", "node", "ruby", "php", "deno", "bun", "java", "caddy", "go", "workerd", "rails"]

    nonisolated static func folderName(_ path: String) -> String {
        let parts = path.split(separator: "/").map(String.init)
        guard let last = parts.last else { return path }
        let generic = ["app", "apps", "web", "site", "src", "client", "server", "frontend", "backend", "www"]
        return generic.contains(last.lowercased()) && parts.count > 1 ? parts[parts.count - 2] + "/" + last : last
    }

    nonisolated static func isDev(_ tool: String) -> Bool {
        let t = tool.lowercased()
        return tools.contains(t) || t.hasPrefix("next-serv") || t.hasPrefix("python")
    }

    nonisolated static func label(_ tool: String, command: String) -> String {
        let c = command.lowercased()
        for (needle, name) in [("vite", "Vite"), ("next", "Next.js"), ("astro", "Astro"), ("wrangler", "Wrangler"),
                               ("shopify", "Shopify"), ("tsx", "Node (tsx)"), ("http.server", "Python")] where c.contains(needle) { return name }
        if tool.lowercased().hasPrefix("next-serv") { return "Next.js" }
        if tool.lowercased() == "workerd" { return "Wrangler" }
        return tool.prefix(1).uppercased() + tool.dropFirst()
    }

    nonisolated static func parse(_ lsof: String) -> [DevServer] {
        var found: [DevServer] = []
        var pid: Int32 = 0, tool = ""
        for line in lsof.split(separator: "\n") {
            let value = String(line.dropFirst())
            switch line.first {
            case "p": pid = Int32(value) ?? 0
            case "c": tool = value
            case "n":
                guard pid > 0, isDev(tool), let port = Int(value.split(separator: ":").last ?? ""),
                      !found.contains(where: { $0.pid == pid && $0.port == port }) else { continue }
                found.append(DevServer(pid: pid, port: port, tool: tool))
            default: break
            }
        }
        return found.sorted { $0.port < $1.port }
    }

    nonisolated static func run(_ args: [String], tool: String = "/usr/sbin/lsof") -> String {
        let p = Process()
        p.executableURL = URL(filePath: tool)
        p.arguments = args
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return "" }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }

    nonisolated static func cwd(_ pid: Int32) -> String? {
        var info = proc_vnodepathinfo()
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, Int32(MemoryLayout<proc_vnodepathinfo>.size)) > 0 else { return nil }
        let path = withUnsafeBytes(of: info.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return path.isEmpty ? nil : path
    }

    nonisolated static func commands(_ ps: String) -> [Int32: String] {
        var found: [Int32: String] = [:]
        for line in ps.split(separator: "\n") {
            let f = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            if f.count == 2, let pid = Int32(f[0]) { found[pid] = String(f[1]) }
        }
        return found
    }

    nonisolated static func listening() -> [DevServer] { parse(run(["-nP", "-iTCP", "-sTCP:LISTEN", "-F", "pcn"])) }

    nonisolated static func scan() -> [DevServer] {
        let found = listening()
        guard !found.isEmpty else { return [] }
        let pids = Set(found.map(\.pid)).map(String.init).joined(separator: ",")
        let command = commands(run(["-o", "pid=,command=", "-p", pids], tool: "/bin/ps"))
        return found.map { s in
            var s = s
            s.folder = cwd(s.pid).map(folderName)
            s.label = label(s.tool, command: command[s.pid] ?? "")
            return s
        }
    }

    func refresh() {
        guard !busy else { return }
        busy = true
        Task.detached { [weak self] in
            let found = Self.scan()
            await self?.show(found)
        }
    }

    private func show(_ found: [DevServer]) {
        servers = found
        geladen = true
        busy = false
    }

    func start() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in MainActor.assumeIsolated { self.refresh() } }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func open(_ s: DevServer) { NSWorkspace.shared.open(URL(string: "http://localhost:\(s.port)")!) }

    func kill(_ s: DevServer) {
        Darwin.kill(s.pid, SIGTERM)
        servers.removeAll { $0.pid == s.pid }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated { self.refresh() } }
    }
}

final class Scroll: ObservableObject { @Published var g: [CGFloat] = [0, 1, 1] }

extension View {
    func dunneBalk(_ scroll: Scroll) -> some View {
        scrollIndicators(.never)
            .onScrollGeometryChange(for: [CGFloat].self) { [$0.contentOffset.y, $0.contentSize.height, $0.containerSize.height] } action: { _, g in
                scroll.g = [g[0], max(g[1], 1), g[2]]
            }
            .overlay(alignment: .topTrailing) {
                let (offset, content, visible) = (scroll.g[0], scroll.g[1], scroll.g[2])
                let h = max(visible * visible / content, 24), room = visible - h - 12
                if content > visible {
                    Capsule().fill(Brand.tekst.opacity(0.18)).frame(width: 4, height: h)
                        .offset(x: -4, y: 6 + room * min(max(offset / (content - visible), 0), 1))
                }
            }
    }
}

struct Lijst<Content: View>: View {
    var top: CGFloat = 420
    @ViewBuilder let content: Content
    @StateObject var hoogte = Hoogte()
    @StateObject var scroll = Scroll()

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hoogte.h = $0 }
        }
        .dunneBalk(scroll)
        .frame(height: min(max(hoogte.h, 60), top))
        .background(RoundedRectangle(cornerRadius: 10).fill(Brand.kaart))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

@MainActor
final class Instellingen: ObservableObject {
    nonisolated static let dev: Set<String> = ["Op afstand werken", "Devservers", "Git overzicht", "Claude sessies"]
    @Published var uit: Set<String>
    @Published var weergave = UserDefaults.standard.string(forKey: "weergave") ?? "Systeem" {
        didSet {
            UserDefaults.standard.set(weergave, forKey: "weergave")
            NSApp.appearance = Self.appearance(weergave)
        }
    }
    @Published var opInloggen = SMAppService.mainApp.status == .enabled
    init(uit: Set<String>) { self.uit = uit }
    func zetInloggen(_ on: Bool) {
        let s = SMAppService.mainApp
        do { try on ? s.register() : s.unregister() } catch { NSSound.beep() }
        opInloggen = s.status == .enabled
    }
    nonisolated static let weergaven = ["Systeem", "Licht", "Donker"]
    static func appearance(_ w: String) -> NSAppearance? {
        w == "Licht" ? NSAppearance(named: .aqua) : w == "Donker" ? NSAppearance(named: .darkAqua) : nil
    }
    nonisolated static func allesAan(_ uit: Set<String>, _ namen: [String]) -> Bool { uit.isDisjoint(with: namen) }
}

struct InstellingenPanel: View {
    @ObservedObject var model: Instellingen
    let zet: (String, Bool) -> Void
    let close: () -> Void

    func rij(_ icon: String, _ naam: Text, _ aan: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).frame(width: 24, height: 20)
            naam
            Spacer()
            Toggle("", isOn: aan).toggleStyle(.switch).tint(Brand.aan).labelsHidden().controlSize(.small)
        }
    }

    var body: some View {
        let namen = UitlegPanel.items.map(\.1).filter { $0 != "Open bij inloggen" }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Instellingen")
                Spacer()
                Text("Steve \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                    .foregroundStyle(Brand.tekstZacht)
            }
            HStack(spacing: 12) {
                Image(systemName: "circle.lefthalf.filled").font(.system(size: 16)).frame(width: 24, height: 20)
                Text("Weergave").lineLimit(1).fixedSize()
                HStack(spacing: 0) {
                    ForEach(Instellingen.weergaven, id: \.self) { w in
                        Button(w) { model.weergave = w }.buttonStyle(Segment(on: model.weergave == w))
                    }
                }
                .padding(2)
                .background(Capsule().fill(Brand.knopZacht))
                .frame(maxWidth: .infinity)
            }
            .surface()
            rij("power", Text("Open bij inloggen"), Binding(get: { model.opInloggen }, set: { model.zetInloggen($0) }))
                .surface()
            VStack(alignment: .leading, spacing: 10) {
                rij("switch.2", Text("Alles"), Binding(get: { Instellingen.allesAan(model.uit, namen) },
                                                      set: { on in (on ? namen : namen.reversed()).forEach { zet($0, on) } }))
                Rectangle().fill(Brand.tekst.opacity(0.1)).frame(height: 1)
                ForEach(UitlegPanel.items.filter { namen.contains($0.1) }, id: \.1) { icon, name, _ in
                    rij(icon, UitlegPanel.naam(name), Binding(get: { !model.uit.contains(name) }, set: { zet(name, $0) }))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surface()
            Text("Wat uit staat verdwijnt uit het menu en doet niets meer.").foregroundStyle(Brand.tekstZacht)
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct UitlegPanel: View {
    let close: () -> Void
    static let items: [(String, String, String)] = [
        ("sun.max", "Wakker houden", "Houdt je Mac wakker, ook dichtgeklapt. Stopt op accu bij 10%."),
        ("iphone", "Op afstand werken", "Wakker houden plus de Claude-app en Tailscale, om vanaf je telefoon verder te werken. Uit stopt alleen wat Steve erbij aanzette."),
        ("tray", "Bakje", "Sleep bestanden naar de notch of het icoon van Steve, of schud tijdens het slepen. Klik op het stapeltje voor raster of lijst, spatie toont Quick Look. Sleep ze er later uit; gesloten bakjes staan in het menu."),
        ("server.rack", "Devservers", "Welke lokale servers draaien, met openen en stoppen."),
        ("arrow.triangle.branch", "Git overzicht", "Projecten met wijzigingen die nog niet gecommit of gepusht zijn, of die achterlopen op GitHub, met een knop om bij te werken en een knop naar VS Code."),
        ("terminal", "Claude sessies", "Welke Claude Code-sessies er draaien, met hun titel, in welk project en hoe lang al, met een stopknop."),
        ("eyedropper", "Kleur kiezen ⌃⌘C", "Pak een kleur van je scherm, hij staat meteen op je klembord. In het Kleurenvenster zie je kleurwaarden, contrast en je laatste kleuren."),
        ("speedometer", "Internetsnelheid testen", "Meet download, upload en ping."),
        ("slider.horizontal.3", "Volume per app", "Elke app een eigen volume, en het hoofdvolume. Openen met ⌃⌘V."),
        ("keyboard", "Toetsenbord schoonmaken", "Zet je toetsen uit tot je op Klaar klikt."),
        ("trash", "Apps verwijderen", "Sleep een app erin; Steve vindt de restjes en gooit alles in de prullenmand."),
        ("textformat", "Opmaak weghalen bij kopiëren", "Gekopieerde tekst plak je zonder opmaak."),
        ("music.note", "Apple Muziek blokkeren", "Opent Muziek vanzelf, dan sluit Steve hem en speelt Spotify."),
        ("power", "Open bij inloggen", "Steve start mee als je inlogt."),
    ]

    static func naam(_ name: String) -> Text {
        let p = name.components(separatedBy: " ⌃")
        return p.count == 2 ? Text(p[0]) + Text(" ⌃" + p[1]).foregroundColor(Brand.tekstZacht) : Text(name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Uitleg")
            }
            Lijst(top: 460) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Self.items, id: \.1) { icon, name, text in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: icon).font(.system(size: 16)).frame(width: 24, height: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Self.naam(name)
                                Text(text).foregroundStyle(Brand.tekstZacht).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct Repo: Identifiable, Hashable {
    let path: String
    let branch: String
    let upstream: Bool
    let ahead: Int
    var behind = 0
    let changed: Int
    var id: String { path }
    var name: String { URL(filePath: path).pathComponents.suffix(2).joined(separator: "/") }
    var summary: String {
        var parts: [String] = []
        if changed > 0 { parts.append("\(changed) gewijzigd") }
        if ahead > 0 { parts.append("\(ahead) niet gepusht") }
        if behind > 0 { parts.append("\(behind) achter") }
        if !upstream { parts.append("geen remote") }
        return parts.joined(separator: " · ")
    }
}

extension Array {
    func parallelMap<T>(_ work: (Element) -> T) -> [T] {
        var out = [T?](repeating: nil, count: count)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: count) { i in
            let r = work(self[i])
            lock.withLock { out[i] = r }
        }
        return out.map { $0! }
    }
}

enum Git {
    static var roots: [String] {
        UserDefaults.standard.stringArray(forKey: "gitMappen")
            ?? ["Documents/Projecten", "Documents/RMD Innovations"].map { NSHomeDirectory() + "/" + $0 }.filter { FileManager.default.fileExists(atPath: $0) }
    }
    static let skip: Set<String> = ["node_modules", "Archive", ".Trash", "vendor", "build.noindex"]

    static func parse(_ path: String, _ status: String) -> Repo {
        let lines = status.split(separator: "\n")
        let head = lines.first { $0.hasPrefix("## ") }.map { String($0.dropFirst(3)) } ?? ""
        let branch = head.hasPrefix("No commits yet on ") ? String(head.dropFirst(18))
            : String(head.split(separator: " ").first ?? "").components(separatedBy: "...")[0]
        func count(_ word: String) -> Int { head.range(of: word + " ").flatMap { Int(head[$0.upperBound...].prefix { $0.isNumber }) } ?? 0 }
        return Repo(path: path, branch: branch, upstream: head.contains("..."), ahead: count("ahead"), behind: count("behind"),
                    changed: lines.filter { !$0.hasPrefix("## ") }.count)
    }

    static func find() -> [String] {
        var found: [String] = []
        func walk(_ dir: String, _ depth: Int) {
            let fm = FileManager.default
            if fm.fileExists(atPath: dir + "/.git") { return found.append(dir) }
            guard depth < 5, let items = try? fm.contentsOfDirectory(atPath: dir) else { return }
            for i in items where !i.hasPrefix(".") && !skip.contains(i) {
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: dir + "/" + i, isDirectory: &isDir), isDir.boolValue { walk(dir + "/" + i, depth + 1) }
            }
        }
        roots.forEach { walk($0, 0) }
        return found
    }

    static func git(_ dir: String, _ args: [String], timeout: Double = 30) -> (ok: Bool, out: String) {
        let p = Process()
        p.executableURL = URL(filePath: "/usr/bin/git")
        p.arguments = ["-C", dir] + args
        p.environment = ProcessInfo.processInfo.environment.merging(
            ["GIT_TERMINAL_PROMPT": "0", "GIT_OPTIONAL_LOCKS": "0", "GIT_SSH_COMMAND": "ssh -o BatchMode=yes -o ConnectTimeout=8"]) { $1 }
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return (false, "") }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { if p.isRunning { p.terminate() } }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus == 0, String(decoding: data, as: UTF8.self))
    }

    static func status(_ dirs: [String]) -> [Repo] {
        dirs.parallelMap { d in
            let r = git(d, ["-c", "core.fsmonitor=false", "status", "--porcelain=v1", "--branch"])
            return r.ok ? parse(d, r.out) : nil
        }.compactMap { $0 }
    }

    static func visible(_ repos: [Repo]) -> [Repo] {
        repos.filter { $0.changed > 0 || $0.ahead > 0 || $0.behind > 0 || !$0.upstream }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}

@MainActor
final class GitModel: ObservableObject {
    @Published private(set) var repos: [Repo] = []
    @Published private var scans = 0
    @Published private var fetches = 0
    @Published private(set) var message: String?
    @Published private(set) var pulling = false
    var scanning: Bool { scans > 0 }
    var fetching: Bool { fetches > 0 }
    private var lastFetch = Date.distantPast

    func refresh(force: Bool = false) {
        scans += 1
        message = nil
        let fetch = force || Date().timeIntervalSince(lastFetch) > 300
        if fetch {
            fetches += 1
            lastFetch = Date()
        }
        Task.detached { [weak self] in
            let dirs = Git.find()
            let all = Git.status(dirs)
            await self?.done(Git.visible(all), fetched: false)
            guard fetch else { return }
            let remote = all.filter(\.upstream).map(\.path)
            _ = remote.parallelMap { Git.git($0, ["fetch", "--quiet"]) }
            await self?.done(Git.visible(Git.status(dirs)), fetched: true)
        }
    }

    private func done(_ found: [Repo], fetched: Bool) {
        repos = found
        if fetched { fetches -= 1 } else { scans -= 1 }
    }

    func pull(_ rs: [Repo]) {
        message = nil
        pulling = true
        Task.detached { [weak self] in
            let failed = rs.parallelMap { Git.git($0.path, ["pull", "--ff-only", "--quiet"], timeout: 60).ok ? nil : $0.name }.compactMap { $0 }
            await self?.pulled(failed)
        }
    }

    private func pulled(_ failed: [String]) {
        pulling = false
        if !failed.isEmpty { message = "\(failed.joined(separator: ", ")) bijwerken lukte niet. Commit of push eerst je eigen werk, of los het op in VS Code." }
        let keep = message
        refresh()
        message = keep
    }

    func kies() {
        let p = NSOpenPanel()
        p.canChooseDirectories = true
        p.canChooseFiles = false
        p.allowsMultipleSelection = true
        p.prompt = "Kies"
        p.message = "Kies de mappen waar je projecten in staan. Steve kijkt daar tot 5 mappen diep."
        p.directoryURL = URL(filePath: NSHomeDirectory() + "/Documents")
        guard p.runModal() == .OK else { return }
        UserDefaults.standard.set(p.urls.map(\.path), forKey: "gitMappen")
        refresh(force: true)
    }

    func open(_ r: Repo) {
        let config = NSWorkspace.OpenConfiguration()
        guard let code = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.microsoft.VSCode") else {
            NSWorkspace.shared.open(URL(filePath: r.path))
            return
        }
        NSWorkspace.shared.open([URL(filePath: r.path)], withApplicationAt: code, configuration: config)
    }
}

struct GitPanel: View {
    @ObservedObject var model: GitModel
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Git overzicht")
                if model.scanning || model.fetching || model.pulling { ProgressView().controlSize(.small) }
                if model.fetching { Text("Ophalen…").foregroundStyle(Brand.tekstZacht).lineLimit(1) }
                else if model.pulling { Text("Bijwerken…").foregroundStyle(Brand.tekstZacht).lineLimit(1) }
                Spacer()
                Button { model.kies() } label: { Image(systemName: "folder").fontWeight(.semibold) }
                    .buttonStyle(Knop(round: true))
                    .help("Mappen kiezen. Nu: " + Git.roots.map { URL(filePath: $0).lastPathComponent }.joined(separator: ", "))
                if model.repos.contains(where: { $0.behind > 0 }) {
                    Button { model.pull(model.repos.filter { $0.behind > 0 }) } label: { Image(systemName: "arrow.down").fontWeight(.semibold) }
                        .buttonStyle(Knop(round: true))
                        .help("Alles bijwerken met wat er op GitHub staat")
                        .disabled(model.pulling || model.fetching)
                }
                Button { model.refresh(force: true) } label: { Image(systemName: "arrow.clockwise").fontWeight(.semibold) }
                    .buttonStyle(Knop(round: true))
                    .help("Opnieuw kijken")
                    .disabled(model.scanning)
            }
            if Git.roots.isEmpty {
                VStack(spacing: 10) {
                    Text("Kies eerst de map waar je projecten in staan.").foregroundStyle(Brand.tekstZacht)
                    Button("Mappen kiezen") { model.kies() }.buttonStyle(Knop())
                }
                .frame(maxWidth: .infinity, minHeight: 60)
                .surface()
            } else if model.repos.isEmpty {
                Text(model.scanning ? "Projecten bekijken…" : "Alles is gecommit en gepusht.").foregroundStyle(Brand.tekstZacht)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .surface()
            } else {
                Lijst {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(model.repos) { r in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(r.name).lineLimit(1).truncationMode(.middle)
                                    HStack(spacing: 0) {
                                        Text(r.branch).lineLimit(1)
                                        if !r.summary.isEmpty { Text(" · " + r.summary).lineLimit(1).layoutPriority(1) }
                                    }
                                    .foregroundStyle(Brand.tekstZacht)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .help([r.name, r.branch, r.summary].filter { !$0.isEmpty }.joined(separator: " · "))
                                if r.behind > 0 {
                                    Button { model.pull([r]) } label: { Image(systemName: "arrow.down").fontWeight(.semibold) }
                                        .buttonStyle(Knop(round: true))
                                        .help("Bijwerken met wat er op GitHub staat")
                                }
                                Button { model.open(r) } label: { Image(systemName: "chevron.left.forwardslash.chevron.right").fontWeight(.semibold) }
                                    .buttonStyle(Knop(round: true))
                                    .help("Open in VS Code")
                            }
                        }
                    }
                }
            }
            if let m = model.message {
                Text(m).foregroundStyle(Brand.tekstZacht).fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct ClaudeSessie: Identifiable, Hashable {
    let pid: Int32
    let seconds: Int
    let cpu: Double
    let bron: String
    var sessie: String?
    var map = ""
    var titel: String?
    var id: Int32 { pid }
}

enum Claude {
    static func seconds(_ etime: String) -> Int {
        let dayParts = etime.split(separator: "-")
        let days = dayParts.count == 2 ? Int(dayParts[0]) ?? 0 : 0
        let clock = (dayParts.last ?? "").split(separator: ":").compactMap { Int($0) }
        return days * 86400 + clock.reduce(0) { $0 * 60 + $1 }
    }

    static func bron(_ command: String) -> String {
        command.contains("/.vscode/") ? "VS Code" : command.contains("/Application Support/Claude/") ? "Claude-app" : "Terminal"
    }

    static func duur(_ s: Int) -> String {
        let d = s / 86400, h = s % 86400 / 3600, m = s % 3600 / 60
        return d > 0 ? "\(d) d \(h) u" : h > 0 ? "\(h) u \(m) min" : "\(max(m, 1)) min"
    }

    static func parse(_ ps: String) -> [ClaudeSessie] {
        ps.split(separator: "\n").compactMap { line in
            let f = line.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
            guard f.count == 4, let pid = Int32(f[0]), let cpu = Double(f[2].replacingOccurrences(of: ",", with: ".")) else { return nil }
            let command = String(f[3])
            let exe = command.components(separatedBy: " -").first ?? ""
            guard command == "claude" || command.hasPrefix("claude ")
                    || ((exe.hasPrefix("/") || exe.hasPrefix("node /")) && exe.hasSuffix("/claude")) else { return nil }
            let sessie = command.range(of: "--resume=").map { String(command[$0.upperBound...].prefix { $0 != " " }) }
            return ClaudeSessie(pid: pid, seconds: seconds(String(f[1])), cpu: cpu, bron: bron(command), sessie: sessie)
        }
    }

    static func titel(_ grep: String) -> String? {
        let lines = grep.split(separator: "\n")
        return (lines.last { $0.contains("customTitle") } ?? lines.last).flatMap { line in
            line.range(of: "\":\"").map { String(line[$0.upperBound...].dropLast()) }
        }.flatMap { $0.isEmpty ? nil : $0 }
    }

    static func titel(sessie: String) -> String? {
        let root = NSHomeDirectory() + "/.claude/projects"
        guard let dirs = try? FileManager.default.contentsOfDirectory(atPath: root),
              let file = dirs.map({ "\(root)/\($0)/\(sessie).jsonl" }).first(where: FileManager.default.fileExists) else { return nil }
        return titel(DevModel.run(["-o", "-E", "\"(customTitle|aiTitle)\":\"[^\"]*\"", file], tool: "/usr/bin/grep"))
    }

    static func scan(known: [String: String]) -> [ClaudeSessie] {
        parse(DevModel.run(["-axo", "pid=,etime=,%cpu=,args="], tool: "/bin/ps")).map { s in
            var s = s
            s.map = DevModel.cwd(s.pid).map(DevModel.folderName) ?? "?"
            s.titel = s.sessie.flatMap { known[$0] ?? titel(sessie: $0) }
            return s
        }
        .sorted { $0.seconds < $1.seconds }
    }
}

@MainActor
final class ClaudeModel: ObservableObject {
    @Published private(set) var sessies: [ClaudeSessie] = []
    @Published private(set) var geladen = false
    private var timer: Timer?
    private var titels: [String: String] = [:]
    private var busy = false

    func refresh() {
        guard !busy else { return }
        busy = true
        let known = titels
        Task.detached { [weak self] in
            let found = Claude.scan(known: known)
            await self?.show(found)
        }
    }

    private func show(_ found: [ClaudeSessie]) {
        sessies = found
        geladen = true
        busy = false
        for s in found { if let id = s.sessie, let t = s.titel { titels[id] = t } }
    }

    func start() {
        titels = [:]
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in MainActor.assumeIsolated { self.refresh() } }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func kill(_ s: ClaudeSessie) {
        Darwin.kill(s.pid, SIGTERM)
        sessies.removeAll { $0.pid == s.pid }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated { self.refresh() } }
    }
}

struct ClaudePanel: View {
    @ObservedObject var model: ClaudeModel
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Claude sessies")
                Spacer()
            }
            Lijst {
                VStack(alignment: .leading, spacing: 10) {
                    if model.sessies.isEmpty {
                        Text(model.geladen ? "Er draait geen Claude sessie." : "Sessies zoeken…").foregroundStyle(Brand.tekstZacht)
                            .frame(maxWidth: .infinity, minHeight: 60)
                    }
                    ForEach(model.sessies) { s in
                        let rest = "\(s.bron) · \(Claude.duur(s.seconds)) · \(Int(s.cpu.rounded()))% cpu"
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.titel ?? s.map).lineLimit(1)
                                HStack(spacing: 0) {
                                    if s.titel != nil { Text(s.map).lineLimit(1).truncationMode(.middle) }
                                    Text((s.titel == nil ? "" : " · ") + rest).lineLimit(1).layoutPriority(1)
                                }
                                .foregroundStyle(Brand.tekstZacht)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .help([s.titel, s.map, rest].compactMap { $0 }.joined(separator: " · "))
                            Button { model.kill(s) } label: { Image(systemName: "stop.fill") }
                                .buttonStyle(Knop(round: true))
                                .help("Stop deze sessie")
                        }
                    }
                }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct DevPanel: View {
    @ObservedObject var model: DevModel
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Devservers")
                Spacer()
            }
            Lijst {
                VStack(alignment: .leading, spacing: 10) {
                    if model.servers.isEmpty {
                        Text(model.geladen ? "Er draait geen devserver." : "Servers zoeken…").foregroundStyle(Brand.tekstZacht)
                            .frame(maxWidth: .infinity, minHeight: 60)
                    }
                    ForEach(model.servers) { s in
                        HStack(spacing: 10) {
                            Text(String(s.port)).font(Brand.font(19).monospacedDigit()).lineLimit(1).fixedSize().frame(width: 72, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.folder ?? s.tool).lineLimit(1).truncationMode(.middle)
                                Text(s.label.isEmpty ? s.tool : s.label).foregroundStyle(Brand.tekstZacht).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .help(s.folder ?? s.tool)
                            Button { model.open(s) } label: { Image(systemName: "globe").fontWeight(.semibold) }
                                .buttonStyle(Knop(round: true))
                                .help("Open localhost:\(String(s.port))")
                            Button { model.kill(s) } label: { Image(systemName: "stop.fill") }
                                .buttonStyle(Knop(round: true))
                                .help("Stop deze server")
                        }
                    }
                }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct SpeedPanel: View {
    @ObservedObject var model: SpeedModel
    let close: () -> Void

    func big(_ label: String, _ symbol: String, _ v: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(label, systemImage: symbol).foregroundStyle(Brand.tekstZacht)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(!model.running && model.down == 0 && model.up == 0 ? "–" : "\(Int(v))").font(Brand.font(34).monospacedDigit())
                Text("Mbps").foregroundStyle(Brand.tekstZacht)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Internetsnelheid")
                if model.running { ProgressView().controlSize(.small) }
                if !model.status.isEmpty { Text(model.status).foregroundStyle(Brand.tekstZacht).lineLimit(1) }
                Spacer()
                Button { model.start() } label: { Image(systemName: "arrow.clockwise").fontWeight(.semibold) }
                    .buttonStyle(Knop(fill: Brand.lime, hover: Brand.limeHover, round: true))
                    .help("Opnieuw testen")
                    .disabled(model.running)
            }
            HStack(spacing: 8) {
                big("Download", "arrow.down.circle", model.down)
                big("Upload", "arrow.up.circle", model.up)
            }
            let extra = [model.wifi, model.running ? nil : model.ping.map { "ping \(Int($0.rounded())) ms" }].compactMap { $0 }
            if !extra.isEmpty { Text(extra.joined(separator: " · ")).foregroundStyle(Brand.tekstZacht).lineLimit(1) }
            if !model.history.isEmpty {
                HStack {
                    Text("Geschiedenis").foregroundStyle(Brand.tekstZacht)
                    Spacer()
                    Button("Wissen") { model.clearHistory() }.buttonStyle(Knop())
                }
                Lijst(top: 240) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(model.history, id: \.self) { m in
                        VStack(alignment: .leading, spacing: 1) {
                            Text(Snelheid.dateFormat.string(from: m.date)).font(Brand.font(11)).foregroundStyle(Brand.tekstZacht)
                            HStack(spacing: 0) {
                                Text("↓ \(Int(m.down))").fixedSize().frame(width: 52, alignment: .leading)
                                Spacer(minLength: 8)
                                Text("↑ \(Int(m.up))").fixedSize().frame(width: 52, alignment: .leading)
                                Spacer(minLength: 8)
                                Text(m.ping.map { "\(Int($0.rounded())) ms" } ?? "").fixedSize().frame(width: 52, alignment: .leading)
                                Spacer(minLength: 8)
                                Text(m.wifi ?? "").foregroundStyle(Brand.tekstZacht).lineLimit(1).truncationMode(.tail)
                                    .frame(width: 110, alignment: .trailing).help(m.wifi ?? "")
                            }
                        }
                    }
                }
                .font(Brand.font(13).monospacedDigit())
                }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

struct Restje: Identifiable, Hashable {
    let url: URL
    let size: Int64
    var on = true
    var id: URL { url }
}

struct OpruimApp: Identifiable {
    let url: URL
    let id: String
    var items: [Restje] = []
    var scanning = true
    var name: String { url.deletingPathExtension().lastPathComponent }
}

@MainActor
final class Opruimer: ObservableObject {
    @Published var apps: [OpruimApp] = []
    @Published private(set) var message: String?
    @Published var dragging = false

    nonisolated static let places = ["Application Support", "Application Scripts", "Caches", "Containers", "Cookies", "Group Containers",
                                     "HTTPStorages", "LaunchAgents", "Logs", "Preferences", "Preferences/ByHost", "Saved Application State", "WebKit"]

    nonisolated static func matches(_ entry: String, id: String, names: [String], otherApp: (String) -> Bool = { _ in false }) -> Bool {
        let e = entry.lowercased(), id = id.lowercased()
        if e.hasPrefix(id + ".") {
            let ext = [".plist", ".savedstate", ".binarycookies"].first { e.hasSuffix($0) } ?? ""
            let rest = String(entry.dropLast(ext.count))
            return rest.lowercased() == id || !otherApp(rest)
        }
        return e == id || e.hasSuffix("." + id) || names.contains { $0.lowercased() == e }
    }

    nonisolated static func leftovers(id: String, names: [String], app: URL) -> [URL] {
        let lib = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library")
        let otherApp = { (other: String) -> Bool in
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: other).map { !$0.path.hasPrefix(app.path + "/") } ?? false
        }
        return places.flatMap { place in
            let dir = lib.appending(path: place)
            let entries = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
            return entries.filter { matches($0, id: id, names: names, otherApp: otherApp) }.map { dir.appending(path: $0) }
        }
    }

    nonisolated static func size(_ url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey]
        var total = Int64((try? url.resourceValues(forKeys: keys).totalFileAllocatedSize) ?? 0)
        let e = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys))
        while let u = e?.nextObject() as? URL { total += Int64((try? u.resourceValues(forKeys: keys).totalFileAllocatedSize) ?? 0) }
        return total
    }

    var scanning: Bool { apps.contains(where: \.scanning) }
    var chosen: [Restje] { apps.flatMap(\.items).filter(\.on) }
    var total: Int64 { chosen.reduce(0) { $0 + $1.size } }

    func load(_ urls: [URL]) {
        message = nil
        var skipped: [String] = []
        for url in urls {
            guard url.pathExtension == "app", let b = Bundle(url: url), let id = b.bundleIdentifier, id.contains("."),
                  !id.hasPrefix("com.apple."), !url.path.hasPrefix("/System") else {
                skipped.append(url.deletingPathExtension().lastPathComponent)
                continue
            }
            guard !apps.contains(where: { $0.id == id }) else { continue }
            let names = [url.deletingPathExtension().lastPathComponent, b.object(forInfoDictionaryKey: "CFBundleName") as? String].compactMap { $0 }
            apps.append(OpruimApp(url: url, id: id))
            let installed = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            let copy = installed.map { $0.resolvingSymlinksInPath().path != url.resolvingSymlinksInPath().path } ?? false
            Task.detached { [weak self] in
                let found = [Restje(url: url, size: Self.size(url))]
                    + Self.leftovers(id: id, names: names, app: url).map { Restje(url: $0, size: Self.size($0), on: !copy) }
                await self?.show(found, for: id, copy: copy ? installed : nil)
            }
        }
        if !skipped.isEmpty { message = "\(skipped.joined(separator: ", ")) \(skipped.count == 1 ? "kan" : "kunnen") niet weg." }
    }

    private func show(_ found: [Restje], for id: String, copy: URL?) {
        guard let i = apps.firstIndex(where: { $0.id == id }) else { return }
        apps[i].items = found
        apps[i].scanning = false
        if let copy {
            message = "\(apps[i].name) staat ook in \((copy.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath), restjes staan uit."
        }
    }

    nonisolated static func finderScript(_ urls: [URL]) -> String {
        let files = urls.map { "POSIX file \"" + $0.path.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\"" }
        return "tell application \"Finder\" to delete {" + files.joined(separator: ", ") + "}"
    }

    func choose() {
        let p = NSOpenPanel()
        p.allowedContentTypes = [.application]
        p.allowsMultipleSelection = true
        p.directoryURL = URL(filePath: "/Applications")
        if p.runModal() == .OK { load(p.urls) }
    }

    func remove(_ id: String) { apps.removeAll { $0.id == id } }

    func reset() {
        apps = []
        message = nil
    }

    func trash() {
        let running = apps.filter { !NSRunningApplication.runningApplications(withBundleIdentifier: $0.id).isEmpty }.map(\.name)
        guard running.isEmpty else {
            message = "Stop eerst \(running.count == 1 ? running[0] : "\(running.count) apps") en klik dan opnieuw."
            return
        }
        let urls = chosen.map(\.url)
        let freed = total
        NSWorkspace.shared.recycle(urls) { [weak self] trashed, error in
            let rest = urls.filter { trashed[$0] == nil }, fout = error?.localizedDescription
            Task.detached { [weak self] in
                let left = fout == nil || Opruimer.finder(rest) ? [] : rest
                await self?.trashed(left: left, fout: fout, freed: freed)
            }
        }
    }

    private func trashed(left: [URL], fout: String?, freed: Int64) {
        if let fout, !left.isEmpty {
            for i in apps.indices { apps[i].items.removeAll { !left.contains($0.url) } }
            apps.removeAll { $0.items.isEmpty }
            message = "Niet alles kon weg: \(fout)"
        } else {
            reset()
            message = "In de prullenmand. Na legen \(ByteCountFormatter.string(fromByteCount: freed, countStyle: .file)) vrij."
        }
    }

    nonisolated static func finder(_ urls: [URL]) -> Bool {
        let p = Process()
        p.executableURL = URL(filePath: "/usr/bin/osascript")
        p.arguments = ["-e", finderScript(urls)]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }
}

struct OpruimPanel: View {
    @ObservedObject var model: Opruimer
    let close: () -> Void

    func size(_ n: Int64) -> String {
        let f = ByteCountFormatter()
        f.allowsNonnumericFormatting = false
        return f.string(fromByteCount: n)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Apps verwijderen")
                Spacer()
                if !model.apps.isEmpty {
                    Button { model.reset() } label: { Image(systemName: "eraser").fontWeight(.semibold) }
                        .buttonStyle(Knop(round: true))
                        .help("Lijst leegmaken. Er wordt niets verwijderd.")
                    Button { model.choose() } label: { Image(systemName: "plus").fontWeight(.semibold) }
                        .buttonStyle(Knop(round: true))
                        .help("App toevoegen")
                }
            }
            if model.apps.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "arrow.down.app").font(.system(size: 36, weight: .light))
                    Text(model.dragging ? "Laat los" : "Sleep apps hierheen")
                    Button("Apps kiezen") { model.choose() }.buttonStyle(Knop()).opacity(model.dragging ? 0 : 1)
                }
                .frame(maxWidth: .infinity, minHeight: 130)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10).fill(model.dragging ? Brand.lime : Brand.kaart))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Brand.tekst.opacity(model.dragging ? 0.8 : 0.15), style: StrokeStyle(lineWidth: 2, dash: [7, 5])))
                .modifier(OpLime(on: model.dragging))
                if let m = model.message { Text(m).foregroundStyle(Brand.tekstZacht).lineLimit(1).truncationMode(.tail) }
            } else {
                Lijst {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach($model.apps) { $a in
                            HStack(spacing: 8) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: a.url.path)).resizable().frame(width: 28, height: 28)
                                Text(a.name).lineLimit(1)
                                if a.scanning { ProgressView().controlSize(.small) }
                                Spacer()
                                Button { model.remove(a.id) } label: { Image(systemName: "minus").fontWeight(.semibold) }
                                    .buttonStyle(Knop(round: true))
                                    .help("Uit de lijst halen. Er wordt niets verwijderd.")
                            }
                            .padding(.top, a.id == model.apps.first?.id ? 0 : 8)
                            ForEach($a.items) { $r in
                                Toggle(isOn: $r.on) {
                                    HStack {
                                        Text((r.url.path as NSString).abbreviatingWithTildeInPath).lineLimit(1).truncationMode(.middle)
                                        Spacer()
                                        Text(size(r.size)).foregroundStyle(Brand.tekstZacht).monospacedDigit()
                                    }
                                }
                                .toggleStyle(.checkbox)
                                .tint(Brand.aan)
                            }
                        }
                    }
                }
                HStack {
                    Text(model.message ?? (model.scanning ? "Zoeken…" : "\(model.chosen.count) onderdelen · \(size(model.total))"))
                        .foregroundStyle(Brand.tekstZacht)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button("Naar prullenmand") { model.trash() }
                        .buttonStyle(Knop(fill: Brand.lime, hover: Brand.limeHover))
                        .disabled(model.scanning || model.total == 0)
                        .fixedSize()
                }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
        .overlay {
            if model.dragging && !model.apps.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "arrow.down.app").font(.system(size: 36, weight: .light))
                    Text("Laat los om toe te voegen")
                }
                .font(Brand.font(13))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 10).fill(Brand.lime))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Brand.tekst.opacity(0.8), style: StrokeStyle(lineWidth: 2, dash: [7, 5])))
                .modifier(OpLime(on: true))
                .padding(8)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            model.load(urls)
            return !urls.isEmpty
        } isTargeted: { model.dragging = $0 }
    }
}

enum Mixer {
    static let graceSeconds: TimeInterval = 30

    static func gain(_ percent: Double, muted: Bool) -> Float {
        muted ? 0 : Float(pow(min(max(percent, 0), 100) / 100, 2))
    }

    static func wantsTap(percent: Double, muted: Bool, playing: Bool, quiet: TimeInterval) -> Bool {
        (muted || percent < 100) && (playing || quiet < graceSeconds)
    }

    static func appID(_ bundle: String) -> String {
        let parts = bundle.split(separator: ".")
        guard let i = parts.firstIndex(where: { $0.lowercased().hasPrefix("helper") }), i >= 2 else { return bundle }
        return parts[..<i].joined(separator: ".")
    }

    static func owner(_ pid: pid_t, parent: (pid_t) -> pid_t?, isApp: (pid_t) -> Bool) -> pid_t? {
        var p = pid
        for _ in 0..<6 {
            if isApp(p) { return p }
            guard let up = parent(p), up > 1, up != p else { return nil }
            p = up
        }
        return nil
    }

    static func render(_ inData: UnsafePointer<AudioBufferList>, _ outData: UnsafeMutablePointer<AudioBufferList>,
                       _ g: UnsafeMutablePointer<Float>, split: Bool) {
        let input = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inData))
        let output = UnsafeMutableAudioBufferListPointer(outData)
        let (from, to) = (g[1], g[0])
        g[1] = to
        var left: UnsafeMutablePointer<Float>?, right: UnsafeMutablePointer<Float>?
        var stride = 1, inFrames = 0
        if split, input.count >= 2 {
            let (l, r) = (input[input.count - 2], input[input.count - 1])
            left = l.mData?.assumingMemoryBound(to: Float.self)
            right = r.mData?.assumingMemoryBound(to: Float.self)
            inFrames = Int(min(l.mDataByteSize, r.mDataByteSize)) / 4
        } else if let b = input.last(where: { $0.mData != nil }), let p = b.mData?.assumingMemoryBound(to: Float.self) {
            stride = Int(max(b.mNumberChannels, 1))
            left = p
            right = stride > 1 ? p + 1 : p
            inFrames = Int(b.mDataByteSize) / 4 / stride
        }
        var total = 0
        for b in output { total += Int(b.mNumberChannels) }
        var ch = 0
        for b in output {
            let n = Int(max(b.mNumberChannels, 1))
            defer { ch += n }
            guard let d = b.mData?.assumingMemoryBound(to: Float.self) else { continue }
            let frames = Int(b.mDataByteSize) / 4 / n
            for f in 0..<frames {
                let gain = from + (to - from) * Float(f + 1) / Float(frames)
                let (l, r) = f < inFrames ? (left?[f * stride] ?? 0, right?[f * stride] ?? 0) : (0, 0)
                for c in 0..<n {
                    let k = ch + c
                    d[f * n + c] = (total == 1 ? (l + r) / 2 : k == 0 ? l : k == 1 ? r : 0) * gain
                }
            }
        }
    }
}

enum Geluid {
    static let system = AudioObjectID(kAudioObjectSystemObject)

    static func address(_ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: s, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    static func value<T>(_ id: AudioObjectID, _ s: AudioObjectPropertySelector, _ initial: T, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> T? {
        var a = address(s, scope), v = initial, size = UInt32(MemoryLayout<T>.size)
        let status = withUnsafeMutableBytes(of: &v) { AudioObjectGetPropertyData(id, &a, 0, nil, &size, $0.baseAddress!) }
        return status == noErr ? v : nil
    }

    static func set<T>(_ id: AudioObjectID, _ s: AudioObjectPropertySelector, _ value: T, _ scope: AudioObjectPropertyScope) {
        var a = address(s, scope), v = value
        _ = withUnsafeBytes(of: &v) { AudioObjectSetPropertyData(id, &a, 0, nil, UInt32($0.count), $0.baseAddress!) }
    }

    static func settable(_ id: AudioObjectID, _ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope) -> Bool {
        var a = address(s, scope), ok: DarwinBoolean = false
        return AudioObjectHasProperty(id, &a) && AudioObjectIsPropertySettable(id, &a, &ok) == noErr && ok.boolValue
    }

    static func list(_ id: AudioObjectID, _ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> [AudioObjectID] {
        var a = address(s, scope), size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &a, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(id, &a, 0, nil, &size, &ids) == noErr else { return [] }
        return Array(ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    static func string(_ id: AudioObjectID, _ s: AudioObjectPropertySelector) -> String? {
        var a = address(s), v: Unmanaged<CFString>?, size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &a, 0, nil, &size, &v) == noErr else { return nil }
        return v?.takeRetainedValue() as String?
    }

    static func defaultOutput() -> String? {
        value(system, kAudioHardwarePropertyDefaultOutputDevice, AudioObjectID(0)).flatMap { string($0, kAudioDevicePropertyDeviceUID) }
    }

    static let responsible: (@convention(c) (pid_t) -> pid_t)? = dlsym(dlopen(nil, RTLD_NOW), "responsibility_get_pid_responsible_for_pid")
        .map { unsafeBitCast($0, to: (@convention(c) (pid_t) -> pid_t).self) }

    static func parent(_ pid: pid_t) -> pid_t? {
        if let r = responsible?(pid), r > 1, r != pid { return r }
        var info = proc_bsdinfo()
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, Int32(MemoryLayout<proc_bsdinfo>.size)) > 0 else { return nil }
        return pid_t(info.pbi_ppid)
    }

    static func isApp(_ pid: pid_t) -> Bool {
        guard let a = NSRunningApplication(processIdentifier: pid) else { return false }
        guard let url = a.bundleURL, url.pathExtension == "app", a.activationPolicy != .prohibited else { return false }
        return a.activationPolicy == .regular || !url.deletingLastPathComponent().path.contains(".app/")
    }

    static let tcc = dlopen("/System/Library/PrivateFrameworks/TCC.framework/Versions/A/TCC", RTLD_NOW)

    static func permission() -> Int? {
        guard let f = dlsym(tcc, "TCCAccessPreflight") else { return nil }
        return unsafeBitCast(f, to: (@convention(c) (CFString, CFDictionary?) -> Int).self)("kTCCServiceAudioCapture" as CFString, nil)
    }

    static func ask(_ done: @escaping @convention(block) (Bool) -> Void) -> Bool {
        guard let f = dlsym(tcc, "TCCAccessRequest") else { return false }
        unsafeBitCast(f, to: (@convention(c) (CFString, CFDictionary?, @escaping @convention(block) (Bool) -> Void) -> Void).self)(
            "kTCCServiceAudioCapture" as CFString, nil, done)
        return true
    }
}

final class Kraan {
    let processes: [AudioObjectID]
    let device: String
    let gain = UnsafeMutablePointer<Float>.allocate(capacity: 2)
    private(set) var working = false
    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var aggregate = AudioObjectID(kAudioObjectUnknown)
    private var proc: AudioDeviceIOProcID?

    init(processes: [AudioObjectID], device: String, gain g: Float) {
        self.processes = processes
        self.device = device
        gain.initialize(repeating: g, count: 2)
        let d = CATapDescription(stereoMixdownOfProcesses: processes)
        d.name = "Steve volume"
        d.uuid = UUID()
        d.isPrivate = true
        d.muteBehavior = .mutedWhenTapped
        guard AudioHardwareCreateProcessTap(d, &tap) == noErr else { stop(); return }
        let spec: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Steve volume",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: device,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: device]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: true, kAudioSubTapUIDKey: d.uuid.uuidString]],
        ]
        guard AudioHardwareCreateAggregateDevice(spec as CFDictionary, &aggregate) == noErr else { stop(); return }
        let format = Geluid.value(tap, kAudioTapPropertyFormat, AudioStreamBasicDescription())
        let split = (format?.mFormatFlags ?? 0) & kAudioFormatFlagIsNonInterleaved != 0 && (format?.mChannelsPerFrame ?? 0) >= 2
        let buffer = gain
        guard AudioDeviceCreateIOProcIDWithBlock(&proc, aggregate, nil, { _, input, _, output, _ in
            Mixer.render(input, output, buffer, split: split)
        }) == noErr, let proc else { stop(); return }
        let inputs = Geluid.list(aggregate, kAudioDevicePropertyStreams, kAudioObjectPropertyScopeInput).count
        if inputs > 1 {
            let offset = MemoryLayout<AudioHardwareIOProcStreamUsage>.offset(of: \.mStreamIsOn)!
            let raw = UnsafeMutableRawPointer.allocate(byteCount: offset + 4 * inputs, alignment: 8)
            defer { raw.deallocate() }
            raw.storeBytes(of: unsafeBitCast(proc, to: UnsafeMutableRawPointer.self), as: UnsafeMutableRawPointer.self)
            raw.storeBytes(of: UInt32(inputs), toByteOffset: MemoryLayout<UnsafeMutableRawPointer>.size, as: UInt32.self)
            for i in 0..<inputs { raw.storeBytes(of: i == inputs - 1 ? 1 : 0, toByteOffset: offset + 4 * i, as: UInt32.self) }
            var a = Geluid.address(kAudioDevicePropertyIOProcStreamUsage, kAudioObjectPropertyScopeInput)
            AudioObjectSetPropertyData(aggregate, &a, 0, nil, UInt32(offset + 4 * inputs), raw)
        }
        guard AudioDeviceStart(aggregate, proc) == noErr else { stop(); return }
        working = true
    }

    func stop() {
        if let proc {
            AudioDeviceStop(aggregate, proc)
            AudioDeviceDestroyIOProcID(aggregate, proc)
        }
        proc = nil
        if aggregate != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(aggregate) }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
        (aggregate, tap, working) = (AudioObjectID(kAudioObjectUnknown), AudioObjectID(kAudioObjectUnknown), false)
    }

    deinit {
        stop()
        gain.deallocate()
    }
}

struct GeluidApp: Identifiable {
    let id: String
    let name: String
    let icon: NSImage
    var processes: [AudioObjectID] = []
    var playing = false
    var device: AudioObjectID?
}

@MainActor
final class VolumeModel: ObservableObject {
    let defaults = UserDefaults.standard
    @Published private(set) var apps: [GeluidApp] = []
    @Published private(set) var denied = false
    @Published private(set) var master: Double?
    @Published private(set) var masterMuted = false
    @Published private(set) var deviceName = ""
    @Published private(set) var volumes = UserDefaults.standard.dictionary(forKey: "appVolumes") as? [String: Double] ?? [:] {
        didSet { defaults.set(volumes, forKey: "appVolumes") }
    }
    @Published private(set) var muted = Set(UserDefaults.standard.stringArray(forKey: "appMuted") ?? []) {
        didSet { defaults.set(muted.sorted(), forKey: "appMuted") }
    }
    @Published var on = UserDefaults.standard.object(forKey: "appVolumeOn") as? Bool ?? true {
        didSet {
            defaults.set(on, forKey: "appVolumeOn")
            apply()
        }
    }
    var panelOpen = false
    private var present: [String: GeluidApp] = [:]
    private var heard: [String: Date] = [:]
    private var taps: [String: Kraan] = [:]
    private var watched = Set<AudioObjectID>()
    private var queued = false
    private var asking = false
    private lazy var listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in MainActor.assumeIsolated { self?.poke() } }

    func start() {
        for s in [kAudioHardwarePropertyProcessObjectList, kAudioHardwarePropertyDefaultOutputDevice] {
            var a = Geluid.address(s)
            AudioObjectAddPropertyListenerBlock(Geluid.system, &a, .main, listener)
        }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            MainActor.assumeIsolated { if self.panelOpen || !self.taps.isEmpty { self.scan() } }
        }
        scan()
    }

    func open() {
        panelOpen = true
        scan()
    }

    func percent(_ id: String) -> Double { volumes[id] ?? 100 }
    func isMuted(_ id: String) -> Bool { muted.contains(id) }

    func set(_ id: String, _ p: Double) {
        volumes[id] = p >= 99.5 ? nil : p.rounded()
        if p > 0 { muted.remove(id) }
        apply()
    }

    func toggleMute(_ id: String) {
        if muted.remove(id) == nil { muted.insert(id) }
        apply()
    }

    var canReset: Bool { !volumes.isEmpty || !muted.isEmpty }

    func reset() {
        volumes = [:]
        muted = []
        apply()
    }

    func stopAll() { taps = [:] }

    private var output: AudioObjectID? { Geluid.value(Geluid.system, kAudioHardwarePropertyDefaultOutputDevice, AudioObjectID(0)) }

    func readMaster() {
        guard let d = output else { return master = nil }
        let out = kAudioDevicePropertyScopeOutput
        deviceName = Geluid.string(d, kAudioObjectPropertyName) ?? ""
        master = Geluid.settable(d, kAudioHardwareServiceDeviceProperty_VirtualMainVolume, out)
            ? Geluid.value(d, kAudioHardwareServiceDeviceProperty_VirtualMainVolume, Float32(0), out).map { Double($0) * 100 } : nil
        masterMuted = Geluid.value(d, kAudioDevicePropertyMute, UInt32(0), out) == 1
    }

    func setMaster(_ p: Double) {
        guard let d = output else { return }
        Geluid.set(d, kAudioHardwareServiceDeviceProperty_VirtualMainVolume, Float32(p / 100), kAudioDevicePropertyScopeOutput)
        if p > 0, masterMuted { Geluid.set(d, kAudioDevicePropertyMute, UInt32(0), kAudioDevicePropertyScopeOutput) }
        readMaster()
    }

    func toggleMasterMute() {
        guard let d = output else { return }
        Geluid.set(d, kAudioDevicePropertyMute, UInt32(masterMuted ? 0 : 1), kAudioDevicePropertyScopeOutput)
        readMaster()
    }

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }

    private func poke() {
        guard !queued else { return }
        queued = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            MainActor.assumeIsolated {
                self.queued = false
                self.scan()
            }
        }
    }

    private func watch(_ obj: AudioObjectID) {
        guard watched.insert(obj).inserted else { return }
        for (s, scope) in [(kAudioProcessPropertyIsRunningOutput, kAudioObjectPropertyScopeGlobal), (kAudioProcessPropertyDevices, kAudioObjectPropertyScopeOutput)] {
            var a = Geluid.address(s, scope)
            AudioObjectAddPropertyListenerBlock(obj, &a, .main, listener)
        }
    }

    func scan() {
        var found: [String: GeluidApp] = [:]
        let me = getpid(), objects = Geluid.list(Geluid.system, kAudioHardwarePropertyProcessObjectList)
        watched.formIntersection(objects)
        for obj in objects {
            watch(obj)
            guard let pid = Geluid.value(obj, kAudioProcessPropertyPID, pid_t(0)), pid > 0, pid != me else { continue }
            let bundle = Geluid.string(obj, kAudioProcessPropertyBundleID) ?? ""
            let owner = Mixer.owner(pid, parent: Geluid.parent, isApp: Geluid.isApp).flatMap { NSRunningApplication(processIdentifier: $0) }
            guard let id = owner?.bundleIdentifier ?? (bundle.isEmpty ? nil : Mixer.appID(bundle)) else { continue }
            var a = found[id] ?? {
                let app = owner ?? NSRunningApplication.runningApplications(withBundleIdentifier: id).first
                return GeluidApp(id: id, name: app?.localizedName ?? String(id.split(separator: ".").last ?? ""),
                                 icon: app?.icon ?? NSImage(systemSymbolName: "speaker.wave.2.fill", accessibilityDescription: nil) ?? NSImage())
            }()
            a.processes.append(obj)
            if Geluid.value(obj, kAudioProcessPropertyIsRunningOutput, UInt32(0)) == 1 {
                a.playing = true
                a.device = a.device ?? Geluid.list(obj, kAudioProcessPropertyDevices, kAudioObjectPropertyScopeOutput).first
            }
            found[id] = a
        }
        let now = Date()
        for a in found.values where a.playing { heard[a.id] = now }
        present = found
        readMaster()
        apps = found.values.filter { $0.playing || percent($0.id) < 100 || isMuted($0.id) || NSRunningApplication.runningApplications(withBundleIdentifier: $0.id).first?.activationPolicy == .regular }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        apply()
    }

    private func allowed() -> Bool {
        switch Geluid.permission() {
        case 1?:
            denied = true
            return false
        case let s? where s != 0:
            guard !asking else { return false }
            asking = Geluid.ask { ok in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        self.asking = false
                        self.denied = !ok
                        if ok { self.apply() }
                    }
                }
            }
            return !asking
        default:
            denied = false
            return true
        }
    }

    func apply() {
        guard on else { return stopAll() }
        let now = Date(), fallback = Geluid.defaultOutput()
        var keep: [String: Kraan] = [:]
        for a in present.values {
            let p = percent(a.id), m = isMuted(a.id)
            guard Mixer.wantsTap(percent: p, muted: m, playing: a.playing, quiet: now.timeIntervalSince(heard[a.id] ?? .distantPast)),
                  let uid = a.device.flatMap({ Geluid.string($0, kAudioDevicePropertyDeviceUID) }) ?? fallback else { continue }
            let g = Mixer.gain(p, muted: m), processes = a.processes.sorted()
            if let k = taps[a.id], k.device == uid, k.processes == processes {
                k.gain.pointee = g
                keep[a.id] = k
            } else if allowed() {
                let k = Kraan(processes: processes, device: uid, gain: g)
                if k.working { keep[a.id] = k }
            }
        }
        taps = keep
    }
}

struct VolumePanel: View {
    @ObservedObject var model: VolumeModel
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Volume per app")
                Spacer()
                Button { model.reset() } label: { Image(systemName: "arrow.counterclockwise").fontWeight(.semibold).frame(width: 16) }
                    .buttonStyle(Knop(fill: Brand.knopZacht, hover: Brand.knopHover, round: true))
                    .disabled(!model.canReset)
                    .help("Alle apps terug naar 100%")
                Toggle(isOn: $model.on) { Image(systemName: "power").fontWeight(.semibold) }
                    .toggleStyle(RondToggle())
                    .help(model.on ? "Zet uit: alle apps weer op vol volume" : "Zet aan")
            }
            if model.denied && model.on {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Steve mag het geluid van apps nog niet regelen. Zet Steve aan bij Privacy en beveiliging, onder systeemaudio-opname.")
                        .foregroundStyle(Brand.tekstZacht)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Open Systeeminstellingen") { model.openSettings() }.buttonStyle(Knop(fill: Brand.lime, hover: Brand.limeHover))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .surface()
            }
            if let m = model.master {
                HStack(spacing: 10) {
                    Image(systemName: "speaker.wave.3.fill").font(.system(size: 18)).frame(width: 28, height: 28)
                    Text("Hoofdvolume").lineLimit(1).frame(width: 96, alignment: .leading)
                    Slider(value: Binding(get: { m }, set: { model.setMaster($0) }), in: 0...100)
                        .tint(Brand.aan)
                        .opacity(model.masterMuted ? 0.4 : 1)
                    Text(model.masterMuted ? "Uit" : "\(Int(m.rounded()))%").monospacedDigit()
                        .foregroundStyle(Brand.tekstZacht)
                        .lineLimit(1).fixedSize().frame(width: 44, alignment: .trailing)
                    Button { model.toggleMasterMute() } label: {
                        Image(systemName: model.masterMuted ? "speaker.slash.fill" : "speaker.wave.2.fill").frame(width: 16)
                    }
                    .buttonStyle(Knop(fill: model.masterMuted ? Brand.lime : Brand.knopZacht, hover: model.masterMuted ? Brand.limeHover : Brand.knopHover, round: true))
                    .help(model.masterMuted ? "Geluid weer aan" : "Dempen")
                }
                .help(model.deviceName)
                .surface()
            }
            Lijst {
            VStack(alignment: .leading, spacing: 10) {
                if !model.on {
                    Text("Staat uit. Alle apps spelen op vol volume.").foregroundStyle(Brand.tekstZacht)
                        .frame(maxWidth: .infinity, minHeight: 60)
                } else if model.apps.isEmpty {
                    Text("Er zijn geen apps met geluid open.").foregroundStyle(Brand.tekstZacht)
                        .frame(maxWidth: .infinity, minHeight: 60)
                } else {
                    ForEach(model.apps) { a in
                        let muted = model.isMuted(a.id)
                        HStack(spacing: 10) {
                            Image(nsImage: a.icon).resizable().frame(width: 28, height: 28)
                            Text(a.name).lineLimit(1).frame(width: 96, alignment: .leading).help(a.name)
                            Slider(value: Binding(get: { model.percent(a.id) }, set: { model.set(a.id, $0) }), in: 0...100)
                                .tint(Brand.aan)
                                .opacity(muted ? 0.4 : 1)
                            Text(muted ? "Uit" : "\(Int(model.percent(a.id)))%").monospacedDigit()
                                .foregroundStyle(Brand.tekstZacht)
                                .lineLimit(1).fixedSize().frame(width: 44, alignment: .trailing)
                            Button { model.toggleMute(a.id) } label: {
                                Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill").frame(width: 16)
                            }
                            .buttonStyle(Knop(fill: muted ? Brand.lime : Brand.knopZacht, hover: muted ? Brand.limeHover : Brand.knopHover, round: true))
                            .help(muted ? "Geluid weer aan" : "Dempen")
                        }
                    }
                }
            }
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}

@MainActor
final class Wakker {
    private(set) var on = false
    private var assertion: IOPMAssertionID = 0
    private var timer: Timer?
    var changed: () -> Void = {}

    nonisolated static func batteryTooLow(onBattery: Bool, percent: Int) -> Bool { onBattery && percent <= 10 }

    func toggle() { on ? stop() : start() }

    func start() {
        guard !on else { return }
        IOPMAssertionCreateWithName("PreventUserIdleDisplaySleep" as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                    "Steve: Wakker houden" as CFString, &assertion)
        Self.setLidSleep(disabled: true)
        on = true
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in MainActor.assumeIsolated { self.checkBattery() } }
        checkBattery()
        changed()
    }

    func stop() {
        guard on else { return }
        IOPMAssertionRelease(assertion)
        Self.setLidSleep(disabled: false)
        timer?.invalidate()
        on = false
        changed()
    }

    nonisolated static let regel = "/etc/sudoers.d/steve-wakker"

    nonisolated static func sudoersRegel(_ user: String) -> String? {
        guard !user.isEmpty, user.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) }) else { return nil }
        return "\(user) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
    }

    static func installeerRegel() -> Bool {
        guard let r = sudoersRegel(NSUserName()) else { return false }
        let sh = "f=$(/usr/bin/mktemp) && /usr/bin/printf '%s\\n' '\(r)' > \"$f\" && /usr/sbin/visudo -cf \"$f\" && /usr/bin/install -o root -g wheel -m 0440 \"$f\" \(regel); s=$?; /bin/rm -f \"$f\"; exit $s"
        var fout: NSDictionary?
        NSAppleScript(source: "do shell script \"\(sh.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\""))\" with administrator privileges")?.executeAndReturnError(&fout)
        return fout == nil && FileManager.default.fileExists(atPath: regel)
    }

    nonisolated static func setLidSleep(disabled: Bool) {
        if FileManager.default.fileExists(atPath: regel) {
            let p = Process()
            p.executableURL = URL(filePath: "/usr/bin/sudo")
            p.arguments = ["-n", "/usr/bin/pmset", "-a", "disablesleep", disabled ? "1" : "0"]
            p.standardOutput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            if (try? p.run()) != nil { p.waitUntilExit() }
        }
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        defer { IOObjectRelease(root) }
        var lid: io_connect_t = 0
        guard IOServiceOpen(root, mach_task_self_, 0, &lid) == KERN_SUCCESS else { return }
        var value: UInt64 = disabled ? 1 : 0
        IOConnectCallScalarMethod(lid, 12, &value, 1, nil, nil)
        IOServiceClose(lid)
    }

    static func battery() -> (onBattery: Bool, percent: Int)? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let now = d["Current Capacity"] as? Int, let max = d["Max Capacity"] as? Int, max > 0 else { continue }
            return (d["Power Source State"] as? String == "Battery Power", now * 100 / max)
        }
        return nil
    }

    private func checkBattery() {
        if let b = Self.battery(), Self.batteryTooLow(onBattery: b.onBattery, percent: b.percent) { stop() }
    }
}

@MainActor var schoonmaakTap: CFMachPort?

@MainActor
final class Schoonmaak: ObservableObject {
    @Published private(set) var on = false
    @Published private(set) var noAccess = false
    private var timer: Timer?
    var stopped: () -> Void = {}

    nonisolated static let mask: CGEventMask = [CGEventType.keyDown, .keyUp, .flagsChanged].reduce(1 << 14) { $0 | 1 << $1.rawValue }

    func start() {
        guard !on else { return }
        let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        guard AXIsProcessTrustedWithOptions(prompt),
              let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: Self.mask, callback: { _, type, event, _ in
                  guard type == .tapDisabledByTimeout || type == .tapDisabledByUserInput else { return nil }
                  MainActor.assumeIsolated { if let t = schoonmaakTap { CGEvent.tapEnable(tap: t, enable: true) } }
                  return Unmanaged.passUnretained(event)
              }, userInfo: nil)
        else { noAccess = true; return }
        noAccess = false
        schoonmaakTap = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        on = true
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: false) { _ in MainActor.assumeIsolated { self.stop() } }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        guard let tap = schoonmaakTap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        CFMachPortInvalidate(tap)
        schoonmaakTap = nil
        on = false
        stopped()
    }
}

struct SchoonmaakPanel: View {
    @ObservedObject var model: Schoonmaak
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text(model.on ? "Toetsenbord staat uit" : "Toetsenbord schoonmaken")
            }
            VStack(spacing: 10) {
                Image(systemName: "keyboard").font(.system(size: 36, weight: .light))
                Text(model.on ? "Poets maar raak" : "Zet Steve aan bij Toegankelijkheid")
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(model.on ? "Klaar" : "Probeer opnieuw") { model.on ? close() : model.start() }
                    .buttonStyle(Knop(fill: Brand.lime, hover: Brand.limeHover))
            }
            .frame(maxWidth: .infinity, minHeight: 130)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).fill(Brand.kaart))
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .padding(.top, 6)
        .frame(width: 380)
    }
}

nonisolated enum Update {
    static let api = URL(string: "https://api.github.com/repos/Remy2072/steve/releases/latest")!
    static let download = URL(string: "https://github.com/Remy2072/steve/releases/latest/download/Steve.dmg")!

    static func nieuwer(_ a: String, dan b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) where (i < x.count ? x[i] : 0) != (i < y.count ? y[i] : 0) {
            return (i < x.count ? x[i] : 0) > (i < y.count ? y[i] : 0)
        }
        return false
    }

    static let team = "PY62MX2LJW"
    struct Mislukt: Error {}

    /// Haalt de nieuwste dmg op en vervangt deze app ermee, maar alleen als die app door ons team is ondertekend en nieuwer is.
    static func install(over app: URL, huidig: String) async throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("steve-update-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        let (tmp, response) = try await URLSession.shared.download(from: download)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Mislukt() }
        let dmg = dir.appendingPathComponent("Steve.dmg"), mount = dir.appendingPathComponent("mnt", isDirectory: true)
        try fm.moveItem(at: tmp, to: dmg)
        guard run("/usr/bin/hdiutil", ["attach", dmg.path, "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", mount.path]) else { throw Mislukt() }
        defer { _ = run("/usr/bin/hdiutil", ["detach", mount.path, "-force"]) }
        let nieuw = mount.appendingPathComponent("Steve.app")
        guard run("/usr/bin/codesign", ["--verify", "--deep", "--strict",
                                        "-R", "=anchor apple generic and certificate leaf[subject.OU] = \"\(team)\"", nieuw.path]),
              let versie = NSDictionary(contentsOf: nieuw.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String,
              nieuwer(versie, dan: huidig) else { throw Mislukt() }
        let staging = app.deletingLastPathComponent().appendingPathComponent(".Steve-update.app")
        try? fm.removeItem(at: staging)
        guard run("/usr/bin/ditto", [nieuw.path, staging.path]) else { throw Mislukt() }
        _ = try fm.replaceItemAt(app, withItemAt: staging)
    }

    /// Start de app opnieuw zodra dit proces weg is.
    static func relaunch(_ app: URL) {
        let p = Process()
        p.executableURL = URL(filePath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \(getpid()) 2>/dev/null; do sleep 0.2; done; open \"$0\"", app.path]
        try? p.run()
    }

    static func run(_ tool: String, _ args: [String]) -> Bool {
        let p = Process()
        p.executableURL = URL(filePath: tool)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    static func parse(_ data: Data) -> (versie: String, url: URL)? {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = o["tag_name"] as? String, let url = (o["html_url"] as? String).flatMap(URL.init(string:)),
              url.scheme == "https", url.host == "github.com" else { return nil }
        return (tag.hasPrefix("v") ? String(tag.dropFirst()) : tag, url)
    }
}

@MainActor var hotKeyActions: [UInt32: () -> Void] = [:]

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let menu = NSMenu()
    let defaults = UserDefaults.standard
    var lastChange = NSPasteboard.general.changeCount

    var stripOn: Bool { defaults.bool(forKey: "stripFormatting") && aan("Opmaak weghalen bij kopiëren") }
    var blockMusic: Bool { defaults.bool(forKey: "blockMusic") && aan("Apple Muziek blokkeren") }
    lazy var instellingen = Instellingen(uit: defaults.stringArray(forKey: "uit").map(Set.init) ?? Instellingen.dev)
    func aan(_ name: String) -> Bool { !instellingen.uit.contains(name) }
    let colors = ColorModel()
    let speed = SpeedModel()
    let location = CLLocationManager()
    lazy var colorPanel = makePanel { close in ColorPanel(model: self.colors, pick: { self.pickColor() }, close: close) }
    lazy var speedPanel = makePanel { close in SpeedPanel(model: self.speed, close: close) }
    let opruimer = Opruimer()
    lazy var opruimPanel = makePanel { close in OpruimPanel(model: self.opruimer, close: close) }
    let schoonmaak = Schoonmaak()
    let wakker = Wakker()
    let dev = DevModel()
    lazy var uitlegPanel = makePanel { close in UitlegPanel(close: close) }
    lazy var instellingenPanel = makePanel { close in InstellingenPanel(model: self.instellingen, zet: { self.zet($0, $1) }, close: close) }
    let claude = ClaudeModel()
    lazy var claudePanel = makePanel { close in ClaudePanel(model: self.claude, close: { self.claude.stop(); close() }) }
    let git = GitModel()
    lazy var gitPanel = makePanel { close in GitPanel(model: self.git, close: close) }
    lazy var devPanel = makePanel { close in DevPanel(model: self.dev, close: { self.dev.stop(); close() }) }
    let volumes = VolumeModel()
    let bakje = Bakje()
    lazy var volumePanel = makePanel { close in VolumePanel(model: self.volumes, close: { self.volumes.panelOpen = false; close() }) }
    lazy var schoonmaakPanel = makePanel(draggable: false) { close in SchoonmaakPanel(model: self.schoonmaak, close: { self.schoonmaak.stop(); close() }) }

    func makePanel<V: View>(draggable: Bool = true, _ content: (@escaping () -> Void) -> V) -> NSPanel {
        let p = KeyPanel(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        let inner = content { [weak p] in p?.close() }
        let host = NSHostingController(rootView: Group { if draggable { Greep(content: inner) } else { inner } }
            .background(SleepVlak())
            .background(Brand.vlak)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Brand.rand).allowsHitTesting(false)))
        host.sizingOptions = [.preferredContentSize]
        p.contentViewController = host
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = true
        p.isMovableByWindowBackground = true
        p.isFloatingPanel = true
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.center()
        return p
    }

    func show(_ panel: NSPanel) {
        if !panel.isVisible, let icon = statusItem.button?.window, let v = icon.screen?.visibleFrame {
            let s = panel.contentView?.fittingSize ?? panel.frame.size
            let x = min(max(icon.frame.midX - s.width / 2, v.minX + 8), v.maxX - 8 - s.width)
            panel.setFrame(NSRect(x: x, y: v.maxY - 8 - s.height, width: s.width, height: s.height), display: false)
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    let sigterm = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)

    func applicationWillFinishLaunching(_ notification: Notification) { bakje.checkLogin() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = Instellingen.appearance(instellingen.weergave)
        Wakker.setLidSleep(disabled: false)
        signal(SIGTERM, SIG_IGN)
        sigterm.setEventHandler { MainActor.assumeIsolated {
            self.defaults.set(self.remote, forKey: "herstelRemote")
            NSApp.terminate(nil)
        } }
        sigterm.resume()
        defaults.register(defaults: ["stripFormatting": true, "blockMusic": false])
        statusItem.button?.image = Brand.menuBarIcon()
        wakker.changed = { [weak self] in
            guard let self else { return }
            self.icoon()
            if !self.wakker.on { self.remote = false }
        }
        statusItem.menu = menu
        menu.delegate = self
        schoonmaak.stopped = { [weak self] in self?.schoonmaakPanel.close() }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.schoonmaak.stop() }
        }
        let app = NSMenu(), sub = NSMenu()
        sub.addItem(withTitle: "Instellingen", action: #selector(showInstellingen), keyEquivalent: ",").target = self
        for (title, action, key) in [("Herstel", Selector(("undo:")), "z"), ("Knip", #selector(NSText.cut(_:)), "x"), ("Kopieer", #selector(NSText.copy(_:)), "c"),
                                     ("Plak", #selector(NSText.paste(_:)), "v"), ("Selecteer alles", #selector(NSText.selectAll(_:)), "a")] {
            sub.addItem(withTitle: title, action: action, keyEquivalent: key)
        }
        let item = NSMenuItem()
        item.submenu = sub
        app.addItem(item)
        NSApp.mainMenu = app
        checkUpdate()
        Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { _ in MainActor.assumeIsolated { self.checkUpdate() } }

        updateStrip()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appLaunched(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        if blockMusic { NSWorkspace.shared.runningApplications.forEach { quitIfMusic($0) } }
        registerHotKeys()
        volumes.start()
        neemBakjeOver()
        bakje.statusItem = statusItem
        bakje.herstelIcoon = { [weak self] in self?.icoon() }
        if aan("Bakje") { bakje.start() }
        if bakje.on, !teOpenen.isEmpty { bakje.open(teOpenen) }
        teOpenen = []
        gestart = true
        if defaults.bool(forKey: "herstelRemote") {
            defaults.removeObject(forKey: "herstelRemote")
            zetRemoteAan(stil: true)
        }
    }

    func neemBakjeOver() {
        guard defaults.object(forKey: "bakjeOvergezet") == nil else { return }
        defaults.set(true, forKey: "bakjeOvergezet")
        guard let oud = defaults.persistentDomain(forName: "nl.rmd.bakje") else { return zet("Bakje", false) }
        NSRunningApplication.runningApplications(withBundleIdentifier: "nl.rmd.bakje").forEach { $0.terminate() }
        for key in ["shelves", "recent", "sort", "listView"] { if let v = oud[key] { defaults.set(v, forKey: key) } }
    }

    var gestart = false
    var teOpenen: [URL] = []

    func application(_ application: NSApplication, open urls: [URL]) {
        if bakje.on { bakje.open(urls) } else if !gestart { teOpenen += urls }
    }

    override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { bakje.on }
    override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) { bakje.beginPreviewPanelControl(panel) }
    override func endPreviewPanelControl(_ panel: QLPreviewPanel!) { bakje.endPreviewPanelControl(panel) }

    func applicationWillTerminate(_ notification: Notification) {
        volumes.stopAll()
        wakker.stop()
    }

    var pasteTimer: Timer?

    func updateStrip() {
        if stripOn, pasteTimer == nil {
            lastChange = NSPasteboard.general.changeCount
            pasteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { _ in MainActor.assumeIsolated { self.checkPasteboard() } }
            pasteTimer?.tolerance = 0.2
        } else if !stripOn {
            pasteTimer?.invalidate()
            pasteTimer = nil
        }
    }

    func checkPasteboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChange else { return }
        lastChange = pb.changeCount
        guard stripOn, Plain.shouldStrip(pb.types?.map(\.rawValue) ?? []), let text = pb.string(forType: .string) else { return }
        pb.clearContents()
        pb.setString(text, forType: .string)
        lastChange = pb.changeCount
    }

    @objc func appLaunched(_ note: Notification) {
        guard blockMusic, let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              quitIfMusic(app) else { return }
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") != nil else { return }
        let play = Process()
        play.executableURL = URL(filePath: "/usr/bin/osascript")
        play.arguments = ["-e", Self.playSpotify]
        try? play.run()
    }

    static let playSpotify = """
        if not (application id "com.spotify.client" is running) then
            tell application id "com.spotify.client" to activate
            delay 2
        end if
        repeat 30 times
            try
                tell application id "com.spotify.client"
                    if player state is playing then exit repeat
                    play
                end tell
            end try
            delay 0.5
        end repeat
        """

    @discardableResult
    func quitIfMusic(_ app: NSRunningApplication) -> Bool {
        guard ["com.apple.Music", "com.apple.iTunes"].contains(app.bundleIdentifier ?? "") else { return false }
        if !app.terminate() { app.forceTerminate() }
        return true
    }

    var hotKeyRefs: [UInt32: EventHotKeyRef] = [:]

    func registerHotKeys() {
        hotKeyActions = [1: { [weak self] in self?.pickColor() }, 2: { [weak self] in self?.showVolumes() }]
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hk = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hk)
            let id = hk.id
            MainActor.assumeIsolated { hotKeyActions[id]?() }
            return noErr
        }, 1, &spec, nil, nil)
        updateHotKeys()
    }

    func updateHotKeys() {
        for (id, feature, key) in [(UInt32(1), "Kleur kiezen ⌃⌘C", kVK_ANSI_C), (2, "Volume per app", kVK_ANSI_V)] {
            if aan(feature), hotKeyRefs[id] == nil {
                var ref: EventHotKeyRef?
                RegisterEventHotKey(UInt32(key), UInt32(cmdKey | controlKey),
                                    EventHotKeyID(signature: OSType(0x4752_4453), id: id), GetApplicationEventTarget(), 0, &ref)
                hotKeyRefs[id] = ref
            } else if !aan(feature), let ref = hotKeyRefs.removeValue(forKey: id) {
                UnregisterEventHotKey(ref)
            }
        }
    }

    func zet(_ name: String, _ on: Bool) {
        if on { instellingen.uit.remove(name) } else { instellingen.uit.insert(name) }
        defaults.set(instellingen.uit.sorted(), forKey: "uit")
        switch name {
        case "Wakker houden" where !on: wakker.stop()
        case "Op afstand werken" where !on && remote: toggleRemote()
        case "Kleur kiezen ⌃⌘C": updateHotKeys()
        case "Volume per app": volumes.on = on; updateHotKeys()
        case "Bakje": on ? bakje.start() : bakje.stop()
        case "Toetsenbord schoonmaken" where !on: schoonmaak.stop()
        default: break
        }
        updateStrip()
    }

    @objc func showInstellingen() {
        instellingen.opInloggen = SMAppService.mainApp.status == .enabled
        show(instellingenPanel)
    }

    var update: (versie: String, url: URL)?

    func checkUpdate() {
        let huidig = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: Update.api), let u = Update.parse(data),
                  Update.nieuwer(u.versie, dan: huidig), u.versie != update?.versie, !updating else { return }
            update = u
            vraagUpdate(u.versie, huidig: huidig)
        }
    }

    func vraagUpdate(_ versie: String, huidig: String) {
        let alert = NSAlert()
        alert.messageText = "Steve \(versie) is uit"
        alert.informativeText = "Je hebt nu \(huidig). Steve installeert de nieuwe versie en start opnieuw."
        alert.addButton(withTitle: "Bijwerken")
        alert.addButton(withTitle: "Later")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { openUpdate() }
    }

    @objc func zoekUpdate() {
        guard !updating else { return }
        let huidig = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        Task {
            let u = try? await URLSession.shared.data(from: Update.api).0
            if let u = u.flatMap(Update.parse), Update.nieuwer(u.versie, dan: huidig) {
                update = u
                return vraagUpdate(u.versie, huidig: huidig)
            }
            let alert = NSAlert()
            alert.messageText = u == nil ? "Kon niet zoeken naar updates" : "Je hebt de nieuwste versie!"
            alert.informativeText = u == nil ? "Controleer je internetverbinding en probeer het opnieuw." : "Steve \(huidig) is momenteel de nieuwste versie."
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    var updating = false

    @objc func openUpdate() {
        guard !updating else { return }
        updating = true
        let huidig = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let app = Bundle.main.bundleURL
        Task {
            do {
                try await Update.install(over: app, huidig: huidig)
                Update.relaunch(app)
                NSApp.terminate(nil)
            } catch {
                // lukt het niet (geen schrijfrechten, andere handtekening), dan ouderwets via de dmg
                updating = false
                NSWorkspace.shared.open(Update.download)
            }
        }
    }

    @objc func pickColor() {
        NSColorSampler().show { [weak self] color in
            MainActor.assumeIsolated {
                guard let self, let color else { return }
                self.colors.show(color)
                self.colors.copy()
            }
        }
    }

    @objc func showColors() { show(colorPanel) }
    @objc func showSpeed() { show(speedPanel) }

    @objc func testSpeed() {
        if location.authorizationStatus == .notDetermined { location.requestWhenInUseAuthorization() }
        speed.start()
        show(speedPanel)
    }

    @objc func toggleAwake() {
        wakker.toggle()
        if wakker.on { waarschuwAccu("Daarna slaapt je Mac weer.") }
    }

    func waarschuwAccu(_ gevolg: String) {
        guard let b = Wakker.battery(), b.onBattery else { return }
        let alert = NSAlert()
        alert.messageText = "Je Mac draait op accu (\(b.percent)%)"
        alert.informativeText = "Wakker houden stopt bij 10%. " + gevolg
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    var remote = false { didSet { if remote != oldValue { icoon() } } }
    func icoon() { statusItem.button?.image = Brand.menuBarIcon(awake: wakker.on, remote: remote) }
    private var vooraf: (servers: Set<Int32>?, tailscale: Bool) = (nil, true)
    let tailscaleIDs = ["io.tailscale.ipn.macsys", "io.tailscale.ipn.macos"]
    var tailscaleApp: NSRunningApplication? {
        tailscaleIDs.lazy.compactMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0).first }.first
    }

    private func servers(_ pids: Set<Int32>) { if remote && vooraf.servers == nil { vooraf.servers = pids } }

    @objc func toggleRemote() {
        guard !remote else {
            remote = false
            let v = vooraf
            wakker.stop()
            if let before = v.servers {
                Task.detached { for s in DevModel.listening() where !before.contains(s.pid) { Darwin.kill(s.pid, SIGTERM) } }
            }
            if !v.tailscale, let app = tailscaleApp {
                let p = Process()
                p.executableURL = app.bundleURL?.appendingPathComponent("Contents/MacOS/Tailscale")
                p.arguments = ["serve", "--https=443", "off"]
                p.terminationHandler = { _ in DispatchQueue.main.async { app.terminate() } }
                if (try? p.run()) == nil { app.terminate() }
            }
            return
        }
        zetRemoteAan(stil: false)
    }

    func zetRemoteAan(stil: Bool) {
        if !stil, !FileManager.default.fileExists(atPath: Wakker.regel) {
            let alert = NSAlert()
            alert.messageText = "Wakker blijven met de klep dicht"
            alert.informativeText = "Op accu laat macOS je Mac toch slapen als je hem dichtklapt. Steve kan dat voorkomen met het systeemcommando pmset. Daarvoor vraagt macOS één keer je wachtwoord; Steve mag daarna alleen dat ene commando draaien."
            alert.addButton(withTitle: "Instellen")
            alert.addButton(withTitle: "Niet nu")
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn { _ = Wakker.installeerRegel() }
        }
        vooraf = (nil, tailscaleApp != nil)
        wakker.start()
        remote = wakker.on
        guard remote else { return }
        Task.detached { [weak self] in
            let pids = Set(DevModel.listening().map(\.pid))
            await self?.servers(pids)
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        let tailscale = tailscaleIDs.lazy.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }.first
        for url in [NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.anthropic.claudefordesktop"), tailscale].compactMap({ $0 }) {
            NSWorkspace.shared.openApplication(at: url, configuration: config)
        }
        if !stil { waarschuwAccu("Daarna slaapt je Mac en stopt je sessie.") }
    }

    @objc func showClaude() {
        claude.start()
        show(claudePanel)
    }

    @objc func showGit() {
        git.refresh()
        show(gitPanel)
    }

    @objc func showDev() {
        dev.start()
        show(devPanel)
    }

    @objc func removeApp() { show(opruimPanel) }

    @objc func showUitleg() { show(uitlegPanel) }

    @objc func showVolumes() {
        volumes.open()
        show(volumePanel)
    }

    @objc func cleanKeyboard() {
        schoonmaak.start()
        let p = schoonmaakPanel
        p.isMovable = false
        show(p)
    }

    @objc func toggle(_ item: NSMenuItem) {
        let key = item.representedObject as! String
        defaults.set(!defaults.bool(forKey: key), forKey: key)
        if key == "blockMusic" && blockMusic { NSWorkspace.shared.runningApplications.forEach { quitIfMusic($0) } }
        updateStrip()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector?, on: Bool? = nil, key: String = "", mods: NSEvent.ModifierFlags = .command,
                 object: Any? = nil, als feature: String? = nil) {
            guard aan(feature ?? title) else { return }
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.target = self
            item.keyEquivalentModifierMask = mods
            item.representedObject = object
            if let on { item.state = on ? .on : .off }
            menu.addItem(item)
        }
        func sep() { if let last = menu.items.last, !last.isSeparatorItem { menu.addItem(.separator()) } }
        add("Wakker houden", #selector(toggleAwake), on: wakker.on)
        add("Op afstand werken", #selector(toggleRemote), on: remote)
        sep()
        if bakje.on { bakje.addItems(to: menu) }
        sep()
        add("Devservers", #selector(showDev))
        add("Git overzicht", #selector(showGit))
        add("Claude sessies", #selector(showClaude))
        sep()
        add("Kleur kiezen", #selector(pickColor), key: "c", mods: [.control, .command], als: "Kleur kiezen ⌃⌘C")
        add("Kleurenvenster", #selector(showColors), als: "Kleur kiezen ⌃⌘C")
        sep()
        add(speed.running ? "Internetsnelheid testen…" : "Internetsnelheid testen", #selector(testSpeed), als: "Internetsnelheid testen")
        add("Internetsnelheid", #selector(showSpeed), als: "Internetsnelheid testen")
        sep()
        add("Volume per app", #selector(showVolumes), key: "v", mods: [.control, .command])
        add("Toetsenbord schoonmaken", #selector(cleanKeyboard))
        add("Apps verwijderen", #selector(removeApp))
        sep()
        add("Opmaak weghalen bij kopiëren", #selector(toggle(_:)), on: stripOn, object: "stripFormatting")
        add("Apple Muziek blokkeren", #selector(toggle(_:)), on: blockMusic, object: "blockMusic")
        sep()
        add("Instellingen", #selector(showInstellingen), key: ",")
        add(updating ? "Steve wordt bijgewerkt…" : "Zoek naar updates…", #selector(zoekUpdate))
        add("Uitleg", #selector(showUitleg))
        add("Stop Steve", #selector(NSApplication.terminate(_:)), key: "q")
        menu.items.last?.target = NSApp
    }
}

if let i = CommandLine.arguments.firstIndex(of: "--icon"), i + 1 < CommandLine.arguments.count {
    let image = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { _ in
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
        shadow.shadowBlurRadius = 28
        shadow.shadowOffset = NSSize(width: 0, height: -12)
        shadow.set()
        NSColor(srgbRed: 0xF7 / 255, green: 0xF7 / 255, blue: 0xF7 / 255, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).fill()
        NSGraphicsContext.restoreGraphicsState()
        let cg = NSGraphicsContext.current!.cgContext
        cg.beginTransparencyLayer(auxiliaryInfo: nil)
        cg.saveGState()
        cg.translateBy(x: 222, y: 222)
        NSColor.white.set()
        steveIcon(580, awake: false)
        cg.restoreGState()
        cg.setBlendMode(.sourceIn)
        func c(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
        NSGradient(colors: [c(56, 124, 199), c(151, 201, 234), c(182, 187, 74), c(241, 241, 112)], atLocations: [0, 0.4, 0.75, 1], colorSpace: .sRGB)!
            .draw(in: NSRect(x: 222, y: 222, width: 580, height: 580), angle: 40)
        cg.endTransparencyLayer()
        return true
    }
    let iconset = URL(fileURLWithPath: CommandLine.arguments[i + 1])
    try? FileManager.default.removeItem(at: iconset)
    try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
    for base in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let px = base * scale
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                       isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            rep.size = NSSize(width: px, height: px)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            image.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
            NSGraphicsContext.restoreGraphicsState()
            let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
            try! rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
        }
    }
    exit(0)
}

if CommandLine.arguments.contains("--selftest") {
    precondition(Claude.seconds("03:54") == 234 && Claude.seconds("21:15:15") == 76515 && Claude.seconds("01-02:58:06") == 97086, "etime")
    precondition(Claude.duur(234) == "3 min" && Claude.duur(76515) == "21 u 15 min" && Claude.duur(97086) == "1 d 2 u", "duur")
    let ps = """
     4384 21:15:15  0,4 /Users/x/.vscode/extensions/anthropic.claude-code/resources/native-binary/claude --output-format stream-json
    61753 03:26:52  1.0 /Users/x/Library/Application Support/Claude/claude-code/2.1/claude.app/Contents/MacOS/claude --resume=a
     1848    03:54  0.0 /bin/zsh -c source /Users/x/.claude/shell-snapshots/a.sh && claude --help
      900    01:00  0.0 /Applications/Claude.app/Contents/MacOS/Claude
    """
    let found = Claude.parse(ps)
    precondition(found[1].sessie == "a" && found[0].sessie == nil, "resume id")
    precondition(Claude.titel("\"aiTitle\":\"Oud\"\n\"customTitle\":\"Nieuw\"\n\"aiTitle\":\"Later\"\n") == "Nieuw" && Claude.titel("") == nil, "titel")
    precondition(Wakker.sudoersRegel("remy") == "remy ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
                 && Wakker.sudoersRegel("x'; rm") == nil && Wakker.sudoersRegel("") == nil, "sudoers regel")
    precondition(Update.nieuwer("1.10", dan: "1.9") && Update.nieuwer("1.1", dan: "1") && !Update.nieuwer("1.0", dan: "1") && !Update.nieuwer("1.2", dan: "1.3"), "versie")
    precondition(Update.parse(Data(#"{"tag_name":"v1.2","html_url":"https://github.com/x/steve/releases/tag/v1.2"}"#.utf8))?.versie == "1.2", "update parse")
    precondition(Update.parse(Data(#"{"tag_name":"v1.2","html_url":"file:///Applications/Calculator.app"}"#.utf8)) == nil
                 && Update.parse(Data(#"{"tag_name":"v1.2","html_url":"https://example.com/x"}"#.utf8)) == nil, "update only opens github.com")
    precondition(Instellingen.dev.allSatisfy { d in UitlegPanel.items.contains { $0.1 == d } }, "dev namen")
    precondition(found.map(\.pid) == [4384, 61753] && found[0].bron == "VS Code" && found[1].bron == "Claude-app" && found[0].cpu == 0.4, "claude ps parse")
    let more = Claude.parse("  10 01:00 0.0 claude\n  11 01:00 0.0 claude --resume=b\n  12 01:00 0.0 node /opt/homebrew/bin/claude\n"
                            + "  13 01:00 0.0 vim /Users/x/notes/claude\n  14 01:00 0.0 less /tmp/claude\n")
    precondition(more.map(\.pid) == [10, 11, 12] && more[1].sessie == "b", "bare claude counts, editors on a file called claude do not")
    let g6 = Git.parse("/a/b", "## release/1.2...origin/release/1.2\n")
    precondition(g6.branch == "release/1.2" && g6.upstream, "branch with a dot")
    precondition([3, 1, 2].parallelMap { $0 * 10 } == [30, 10, 20] && [Int]().parallelMap { $0 }.isEmpty, "parallel map keeps order")
    precondition(DevModel.cwd(getpid()) == FileManager.default.currentDirectoryPath && DevModel.cwd(-1) == nil, "cwd via libproc")
    precondition(DevModel.commands(" 123 node /x/vite dev\n4567 hugo server -p 1314\n") == [123: "node /x/vite dev", 4567: "hugo server -p 1314"], "ps per pid")
    precondition(DevModel.isDev("python3.12") && DevModel.isDev("Python") && DevModel.parse("p0\ncnode\nn*:3000\n").isEmpty, "python versions, never pid 0")
    let g1 = Git.parse("/a/Hugo/site", "## main...origin/main [ahead 2]\n M x\n?? y\n")
    precondition(g1.branch == "main" && g1.upstream && g1.ahead == 2 && g1.changed == 2 && g1.name == "Hugo/site", "git ahead and changes")
    let g2 = Git.parse("/a/b", "## feature/x\n")
    precondition(g2.branch == "feature/x" && !g2.upstream && g2.ahead == 0 && g2.changed == 0 && g2.summary == "geen remote", "git no upstream")
    let g3 = Git.parse("/a/b", "## No commits yet on main\n?? a\n")
    precondition(g3.branch == "main" && g3.changed == 1, "git no commits")
    let g4 = Git.parse("/a/b", "## main...origin/main [behind 3]\n")
    precondition(g4.ahead == 0 && g4.behind == 3 && g4.summary == "3 achter", "behind")
    let g5 = Git.parse("/a/b", "## main...origin/main [ahead 1, behind 12]\n")
    precondition(g5.ahead == 1 && g5.behind == 12 && Git.visible([g5, g2]).count == 2, "ahead and behind")
    precondition(Plain.shouldStrip(["public.rtf", "public.utf8-plain-text"]), "rich text with a string gets stripped")
    precondition(!Plain.shouldStrip(["public.utf8-plain-text"]), "plain text is left alone")
    precondition(!Plain.shouldStrip(["public.rtf"]), "rich text without a plain string is left alone")
    precondition(!Plain.shouldStrip(["public.html", "public.utf8-plain-text", "org.nspasteboard.ConcealedType"]), "passwords are left alone")
    precondition(!Plain.shouldStrip(["public.file-url", "public.rtf", "public.utf8-plain-text"]), "files are left alone")
    precondition(!Plain.shouldStrip(["public.tiff", "public.html", "public.utf8-plain-text"])
                 && !Plain.shouldStrip(["public.png", "com.apple.webarchive", "public.utf8-plain-text"]), "copied images are left alone")
    precondition(Plain.shouldStrip(["public.rtf", "public.tiff", "public.utf8-plain-text"]), "Word and Excel text with a picture still gets stripped")
    precondition(!Plain.shouldStrip(["public.rtf", "public.utf8-plain-text", "com.apple.is-remote-clipboard"]), "iPhone clipboard is not pulled over")
    let lime = Kleur.color(hex: "#F1F170")!
    precondition(Kleur.hex(lime) == "#F1F170", "hex round trip")
    precondition(Kleur.text(lime, .rgb) == "rgb(241, 241, 112)", "rgb")
    precondition(Kleur.text(lime, .hsl) == "hsl(60, 82%, 69%)", "hsl, got \(Kleur.text(lime, .hsl))")
    precondition(Kleur.color(hex: "nope") == nil, "bad hex")
    precondition(Brand.suisse != nil || Bundle.main.url(forResource: "SuisseIntl-Regular", withExtension: "woff2") == nil, "bundled font registers")
    precondition(Namen.all.count > 4000, "good color names loaded")
    precondition(Namen.name(Kleur.color(hex: "#292C34")!) == "Night Sky", "name like Pika, got \(Namen.name(Kleur.color(hex: "#292C34")!))")
    precondition(Namen.name(.white) == "White", "white")
    precondition(Kleur.parse("rgb(224, 122, 95)", .hex).map(Kleur.hex) == "#E07A5F", "parse rgb")
    precondition(Kleur.parse("rgba(224, 122, 95, 0.5)", .hex).map(Kleur.hex) == "#E07A5F80", "parse rgba")
    precondition(Kleur.parse("hsl(12, 66%, 63%)", .hex).map(Kleur.hex) == Kleur.hex(Kleur.color([12, 66, 63, 100], .hsl)), "parse hsl")
    precondition(Kleur.parse("224 122 95", .rgb).map(Kleur.hex) == "#E07A5F", "bare numbers use current format")
    precondition(Kleur.parse("e07a5f", .rgb).map(Kleur.hex) == "#E07A5F", "hex always works")
    precondition(Kleur.parse("rood", .rgb) == nil, "garbage")
    MainActor.assumeIsolated {
        let m = ColorModel()
        let before = Kleur.hex(m.color)
        m.type("#E07A5")
        precondition(m.field == "#E07A5" && Kleur.hex(m.color) == before, "half a hex code changes nothing")
        m.type("#e07a5f")
        precondition(Kleur.hex(m.color) == "#E07A5F", "complete code changes the color right away")
        precondition(m.field == "#e07a5f", "what you type is not rewritten while typing")
        m.tidyField()
        precondition(m.field == Kleur.text(m.color, m.format), "enter tidies the field")
    }
    precondition(Kleur.hexInput("") == "#" && Kleur.hexInput("e07a5f") == "#e07a5f" && Kleur.hexInput("##E07A5F") == "#E07A5F"
                 && Kleur.hexInput(" #E0 ") == "#E0", "hex field always keeps one #")
    let ids = ["net.freemacsoft.AppCleaner", "net.freemacsoft.AppCleaner.plist", "net.freemacsoft.AppCleaner.savedState",
               "ABCDE12345.net.freemacsoft.AppCleaner", "AppCleaner"]
    precondition(ids.allSatisfy { Opruimer.matches($0, id: "net.freemacsoft.AppCleaner", names: ["AppCleaner"]) }, "finds AppCleaner leftovers")
    precondition(!Opruimer.matches("net.freemacsoft.AppCleanerPro", id: "net.freemacsoft.AppCleaner", names: ["AppCleaner"])
                 && !Opruimer.matches("com.apple.finder.plist", id: "net.freemacsoft.AppCleaner", names: ["AppCleaner"])
                 && !Opruimer.matches("Cleaner", id: "net.freemacsoft.AppCleaner", names: ["AppCleaner"]), "leaves other files alone")
    let canary = { (other: String) in other.lowercased() == "com.google.chrome.canary" }
    precondition(["com.google.Chrome", "com.google.Chrome.plist", "com.google.Chrome.savedState", "com.google.Chrome.helper"]
        .allSatisfy { Opruimer.matches($0, id: "com.google.Chrome", names: ["Google Chrome"], otherApp: canary) }, "finds Chrome leftovers")
    precondition(["com.google.Chrome.canary", "com.google.Chrome.canary.plist", "com.google.Chrome.canary.savedState"]
        .allSatisfy { !Opruimer.matches($0, id: "com.google.Chrome", names: ["Google Chrome"], otherApp: canary) }, "leaves Chrome Canary alone")
    precondition(Opruimer.finderScript([URL(filePath: "/Applications/A \"B\".app")]) == #"tell application "Finder" to delete {POSIX file "/Applications/A \"B\".app"}"#,
                 "finder script escapes quotes")
    let lsof = "p10\ncControlCenter\nf1\nn*:7000\np20\nchugo\nf3\nn127.0.0.1:1313\nf4\nn[::1]:1313\np30\ncnode\nf5\nn*:5173\n"
    precondition(DevModel.folderName("/Users/r/bon/app") == "bon/app" && DevModel.folderName("/Users/r/Hugo/hugo-hq") == "hugo-hq", "folder names")
    precondition(DevModel.label("node", command: "node /x/node_modules/.bin/vite dev --port 5174") == "Vite"
                 && DevModel.label("next-server", command: "next-server (v15)") == "Next.js"
                 && DevModel.label("hugo", command: "hugo server -p 1314") == "Hugo"
                 && DevModel.isDev("next-server") && !DevModel.isDev("Spotify"), "dev server labels")
    precondition(DevModel.parse(lsof).map(\.port) == [1313, 5173], "dev servers only, one row per port, got \(DevModel.parse(lsof))")
    precondition(WaardeVeld.fitSize(["#FFFFFF"], width: 129) == 19 && WaardeVeld.fitSize(["rgba(255, 255, 255, 50%)"], width: 129) < 19,
                 "long values shrink to fit a contrast tile")
    precondition(Wakker.batteryTooLow(onBattery: true, percent: 10) && !Wakker.batteryTooLow(onBattery: true, percent: 11)
                 && !Wakker.batteryTooLow(onBattery: false, percent: 3), "stops at 10% on battery, never on the charger")
    precondition(Schoonmaak.mask == (1 << 10 | 1 << 11 | 1 << 12 | 1 << 14), "blocks key down, key up, modifiers and media keys")
    precondition(Kleur.parse("#2A3B4", .rgb) == nil, "half-typed hex is not read as rgb numbers")
    precondition(Kleur.parse("2A3B4", .hex) == nil, "half-typed hex without # in HEX mode")
    precondition(Kleur.parse("212", .hex) == nil, "digits in HEX mode are hex, not rgb")
    precondition(Kleur.parse("rgb(33, 37, 43)", .hex).map(Kleur.hex) == "#21252B", "rgb() still works in HEX mode")
    let pika = Kleur.contrast(Kleur.color(hex: "#292C34")!, .white)
    precondition(abs(pika - 13.96) < 0.01, "contrast per WCAG formula, got \(pika)")
    precondition(abs(Kleur.contrast(.black, .white) - 21) < 0.001 && abs(Kleur.contrast(.white, .black) - 21) < 0.001, "black on white is 21")
    precondition(abs(Kleur.contrast(Kleur.color(hex: "#00000000")!, .white) - 1) < 0.001, "invisible text has no contrast")
    precondition(Kleur.color(hex: "f1f170").map(Kleur.hex) == "#F1F170", "hex without # and lowercase")
    let half = Kleur.color(hex: "#E07A5F80")!
    precondition(Kleur.text(half, .rgb) == "rgba(224, 122, 95, 0.5)", "rgba, got \(Kleur.text(half, .rgb))")
    precondition(Kleur.text(half, .hsl).hasPrefix("hsla(") && Kleur.text(half, .hsl).hasSuffix(", 0.5)"), "hsla")
    precondition(Kleur.hex(half) == "#E07A5F80", "hex keeps alpha")
    precondition(Kleur.hex(lime) == "#F1F170", "opaque hex stays 6 digits")
    for hex in ["#F1F170", "#292829", "#000000", "#FFFFFF", "#E07A5F", "#3D5A80", "#E07A5F80", "#3D5A8000"] {
        let c = Kleur.color(hex: hex)!
        for f in ColorFormat.allCases {
            precondition(Kleur.hex(Kleur.color(Kleur.values(c, f), f)) == hex, "\(hex) round trip through \(f.rawValue)")
        }
    }
    let liveSample = "\u{1B}[2K\rDownlink: 17.994 Mbps, 0 RPM - Uplink: 0.000 Mbps, 0 RPM\r\u{1B}[2K\rDownlink: 23.825 Mbps, 0 RPM - Uplink: 73.748 Mbps, 0 RPM\r"
    precondition(Snelheid.live(liveSample).map { $0.down == 23.825 && $0.up == 73.748 } == true, "live takes the latest numbers")
    let summary = "==== SUMMARY ====\r\nUplink capacity: 78.552 Mbps\r\nDownlink capacity: 253.483 Mbps\r\nResponsiveness: Low (379.883 milliseconds | 157 RPM)\r\nIdle Latency: 28.277 milliseconds | 2121 RPM\r\n"
    let m = Snelheid.result(summary, at: .distantPast)
    precondition(m?.down == 253.483 && m?.up == 78.552 && m?.ping == 28.277, "summary parsed")
    precondition(Snelheid.live(summary) == nil, "summary is not a live line")
    precondition(Snelheid.result("garbage", at: .now) == nil, "garbage")
    let old = try? JSONDecoder().decode([Meting].self, from: Data(#"[{"date":0,"down":1,"up":2}]"#.utf8))
    precondition(old?.first?.wifi == nil && old?.count == 1, "history from before wifi still loads")
    precondition(Mixer.gain(100, muted: false) == 1 && Mixer.gain(0, muted: false) == 0 && Mixer.gain(50, muted: false) == 0.25
                 && Mixer.gain(80, muted: true) == 0 && Mixer.gain(140, muted: false) == 1 && Mixer.gain(-5, muted: false) == 0, "volume curve")
    precondition(!Mixer.wantsTap(percent: 100, muted: false, playing: true, quiet: 0), "100% never gets a tap")
    precondition(Mixer.wantsTap(percent: 40, muted: false, playing: true, quiet: 0)
                 && Mixer.wantsTap(percent: 40, muted: false, playing: false, quiet: 10)
                 && !Mixer.wantsTap(percent: 40, muted: false, playing: false, quiet: 31), "a quieter app keeps its tap 30 s after it stops")
    precondition(Mixer.wantsTap(percent: 100, muted: true, playing: true, quiet: 0) && Mixer.wantsTap(percent: 0, muted: false, playing: false, quiet: 10)
                 && !Mixer.wantsTap(percent: 100, muted: true, playing: false, quiet: .infinity)
                 && !Mixer.wantsTap(percent: 0, muted: false, playing: false, quiet: .infinity), "a silent muted app has no tap, so the Mac can sleep")
    precondition(Mixer.appID("com.google.Chrome.helper.Renderer") == "com.google.Chrome" && Mixer.appID("com.google.Chrome.helper") == "com.google.Chrome"
                 && Mixer.appID("com.tinyspeck.slackmacgap.helper") == "com.tinyspeck.slackmacgap"
                 && Mixer.appID("com.spotify.client") == "com.spotify.client" && Mixer.appID("com.helper.tool") == "com.helper.tool"
                 && Mixer.appID("com.apple.WebKit.GPU") == "com.apple.WebKit.GPU", "helper bundle ids map to their app")
    let tree: [pid_t: pid_t] = [300: 200, 200: 100, 400: 1, 500: 500]
    let appPids: Set<pid_t> = [100, 600]
    precondition(Mixer.owner(300, parent: { tree[$0] }, isApp: appPids.contains) == 100, "renderer and GPU helpers belong to the app above them")
    precondition(Mixer.owner(600, parent: { tree[$0] }, isApp: appPids.contains) == 600, "an app owns itself")
    precondition(Mixer.owner(400, parent: { tree[$0] }, isApp: appPids.contains) == nil
                 && Mixer.owner(500, parent: { tree[$0] }, isApp: appPids.contains) == nil, "daemons and loops have no app")
    func mix(_ input: [Float], inChannels: UInt32, outChannels: UInt32, gain: (Float, Float), split: Bool = false) -> [Float] {
        let frames = input.count / Int(inChannels)
        let sides = split ? [stride(from: 0, to: input.count, by: 2).map { input[$0] }, stride(from: 1, to: input.count, by: 2).map { input[$0] }] : [input]
        let inList = AudioBufferList.allocate(maximumBuffers: sides.count), outList = AudioBufferList.allocate(maximumBuffers: 1)
        let out = UnsafeMutablePointer<Float>.allocate(capacity: frames * Int(outChannels))
        out.initialize(repeating: 9, count: frames * Int(outChannels))
        let g = UnsafeMutablePointer<Float>.allocate(capacity: 2)
        (g[0], g[1]) = (gain.1, gain.0)
        for (i, side) in sides.enumerated() {
            let p = UnsafeMutablePointer<Float>.allocate(capacity: side.count)
            p.initialize(from: side, count: side.count)
            inList[i] = AudioBuffer(mNumberChannels: split ? 1 : inChannels, mDataByteSize: UInt32(side.count * 4), mData: UnsafeMutableRawPointer(p))
        }
        outList[0] = AudioBuffer(mNumberChannels: outChannels, mDataByteSize: UInt32(frames * Int(outChannels) * 4), mData: UnsafeMutableRawPointer(out))
        Mixer.render(inList.unsafePointer, outList.unsafeMutablePointer, g, split: split)
        defer {
            for b in inList { b.mData?.deallocate() }
            free(inList.unsafeMutablePointer)
            free(outList.unsafeMutablePointer)
            out.deallocate()
            g.deallocate()
        }
        precondition(g[1] == gain.1, "ramp ends at the new gain")
        return Array(UnsafeBufferPointer(start: out, count: frames * Int(outChannels)))
    }
    precondition(mix([1, -1, 0.5, 0.5], inChannels: 2, outChannels: 2, gain: (0.25, 0.25)) == [0.25, -0.25, 0.125, 0.125], "stereo times gain")
    precondition(mix([1, 1, 1, 1], inChannels: 2, outChannels: 2, gain: (0, 1)) == [0.5, 0.5, 1, 1], "gain ramps over the buffer, no clicks")
    precondition(mix([1, -1, 1, -1], inChannels: 2, outChannels: 4, gain: (1, 1)) == [1, -1, 0, 0, 1, -1, 0, 0], "extra output channels stay silent")
    precondition(mix([1, 0, 1, 0], inChannels: 2, outChannels: 1, gain: (1, 1)) == [0.5, 0.5], "mono output gets both sides")
    precondition(mix([1, -1, 0.5, 0.5], inChannels: 2, outChannels: 2, gain: (1, 1), split: true) == [1, -1, 0.5, 0.5], "non-interleaved tap")
    precondition(mix([1, -1, 0.5, 0.5], inChannels: 2, outChannels: 2, gain: (0, 0)) == [0, 0, 0, 0], "muted is silent")
    for donker in [false, true] {
        func kleur(_ n: String) -> NSColor { donker ? Brand.palet[n]!.donker : Brand.palet[n]!.licht }
        for (voor, achter) in [("tekst", "vlak"), ("tekst", "kaart"), ("tekstZacht", "vlak"), ("tekstZacht", "kaart"), ("tekst", "knopZacht"),
                               ("tekst", "knopHover"), ("tekst", "knopPressed"), ("goed", "goedVlak"), ("fout", "foutVlak")] {
            let c = Kleur.contrast(kleur(voor), kleur(achter))
            precondition(c >= 4.5, "\(voor) on \(achter) passes AA in \(donker ? "dark" : "light"), got \(c)")
        }
        precondition(Kleur.contrast(kleur("aan"), kleur("kaart")) >= 3 && Kleur.contrast(kleur("aan"), kleur("vlak")) >= 3, "on-state stands out from its background")
    }
    for l in ["#F1F170", "#E4E45F"] { precondition(Kleur.contrast(.black, Kleur.color(hex: l)!) >= 4.5, "black text on lime") }
    precondition(Brand.lime == Brand.hex(0xF1F170) && Brand.knopZacht != Brand.lime, "only lime buttons stay light in dark mode")
    precondition(Instellingen.allesAan([], ["a", "b"]) && !Instellingen.allesAan(["b"], ["a", "b"]) && Instellingen.allesAan(["x"], ["a", "b"]),
                 "Alles is on only when no listed feature is off")
    let iconen = [Brand.menuBarIcon(), Brand.menuBarIcon(awake: true), Brand.menuBarIcon(awake: true, remote: true)]
    precondition(iconen.allSatisfy(\.isTemplate) && Set(iconen.compactMap(\.tiffRepresentation)).count == 3, "three different template icons")
    MainActor.assumeIsolated { bakjeSelftest() }
    print("selftest ok")
    exit(0)
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
