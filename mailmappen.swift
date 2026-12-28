import AppKit

enum MailMappen {
    static let naam = "Mailmappen op alfabet"

    static func sorteer(_ mappen: [String: [String: Any]]) -> [String: [String: Any]]? {
        let eigen = mappen.keys.filter { !$0.hasPrefix("[") && !MailMap.systeem.contains($0.lowercased()) }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        let start = eigen.compactMap { mappen[$0]?["MailboxDisplayIndex"] as? Int }.min() ?? 0
        var r = mappen, anders = false
        for (i, k) in eigen.enumerated() where mappen[k]?["MailboxDisplayIndex"] as? Int != start + i {
            r[k]?["MailboxDisplayIndex"] = start + i
            anders = true
        }
        return anders ? r : nil
    }

    static func sorteer(bestand url: URL) throws {
        var vorm = PropertyListSerialization.PropertyListFormat.binary
        guard var d = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: &vorm) as? [String: Any],
              let mappen = d["mboxes"] as? [String: [String: Any]], let nieuw = sorteer(mappen) else { return }
        d["mboxes"] = nieuw
        let data = try PropertyListSerialization.data(fromPropertyList: d, format: vorm, options: 0)
        guard NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.mail").isEmpty else { return }
        try data.write(to: url, options: .atomic)
    }

    static func sorteerAlles() {
        let fm = FileManager.default
        func inhoud(_ u: URL) -> [URL] { (try? fm.contentsOfDirectory(at: u, includingPropertiesForKeys: nil)) ?? [] }
        for versie in inhoud(fm.homeDirectoryForCurrentUser.appending(path: "Library/Mail")) where versie.lastPathComponent.hasPrefix("V") {
            for account in inhoud(versie) {
                let f = account.appending(path: ".mboxCache.plist")
                guard fm.fileExists(atPath: f.path) else { continue }
                do { try sorteer(bestand: f) } catch { NSLog("Steve: mailmappen sorteren lukte niet: \(error)") }
            }
        }
    }
}

func mailmappenSelftest() {
    func map(_ i: Int?) -> [String: Any] { i.map { ["MailboxDisplayIndex": $0] } ?? [:] }
    let r = MailMappen.sorteer(["INBOX": map(0), "[Gmail]": map(0), "Zon": map(7), "BC": map(6), "Bakker": map(8), "goudvis": map(nil)])!
    precondition(["Bakker", "BC", "goudvis", "Zon", "INBOX"].map { r[$0]?["MailboxDisplayIndex"] as? Int } == [6, 7, 8, 9, 0], "mailmappen op alfabet")
    precondition(MailMappen.sorteer(r) == nil, "gesorteerd blijft onaangeraakt")
}
