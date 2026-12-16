import AppKit

@MainActor
enum Schaal {
    struct Stand { let mode: CGDisplayMode; let w: Int; let h: Int; let hidpi: Bool }

    static func externe() -> [CGDirectDisplayID] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var n: UInt32 = 0
        CGGetOnlineDisplayList(16, &ids, &n)
        return ids.prefix(Int(n)).filter { CGDisplayIsBuiltin($0) == 0 && CGDisplayVendorNumber($0) != Scherp.vendor }
    }

    static var namen: [CGDirectDisplayID: String] = [:]

    static func naam(_ id: CGDirectDisplayID) -> String {
        if let n = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id })?.localizedName {
            namen[id] = n
        }
        return namen[id] ?? "Scherm"
    }

    static func standen(_ id: CGDirectDisplayID) -> [Stand] {
        let opties = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
        let hz = CGDisplayCopyDisplayMode(id)?.refreshRate ?? 0
        var gezien = Set<String>()
        return (CGDisplayCopyAllDisplayModes(id, opties) as? [CGDisplayMode] ?? [])
            .filter { $0.isUsableForDesktopGUI() && $0.refreshRate == hz }
            .map { Stand(mode: $0, w: $0.width, h: $0.height, hidpi: $0.pixelWidth > $0.width) }
            .sorted { ($0.w, $0.h, $0.hidpi ? 1 : 0) > ($1.w, $1.h, $1.hidpi ? 1 : 0) }
            .filter { gezien.insert("\($0.w)x\($0.h)").inserted }
    }

    static func native(_ id: CGDirectDisplayID) -> Stand? { standen(id).filter { !$0.hidpi }.max { $0.w < $1.w } }

    static func menuItem(_ target: AnyObject, _ action: Selector, scherp: Scherp, _ scherpActie: Selector) -> NSMenuItem? {
        let ids = externe()
        guard !ids.isEmpty else { return nil }
        let sub = NSMenu()
        func item(_ titel: String, _ actie: Selector, _ object: Any, _ on: Bool) {
            let item = NSMenuItem(title: titel, action: actie, keyEquivalent: "")
            item.target = target
            item.representedObject = object
            item.state = on ? .on : .off
            sub.addItem(item)
        }
        for id in ids {
            if ids.count > 1 { sub.addItem(.sectionHeader(title: naam(id))) }
            let nu = CGDisplayCopyDisplayMode(id)
            let gekozen = scherp.procent(id)
            guard let native = native(id) else { continue }
            let dubbel = standen(id).first { $0.hidpi && abs($0.w * 2 - native.w) <= 2 }
            func normaal(_ s: Stand) -> Bool { gekozen == nil && nu?.width == s.w && nu?.height == s.h }
            item("100%", action, (id, native.mode), normaal(native))
            for p in Scherp.procenten { item("\(p)%", scherpActie, (id, p), gekozen == p) }
            if let dubbel { item("200%", action, (id, dubbel.mode), normaal(dubbel)) }
        }
        let item = NSMenuItem(title: ids.count == 1 ? "Schaal \(naam(ids[0]))" : "Schaal", action: nil, keyEquivalent: "")
        item.submenu = sub
        return item
    }

    static func zet(_ id: CGDirectDisplayID, _ mode: CGDisplayMode) {
        var c: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&c) == .success else { return NSSound.beep() }
        CGConfigureDisplayWithDisplayMode(c, id, mode, nil)
        if CGCompleteDisplayConfiguration(c, .permanently) != .success { NSSound.beep() }
    }
}

@MainActor
final class Scherp {
    nonisolated static let vendor: UInt32 = 0x5354
    nonisolated static let procenten = [125, 150, 175]

    nonisolated static func maat(_ w: Int, _ h: Int, _ p: Int) -> (w: Int, h: Int) {
        func even(_ v: Int) -> Int { Int((Double(v) * 50 / Double(p)).rounded()) * 2 }
        return (even(w), even(h))
    }

    nonisolated static func sleutel(_ id: CGDirectDisplayID) -> String {
        "\(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))-\(CGDisplaySerialNumber(id))"
    }

    var actief: [String: CGVirtualDisplay] = [:]
    var keuze = UserDefaults.standard.dictionary(forKey: "scherp") as? [String: Int] ?? [:] {
        didSet { UserDefaults.standard.set(keuze, forKey: "scherp") }
    }
    var observer: NSObjectProtocol?

    func procent(_ fysiek: CGDirectDisplayID) -> Int? { actief[Self.sleutel(fysiek)] == nil ? nil : keuze[Self.sleutel(fysiek)] }

    func start() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.sync() }
        }
        sync()
    }

    func stop() {
        observer.map(NotificationCenter.default.removeObserver)
        observer = nil
        actief = [:]
    }

    func kies(_ fysiek: CGDirectDisplayID, _ p: Int?) {
        let k = Self.sleutel(fysiek)
        guard let p else { keuze[k] = nil; actief[k] = nil; return }
        if let v = actief[k] { spiegel(v, fysiek, p, hoofd: CGDisplayIsMain(v.displayID) != 0) } else { maak(fysiek, p) }
    }

    func sync() {
        let online = Schaal.externe()
        let sleutels = Set(online.map(Self.sleutel))
        for k in actief.keys where !sleutels.contains(k) { actief[k] = nil }
        for id in online { if let p = keuze[Self.sleutel(id)], actief[Self.sleutel(id)] == nil { maak(id, p) } }
    }

    private func maak(_ fysiek: CGDirectDisplayID, _ p: Int) {
        guard let native = Schaal.native(fysiek) else { return }
        let k = Self.sleutel(fysiek)
        let hoofd = CGDisplayIsMain(fysiek) != 0
        let d = CGVirtualDisplayDescriptor()
        d.setDispatchQueue(.main)
        d.name = "Steve \(Schaal.naam(fysiek))"
        d.maxPixelsWide = UInt32(native.w * 2)
        d.maxPixelsHigh = UInt32(native.h * 2)
        d.sizeInMillimeters = CGDisplayScreenSize(fysiek)
        d.vendorID = Self.vendor
        d.productID = CGDisplayModelNumber(fysiek)
        d.serialNum = CGDisplaySerialNumber(fysiek)
        d.terminationHandler = { [weak self] _, _ in DispatchQueue.main.async { MainActor.assumeIsolated { self?.actief[k] = nil } } }
        guard let v = CGVirtualDisplay(descriptor: d) else { return NSSound.beep() }
        let s = CGVirtualDisplaySettings()
        s.hiDPI = 1
        let hz = CGDisplayCopyDisplayMode(fysiek)?.refreshRate ?? 60
        s.modes = Self.procenten.map {
            let m = Self.maat(native.w, native.h, $0)
            return CGVirtualDisplayMode(width: UInt(m.w), height: UInt(m.h), refreshRate: hz > 0 ? hz : 60)
        }
        guard v.displayID != 0, v.apply(s) else { return NSSound.beep() }
        actief[k] = v
        spiegel(v, fysiek, p, hoofd: hoofd)
    }

    private func spiegel(_ v: CGVirtualDisplay, _ fysiek: CGDirectDisplayID, _ p: Int, hoofd: Bool, poging: Int = 0) {
        let k = Self.sleutel(fysiek)
        guard actief[k] === v, let native = Schaal.native(fysiek) else { return }
        guard poging < 24 else {
            keuze[k] = nil
            actief[k] = nil
            return NSSound.beep()
        }
        let m = Self.maat(native.w, native.h, p)
        if CGDisplayMirrorsDisplay(fysiek) == v.displayID, let nu = CGDisplayCopyDisplayMode(v.displayID), nu.width == m.w, nu.height == m.h {
            keuze[k] = p
            if hoofd { Self.maakHoofd(v.displayID) }
            return
        }
        if poging % 4 == 0, let mode = Schaal.standen(v.displayID).first(where: { $0.hidpi && $0.w == m.w && $0.h == m.h })?.mode {
            var c: CGDisplayConfigRef?
            if CGBeginDisplayConfiguration(&c) == .success {
                let plek = CGDisplayBounds(fysiek).origin
                CGConfigureDisplayOrigin(c, v.displayID, Int32(plek.x), Int32(plek.y))
                CGConfigureDisplayWithDisplayMode(c, v.displayID, mode, nil)
                CGConfigureDisplayMirrorOfDisplay(c, fysiek, v.displayID)
                CGCompleteDisplayConfiguration(c, .forSession)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.spiegel(v, fysiek, p, hoofd: hoofd, poging: poging + 1) }
    }

    static func maakHoofd(_ id: CGDirectDisplayID) {
        guard CGDisplayIsMain(id) == 0 else { return }
        let o = CGDisplayBounds(id).origin
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var n: UInt32 = 0
        CGGetActiveDisplayList(16, &ids, &n)
        var c: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&c) == .success else { return }
        for d in ids.prefix(Int(n)) where CGDisplayMirrorsDisplay(d) == kCGNullDirectDisplay {
            let b = CGDisplayBounds(d).origin
            CGConfigureDisplayOrigin(c, d, Int32(b.x - o.x), Int32(b.y - o.y))
        }
        CGCompleteDisplayConfiguration(c, .forSession)
    }
}
