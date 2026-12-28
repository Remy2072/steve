import AppKit
import SwiftUI

enum MailMap {
    struct Mail: Equatable { var afzender: String, onderwerp: String, naam = "" }
    struct Groep { var afzender: String, naam: String, klant: String?, aantal = 0 }
    struct Selectie: Equatable {
        var account = "", afzender = "", onderwerp = "", tekst = ""
        var ids: [String] = [], mappen: [String] = [], mails: [Mail] = []
    }

    static let systeem: Set<String> = [
        "inbox", "concepten", "verzonden berichten", "prullenbak", "spam", "alle e-mail", "belangrijk", "met ster", "archief",
        "drafts", "sent messages", "sent mail", "deleted messages", "trash", "bin", "junk", "all mail", "important", "starred", "archive", "notes",
    ]

    static let lees = """
        on run argv
            with timeout of 60 seconds
                tell application id "com.apple.mail"
                    set uit to ""
                    set acc to missing value
                    set eerste to missing value
                    repeat with m in (get selection)
                        set a to account of mailbox of m
                        if acc is missing value then
                            set acc to a
                            set inkomend to id of every message of mailbox "INBOX" of acc
                            set uit to "A" & tab & (id of acc) & linefeed
                        end if
                        if id of a is id of acc and inkomend contains (id of m) then
                            if eerste is missing value then set eerste to contents of m
                            set uit to uit & "M" & tab & (id of m) & tab & (extract address from (sender of m)) & tab & (extract name from (sender of m)) & tab & (subject of m) & linefeed
                        end if
                    end repeat
                    if acc is missing value then return ""
                    repeat with n in (get name of every mailbox of acc)
                        set uit to uit & "B" & tab & n & linefeed
                    end repeat
                    if eerste is not missing value then
                        try
                            set t to content of eerste
                            if length of t > 20000 then set t to text 1 thru 20000 of t
                            set uit to uit & "C" & linefeed & t
                        end try
                    end if
                    return uit
                end tell
            end timeout
        end run
        """

    static let maak = """
        on run argv
            with timeout of 60 seconds
                tell application id "com.apple.mail"
                    tell account id (item 1 of argv) to make new mailbox with properties {name:item 2 of argv}
                end tell
            end timeout
        end run
        """

    static let controle = """
        on run argv
            with timeout of 60 seconds
                tell application id "com.apple.mail"
                    set acc to account id (item 1 of argv)
                    repeat 40 times
                        set inkomend to id of every message of mailbox "INBOX" of acc
                        set blijft to 0
                        repeat with i from 2 to count of argv
                            if inkomend contains ((item i of argv) as integer) then set blijft to blijft + 1
                        end repeat
                        if blijft is 0 then return
                        delay 0.25
                    end repeat
                    error "de mail staat nog in Inkomend."
                end tell
            end timeout
        end run
        """

    static func kinderen(_ e: AXUIElement) -> [AXUIElement] {
        var v: CFTypeRef?
        AXUIElementCopyAttributeValue(e, kAXChildrenAttribute as CFString, &v)
        return v as? [AXUIElement] ?? []
    }

    static func waarde(_ e: AXUIElement, _ naam: String) -> Any? {
        var v: CFTypeRef?
        AXUIElementCopyAttributeValue(e, naam as CFString, &v)
        return v
    }

    static func doelen(_ map: String, pid: pid_t) -> [AXUIElement]? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 5)
        guard let balk = waarde(app, kAXMenuBarAttribute) else { return nil }
        let items = kinderen(balk as! AXUIElement).flatMap(kinderen).flatMap(kinderen)
        guard let naar = items.first(where: { ["Verplaats naar", "Move to"].contains(waarde($0, kAXTitleAttribute) as? String ?? "") }) else { return nil }
        return kinderen(naar).flatMap(kinderen).filter { waarde($0, kAXTitleAttribute) as? String == map }
    }

    static func inMenu(_ map: String, pid: pid_t) -> Bool { doelen(map, pid: pid)?.isEmpty == false }

    static func kies(_ map: String, pid: pid_t) -> String? {
        guard let doelen = doelen(map, pid: pid) else { return "Verplaats naar is niet te vinden in het menu van Mail." }
        guard doelen.count == 1 else { return doelen.isEmpty ? "\(map) staat niet in het menu van Mail." : "\(map) staat er twee keer in." }
        guard waarde(doelen[0], kAXEnabledAttribute) as? Bool == true else { return "Mail laat deze mail nu niet verplaatsen." }
        let r = AXUIElementPerformAction(doelen[0], kAXPressAction as CFString)
        return r == .success || r == .cannotComplete ? nil : "Mail reageert niet (\(r.rawValue))."
    }

    static func parse(_ s: String) -> Selectie? {
        var r = Selectie()
        let deel = s.range(of: "\nC\n")
        r.tekst = deel.map { String(s[$0.upperBound...]) } ?? ""
        for regel in s[..<(deel?.lowerBound ?? s.endIndex)].split(separator: "\n") {
            let v = regel.split(separator: "\t", maxSplits: 4, omittingEmptySubsequences: false).map(String.init)
            switch v[0] {
            case "A" where v.count > 1: r.account = v[1]
            case "M" where v.count == 5:
                if r.ids.isEmpty { r.afzender = v[2].lowercased(); r.onderwerp = v[4] }
                r.ids.append(v[1])
                r.mails.append(Mail(afzender: v[2].lowercased(), onderwerp: v[4], naam: v[3].lowercased() == v[2].lowercased() ? "" : v[3]))
            case "B" where v.count > 1 && !systeem.contains(v[1].lowercased()): r.mappen.append(v[1])
            default: break
            }
        }
        return r.account.isEmpty || r.ids.isEmpty ? nil : r
    }

    static func kaal(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).filter { $0.isLetter || $0.isNumber }
    }

    static func nieuw(_ tekst: String, _ mappen: [String]) -> String? {
        let naam = tekst.split(whereSeparator: { $0.isWhitespace || $0 == "/" }).joined(separator: " ")
        return kaal(naam).isEmpty || bestaat(naam, mappen) != nil ? nil : naam
    }

    static func bestaat(_ tekst: String, _ mappen: [String]) -> String? {
        let q = kaal(tekst)
        if q.isEmpty { return nil }
        return mappen.first { kaal($0) == q } ?? systeem.first { kaal($0) == q }?.capitalized
    }

    static func uitDomein(_ domein: Substring, _ mappen: [String]) -> String? {
        let delen = domein.split(separator: ".").dropLast().map { kaal(String($0)) }
        return mappen.first { delen.contains(kaal($0)) }
    }

    static func uitOnderwerp(_ onderwerp: String, _ mappen: [String]) -> String? {
        let w = onderwerp.split { !$0.isLetter && !$0.isNumber }.map { kaal(String($0)) }
        let reeksen = Set(w.indices.flatMap { i in (i..<min(i + 4, w.count)).map { w[i...$0].joined() } })
        return mappen.filter { reeksen.contains(kaal($0)) }.max { kaal($0).count < kaal($1).count }
    }

    static func uitTekst(_ tekst: String, _ mappen: [String]) -> String? {
        var telling: [String: Int] = [:]
        for m in tekst.matches(of: #/@([A-Za-z0-9.-]+\.[A-Za-z]{2,})/#) {
            if let map = uitDomein(m.1, mappen) { telling[map, default: 0] += 1 }
        }
        return telling.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
    }

    static func klant(_ m: Mail, _ mappen: [String]) -> String? {
        uitDomein(m.afzender.split(separator: "@").last ?? "", mappen) ?? uitOnderwerp(m.onderwerp, mappen)
    }

    static func klanten(_ s: Selectie) -> Set<String> {
        Set(s.mails.compactMap { klant($0, s.mappen) })
    }

    static func kern(_ onderwerp: String) -> String {
        let k = onderwerp.replacing(#/^\s*((re|antw|aw|fw|fwd|doorst|wg)\s*:\s*)+/#.ignoresCase(), with: "")
        return k.isEmpty ? onderwerp : k
    }

    static func kort(_ naam: String) -> String {
        naam.components(separatedBy: " | ").first { !$0.isEmpty } ?? naam
    }

    static func groepen(_ s: Selectie) -> [Groep] {
        var uit: [Groep] = []
        for m in s.mails {
            let k = klant(m, s.mappen)
            let g = uit.firstIndex { $0.afzender == m.afzender && $0.klant == k } ?? uit.count
            if g == uit.count { uit.append(Groep(afzender: m.afzender, naam: s.mails.first { $0.afzender == m.afzender && !$0.naam.isEmpty }.map { kort($0.naam) } ?? "", klant: k)) }
            uit[g].aantal += 1
        }
        return uit
    }

    static func voorstel(_ s: Selectie, onthouden: [String: String]) -> String? {
        let klanten = klanten(s)
        if klanten.count > 1 { return nil }
        let vorige = onthouden[s.afzender].flatMap { s.mappen.contains($0) ? $0 : nil }
        if let klant = uitDomein(s.afzender.split(separator: "@").last ?? "", s.mappen) { return vorige ?? klant }
        return uitOnderwerp(s.onderwerp, s.mappen) ?? klanten.first ?? uitTekst(s.tekst, s.mappen) ?? vorige
    }

    static func zoek(_ tekst: String, in mappen: [String], voorstel: String?) -> [String] {
        let q = kaal(tekst)
        if q.isEmpty { return mappen.filter { $0 != voorstel } }
        return mappen.filter { kaal($0).hasPrefix(q) } + mappen.filter { !kaal($0).hasPrefix(q) && kaal($0).contains(q) }
    }

    static func draai(_ script: String, _ args: [String] = []) async -> (uit: String, fout: String?) {
        await Task.detached {
            let p = Process(), uit = Pipe(), fout = Pipe()
            p.executableURL = URL(filePath: "/usr/bin/osascript")
            p.arguments = ["-e", script] + args
            p.standardOutput = uit
            p.standardError = fout
            do { try p.run() } catch { return ("", error.localizedDescription) }
            let tekst = String(decoding: uit.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            let melding = String(decoding: fout.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            p.waitUntilExit()
            return (tekst, p.terminationStatus == 0 ? nil : melding)
        }.value
    }
}

@MainActor
final class MailModel: ObservableObject {
    static let rijen = 8
    @Published var zoek = "" { didSet { if zoek != oldValue { kiesEerste() } } }
    @Published var keuze: Int?
    @Published var selectie: MailMap.Selectie?
    @Published var melding: String?
    @Published var bezig = false
    @Published var voorstel: String?
    var enterVoorstel: Bool { keuze == nil && voorstel != nil && MailMap.kaal(zoek).isEmpty }
    var klaar: () -> Void = {}
    var heropen: () -> Void = {}

    var resultaten: [String] {
        Array(MailMap.zoek(zoek, in: selectie?.mappen ?? [], voorstel: voorstel).prefix(nieuw == nil && bestaat == nil ? Self.rijen : Self.rijen - 1))
    }
    var nieuw: String? { selectie.flatMap { MailMap.nieuw(zoek, $0.mappen) } }
    var bestaat: String? { selectie.flatMap { MailMap.bestaat(zoek, $0.mappen) } }
    var aantal: Int { resultaten.count + (nieuw == nil ? 0 : 1) }

    func kiesEerste() {
        keuze = aantal == 0 || MailMap.kaal(zoek).isEmpty ? nil : 0
    }

    func open() {
        guard !bezig else { return }
        zoek = ""
        selectie = nil
        voorstel = nil
        keuze = nil
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.mail").isEmpty else {
            melding = "Mail is niet open."
            return
        }
        melding = "Mail lezen…"
        bezig = true
        Task {
            let r = await MailMap.draai(MailMap.lees)
            bezig = false
            if let fout = r.fout { return melding = Self.uitleg(fout) }
            guard let s = MailMap.parse(r.uit) else { return melding = "Selecteer eerst een mail in Inkomend." }
            voorstel = MailMap.voorstel(s, onthouden: Self.onthouden)
            selectie = s
            melding = nil
            kiesEerste()
        }
    }

    static var onthouden: [String: String] { UserDefaults.standard.dictionary(forKey: "mailMappen") as? [String: String] ?? [:] }

    static func uitleg(_ fout: String) -> String {
        fout.contains("-1743") ? "Steve mag Mail niet bedienen. Zet dat aan in Systeeminstellingen > Privacy en beveiliging > Automatisering."
            : "Dat lukte niet: \(fout.trimmingCharacters(in: .whitespacesAndNewlines))"
    }

    func stap(_ d: Int) {
        guard aantal > 0 else { return }
        keuze = min(max((keuze ?? (d > 0 ? -1 : 0)) + d, 0), aantal - 1)
    }

    func enter() {
        guard !enterVoorstel else { return verplaats(voorstel) }
        guard let i = keuze else { return }
        let mappen = resultaten
        if mappen.indices.contains(i) { verplaats(mappen[i]) } else { verplaats(nieuw, maken: true) }
    }

    func verplaats(_ map: String?, maken: Bool = false) {
        guard !bezig, let map, let s = selectie else { return }
        guard AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) else {
            return melding = "Steve heeft toegang tot Toegankelijkheid nodig. Zet dat aan in Systeeminstellingen > Privacy en beveiliging en probeer het opnieuw."
        }
        bezig = true
        klaar()
        Task {
            let fout = await doe(map, s, maken: maken)
            bezig = false
            if let fout {
                melding = Self.uitleg(fout)
                return heropen()
            }
            var o = Self.onthouden
            o[s.afzender] = map
            UserDefaults.standard.set(o, forKey: "mailMappen")
        }
    }

    func doe(_ map: String, _ s: MailMap.Selectie, maken: Bool = false) async -> String? {
        guard let mail = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.mail").first else { return "Mail is niet open." }
        for _ in 0..<40 where !mail.isActive { try? await Task.sleep(for: .milliseconds(50)) }
        guard mail.isActive else { return "Mail kwam niet naar voren." }
        let nu = await MailMap.draai(MailMap.lees)
        if let fout = nu.fout { return fout }
        guard MailMap.parse(nu.uit)?.ids == s.ids else { return "de selectie in Mail is veranderd. Er is niets verplaatst." }
        if maken, let fout = await MailMap.draai(MailMap.maak, [s.account, map]).fout { return fout }
        for _ in 0..<60 where maken && !MailMap.inMenu(map, pid: mail.processIdentifier) { try? await Task.sleep(for: .milliseconds(250)) }
        if let fout = MailMap.kies(map, pid: mail.processIdentifier) { return fout }
        return await MailMap.draai(MailMap.controle, [s.account] + s.ids).fout
    }
}

struct MailPanel: View {
    @ObservedObject var model: MailModel
    let close: () -> Void
    @FocusState var focus: Bool
    var mails: [MailMap.Mail] { model.selectie?.mails ?? [] }

    var groepen: [MailMap.Groep] { model.selectie.map(MailMap.groepen) ?? [] }
    var klanten: Int { model.selectie.map { MailMap.klanten($0).count } ?? 0 }
    var laden: Bool { model.bezig && model.selectie == nil }

    func label(_ tekst: String) -> some View {
        Text(tekst)
            .font(Brand.font(11))
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Capsule().fill(Brand.knopZacht))
            .fixedSize()
    }

    func groep(_ g: MailMap.Groep) -> some View {
        let map = klanten > 1 ? g.klant : nil
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 8) {
                Text(g.naam.isEmpty ? g.afzender : g.naam).lineLimit(1)
                if mails.count > 1 { Text(g.aantal == 1 ? "1 mail" : "\(g.aantal) mails").foregroundStyle(Brand.tekstZacht).fixedSize() }
                Spacer(minLength: 0)
                if let map { label(map).accessibilityLabel("hoort bij \(map)") }
            }
            .frame(height: 22)
            if mails.count == 1, let o = mails.first.map({ MailMap.kern($0.onderwerp) }) {
                Text(o.isEmpty ? "Geen onderwerp" : o).lineLimit(2).foregroundStyle(Brand.tekstZacht)
            }
        }
        .accessibilityElement(children: .combine)
    }

    var mailBlok: some View {
        let alle = groepen, toon = Array(alle.prefix(4)), weg = alle.dropFirst(4)
        return VStack(alignment: .leading, spacing: 6) {
            if laden {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Mail lezen…").frame(height: 22)
                    Text(" ")
                }
                .foregroundStyle(Brand.tekstZacht)
            }
            ForEach(Array(toon.enumerated()), id: \.offset) { _, g in groep(g) }
            if !weg.isEmpty {
                Text("En \(weg.reduce(0) { $0 + $1.aantal }) mails van \(weg.count == 1 ? "nog een afzender" : "nog \(weg.count) afzenders")")
                    .foregroundStyle(Brand.tekstZacht)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .surface()
        .help(mails.map { "\($0.onderwerp) (\($0.afzender))" }.joined(separator: "\n"))
    }

    func notitie(_ tekst: String, icon: String? = nil, vlak: Color = Brand.knopZacht, kleur: Color = Brand.tekstZacht) -> some View {
        HStack(spacing: 8) {
            if let icon { Image(systemName: icon) }
            Text(tekst).lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(kleur)
        .padding(.horizontal, 14)
        .frame(height: 30)
        .background(Capsule().fill(vlak))
        .accessibilityElement(children: .combine)
    }

    func rij(_ icon: String, _ tekst: String, _ i: Int, _ actie: @escaping () -> Void) -> some View {
        Button(action: actie) {
            HStack {
                Image(systemName: icon).frame(width: 20)
                Text(tekst).lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: 6).fill(model.keuze == i ? Brand.knopZacht : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(model.keuze == i ? .isSelected : [])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SluitKnop(close: close)
                Text(mails.count > 1 ? "\(mails.count) mails opruimen" : "Mail opruimen")
                Spacer()
            }
            if laden || !mails.isEmpty { mailBlok }
            TextField("Zoek een map", text: $model.zoek)
                .textFieldStyle(.plain)
                .focused($focus)
                .onSubmit { model.enter() }
                .onKeyPress(.downArrow) { model.stap(1); return .handled }
                .onKeyPress(.upArrow) { model.stap(-1); return .handled }
                .surface()
            if let v = model.voorstel {
                Button { model.verplaats(v) } label: {
                    HStack {
                        Image(systemName: "folder")
                        Text("Verplaats naar \(v)").lineLimit(1)
                        Spacer()
                        Image(systemName: "return").opacity(model.enterVoorstel ? 1 : 0)
                    }
                }
                .buttonStyle(Knop(fill: Brand.lime, hover: Brand.limeHover))
                .disabled(model.bezig)
            } else if klanten > 1 {
                notitie("\(klanten) klanten door elkaar, kies zelf een map", icon: "exclamationmark.triangle.fill", vlak: Brand.foutVlak, kleur: Brand.fout)
            } else {
                notitie(model.selectie == nil ? " " : mails.count > 1 ? "Geen voorstel voor deze mails" : "Geen voorstel voor deze mail")
                    .opacity(laden ? 0.5 : 1)
            }
            VStack(alignment: .leading, spacing: 0) {
                if laden {
                    EmptyView()
                } else if let m = model.melding {
                    Text(m).foregroundStyle(Brand.tekstZacht).padding(10)
                } else if model.aantal == 0 && model.bestaat == nil {
                    Text("Geen map gevonden.").foregroundStyle(Brand.tekstZacht).padding(10)
                } else {
                    ForEach(Array(model.resultaten.enumerated()), id: \.element) { i, map in
                        rij("folder", map, i) { model.verplaats(map) }
                    }
                    if let n = model.nieuw {
                        rij("folder.badge.plus", "Nieuwe map \(n) maken", model.resultaten.count) { model.verplaats(n, maken: true) }
                    } else if let b = model.bestaat {
                        Text("De map \(b) bestaat al.").foregroundStyle(Brand.tekstZacht).padding(.horizontal, 10).frame(height: 30)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 30 * CGFloat(MailModel.rijen), alignment: .topLeading)
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 10).fill(Brand.kaart))
            .opacity(model.bezig ? 0.5 : 1)
        }
        .font(Brand.font(13))
        .foregroundStyle(Brand.tekst)
        .padding(16)
        .frame(width: 380)
        .onAppear { focus = true }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in focus = true }
    }
}

func mailSelftest() {
    let s = MailMap.parse("A\tacc\nM\t12\tSanne@Fietsplezier.nl\tSanne Jansen\tAntw: a\tb\nM\t13\tx@y.nl\tX@y.nl\tc\nB\tINBOX\nB\tSpam\nB\tAB12\nB\tFietsplezier\nB\tZon\nB\tMaanZon\n")!
    precondition(s.ids == ["12", "13"] && s.afzender == "sanne@fietsplezier.nl" && s.onderwerp == "Antw: a\tb", "mail parse")
    precondition(s.mappen == ["AB12", "Fietsplezier", "Zon", "MaanZon"] && MailMap.parse("") == nil, "mail mappen zonder systeemmappen")
    precondition(MailMap.voorstel(s, onthouden: [:]) == "Fietsplezier", "mail voorstel uit domein")
    precondition(MailMap.voorstel(s, onthouden: [s.afzender: "AB12"]) == "AB12", "mail onthouden gaat voor")
    precondition(MailMap.voorstel(s, onthouden: [s.afzender: "Weg"]) == "Fietsplezier", "mail verdwenen map telt niet")
    var los = s
    los.afzender = "support@ticketdienst.net"
    los.mails = []
    precondition(MailMap.voorstel(los, onthouden: [:]) == nil, "mail onbekende afzender")
    precondition(MailMap.zoek("zon", in: s.mappen, voorstel: nil) == ["Zon", "MaanZon"] && !MailMap.zoek("", in: s.mappen, voorstel: "Zon").contains("Zon"), "mail zoeken")
    precondition(MailMap.nieuw(" Bakker / Zn ", s.mappen) == "Bakker Zn" && MailMap.nieuw("maan zon", s.mappen) == nil && MailMap.nieuw("Spam", s.mappen) == nil && MailMap.nieuw(" ", s.mappen) == nil, "mail nieuwe map")
    precondition(MailMap.bestaat("ab 12", s.mappen) == "AB12" && MailMap.bestaat("ab", s.mappen) == nil && MailMap.bestaat("", s.mappen) == nil, "mail map bestaat al")
    los.tekst = "Van: yves@maanzon.nl, a@eigenbureau.nl"
    precondition(MailMap.voorstel(los, onthouden: [los.afzender: "AB12"]) == "MaanZon", "mail klantdomein in de tekst")
    los.onderwerp = "Fwd: AB 12 - form"
    precondition(MailMap.voorstel(los, onthouden: [:]) == "AB12" && MailMap.uitOnderwerp("MaanZon", ["Zon"]) == nil, "mail map in onderwerp")
    precondition(MailMap.parse("A\ta\nM\t1\tx@y.nl\t\tz\nB\tZon\nC\nhoi\nB\tNep")! == .init(account: "a", afzender: "x@y.nl", onderwerp: "z", tekst: "hoi\nB\tNep", ids: ["1"], mappen: ["Zon"], mails: [.init(afzender: "x@y.nl", onderwerp: "z")]), "mail tekst los van mappen")
    var meer = s
    meer.mails.append(.init(afzender: "a@eigenbureau.nl", onderwerp: "Maanzon - Form"))
    precondition(MailMap.klanten(s).count == 1 && MailMap.klanten(meer).count == 2 && MailMap.voorstel(meer, onthouden: [s.afzender: "AB12"]) == nil, "mail verschillende klanten geeft geen voorstel")
    precondition(s.mails.map(\.naam) == ["Sanne Jansen", ""], "mail naam van de afzender, niet als het alleen het adres is")
    precondition(MailMap.kern("Fwd: RE: Antw : [X] a") == "[X] a" && MailMap.kern("Re:") == "Re:" && MailMap.kern("Regels: a") == "Regels: a", "mail onderwerp zonder Re en Fwd")
    meer.mails.append(.init(afzender: s.afzender, onderwerp: "Re: a\tb"))
    let g = MailMap.groepen(meer)
    precondition(g.map(\.klant) == ["Fietsplezier", nil, "MaanZon"] && g.map(\.aantal) == [2, 1, 1] && MailMap.kort("An Jansen | Bedrijf") == "An Jansen", "mail groepen per afzender en klant")
    meer.mails = [.init(afzender: "a@b.nl", onderwerp: "x"), .init(afzender: "a@b.nl", onderwerp: "y", naam: "An")]
    precondition(MailMap.groepen(meer).map(\.naam) == ["An"], "mail naam uit een andere mail van dezelfde afzender")
}
