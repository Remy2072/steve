import AppKit
import IOKit
import SwiftUI

// Private IOKit calls for DDC over the display port on Apple Silicon, same as MonitorControl.
@_silgen_name("IOAVServiceCreateWithService")
func IOAVServiceCreateWithService(_ allocator: CFAllocator?, _ service: io_service_t) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOAVServiceWriteI2C")
func IOAVServiceWriteI2C(_ service: CFTypeRef, _ chip: UInt32, _ address: UInt32, _ buffer: UnsafeMutableRawPointer, _ size: UInt32) -> IOReturn
@_silgen_name("IOAVServiceReadI2C")
func IOAVServiceReadI2C(_ service: CFTypeRef, _ chip: UInt32, _ address: UInt32, _ buffer: UnsafeMutableRawPointer, _ size: UInt32) -> IOReturn

final class DDC: @unchecked Sendable {
    let service: CFTypeRef
    init(_ service: CFTypeRef) { self.service = service }

    static func packet(_ body: [UInt8]) -> [UInt8] {
        let p = [0x80 | UInt8(body.count)] + body
        return p + [p.reduce(0x6E ^ 0x51, ^)]
    }

    static func parse(_ r: [UInt8]) -> (cur: Int, max: Int)? {
        // the AOC CU34V5C garbles the length and opcode bytes, so only the result and VCP code are checked
        guard r.count >= 10, r[3] == 0, r[4] == 0x10 else { return nil }
        let max = Int(r[6]) << 8 | Int(r[7])
        return max > 0 ? (Int(r[8]) << 8 | Int(r[9]), max) : nil
    }

    func send(_ body: [UInt8]) -> Bool {
        var p = DDC.packet(body)
        return IOAVServiceWriteI2C(service, 0x37, 0x51, &p, UInt32(p.count)) == kIOReturnSuccess
    }

    func read() -> (cur: Int, max: Int)? {
        for _ in 0..<3 {
            guard send([0x01, 0x10]) else { continue }
            usleep(50_000)
            var r = [UInt8](repeating: 0, count: 12)
            if IOAVServiceReadI2C(service, 0x37, 0x51, &r, UInt32(r.count)) == kIOReturnSuccess, let v = DDC.parse(r) { return v }
        }
        return nil
    }

    func write(_ v: Int) {
        for _ in 0..<2 {
            _ = send([0x03, 0x10, UInt8(v >> 8), UInt8(v & 0xFF)])
            usleep(10_000)
        }
    }

    static func external() -> [DDC] {
        var it = io_iterator_t()
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("DCPAVServiceProxy"), &it) == kIOReturnSuccess else { return [] }
        defer { IOObjectRelease(it) }
        var found: [DDC] = []
        while case let entry = IOIteratorNext(it), entry != 0 {
            defer { IOObjectRelease(entry) }
            let loc = IORegistryEntryCreateCFProperty(entry, "Location" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String
            if loc == "External", let s = IOAVServiceCreateWithService(kCFAllocatorDefault, entry) { found.append(DDC(s.takeRetainedValue())) }
        }
        return found
    }
}

enum Ingebouwd {
    typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32
    static let lib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY)
    static let get = dlsym(lib, "DisplayServicesGetBrightness").map { unsafeBitCast($0, to: Get.self) }
    static let set = dlsym(lib, "DisplayServicesSetBrightness").map { unsafeBitCast($0, to: Set.self) }

    static func lees(_ id: CGDirectDisplayID) -> Double? {
        var v: Float = 0
        return get?(id, &v) == 0 ? Double(v) : nil
    }
}

@MainActor
final class Helderheid: ObservableObject {
    struct Scherm: Identifiable {
        let id: CGDirectDisplayID
        let naam: String
        let ingebouwd: Bool
        let ddc: DDC?
        var max = 100
        var waarde: Double
        var soort: String { ingebouwd ? "Mac" : ddc == nil ? "software" : "DDC" }
    }
    @Published var schermen: [Scherm] = []
    var ddcCache: [CGDirectDisplayID: (DDC, Int)] = [:]
    var software: [CGDirectDisplayID: Double] = [:]
    let queue = DispatchQueue(label: "ddc")
    nonisolated(unsafe) var wacht: [CGDirectDisplayID: Int] = [:]
    let lock = NSLock()

    init() {
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.verversGamma() }
        }
    }

    func open() {
        let screens = NSScreen.screens.compactMap { s -> (CGDirectDisplayID, String)? in
            (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID).map { ($0, s.localizedName) }
        }
        let extern = screens.filter { CGDisplayIsBuiltin($0.0) == 0 }
        let ddcs = extern.contains { ddcCache[$0.0] == nil } ? DDC.external() : []
        schermen = screens.map { id, naam in
            if CGDisplayIsBuiltin(id) != 0 {
                return Scherm(id: id, naam: "Mac", ingebouwd: true, ddc: nil, waarde: Ingebouwd.lees(id) ?? 1)
            }
            // shortcut: pairs screens with DDC ports by order, upgrade to EDID matching if two external monitors get mixed up
            let i = extern.firstIndex { $0.0 == id }!
            if ddcCache[id] == nil, i < ddcs.count, let r = ddcs[i].read() { ddcCache[id] = (ddcs[i], r.max) }
            if let (ddc, max) = ddcCache[id] {
                let cur = ddc.read()?.cur
                return Scherm(id: id, naam: naam, ingebouwd: false, ddc: ddc, max: max, waarde: cur.map { Double($0) / Double(max) } ?? 1)
            }
            return Scherm(id: id, naam: naam, ingebouwd: false, ddc: nil, waarde: software[id] ?? 1)
        }
    }

    func zet(_ id: CGDirectDisplayID, _ v: Double) {
        guard let i = schermen.firstIndex(where: { $0.id == id }) else { return }
        schermen[i].waarde = v
        let s = schermen[i]
        if s.ingebouwd { _ = Ingebouwd.set?(id, Float(v)) }
        else if let ddc = s.ddc { stuur(ddc, id, Int((v * Double(s.max)).rounded())) }
        else { software[id] = v; gamma(id, v) }
    }

    func stuur(_ ddc: DDC, _ id: CGDirectDisplayID, _ v: Int) {
        lock.lock()
        let bezig = wacht[id] != nil
        wacht[id] = v
        lock.unlock()
        guard !bezig else { return }
        queue.async { [self] in
            while true {
                lock.lock()
                guard let v = wacht[id] else { lock.unlock(); return }
                lock.unlock()
                ddc.write(v)
                lock.lock()
                if wacht[id] == v { wacht[id] = nil; lock.unlock(); return }
                lock.unlock()
            }
        }
    }

    func gamma(_ id: CGDirectDisplayID, _ v: Double) {
        let f = Float(max(v, 0.2))
        CGSetDisplayTransferByFormula(id, 0, f, 1, 0, f, 1, 0, f, 1)
    }

    func verversGamma() {
        software.filter { $0.value < 1 }.forEach { gamma($0.key, $0.value) }
    }
}

struct HelderheidPanel: View {
    @ObservedObject var model: Helderheid
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text("Helderheid")
                Spacer()
            }
            ForEach(model.schermen) { s in
                HStack(spacing: 10) {
                    Image(systemName: s.ingebouwd ? "laptopcomputer" : "display").font(.system(size: 18)).frame(width: 28, height: 28)
                    Text(s.naam).lineLimit(1).frame(width: 96, alignment: .leading).help(s.soort == "software" ? "\(s.naam): deze monitor laat zich niet regelen, Steve dimt het beeld" : s.naam)
                    Slider(value: Binding(get: { s.waarde }, set: { model.zet(s.id, $0) }), in: (s.soort == "software" ? 0.2 : 0)...1)
                        .tint(Brand.aan)
                    Text("\(Int((s.waarde * 100).rounded()))%").monospacedDigit()
                        .foregroundStyle(Brand.tekstZacht)
                        .lineLimit(1).fixedSize().frame(width: 44, alignment: .trailing)
                }
                .surface()
            }
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
    }
}
