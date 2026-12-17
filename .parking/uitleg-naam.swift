    static func naam(_ name: String) -> Text {
        let p = name.components(separatedBy: " ⌃")
        return p.count == 2 ? Text(p[0]) + Text(" ⌃" + p[1]).foregroundColor(Brand.tekstZacht) : Text(name)
    }
