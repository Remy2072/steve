# Schaal (geparkeerd)

Uit Steve gehaald in 1.9.4: het scherpe schalen brak de schermindeling bij een collega met een gewone externe monitor (op een ultrawide werkte het). Later in een closed beta testen.

Terugzetten: beide bestanden terug in de root, in `build.sh` `-import-objc-header virtueel.h` en `schaal.swift` aan swiftc toevoegen, en onderstaande stukken terug in `main.swift`.

## Uit ONTWIKKELEN.md

- **Schaal** (zoals BetterDisplay): submenu per extern scherm met 100% (de echte resolutie), 125, 150 en 175% scherp, en 200% als macOS daar zelf een HiDPI-stand voor heeft. Gewone standen zet Steve blijvend via `CGConfigureDisplayWithDisplayMode`. Voor de scherpe standen maakt `Scherp` in `schaal.swift` een virtueel HiDPI-scherm met de private API `CGVirtualDisplay` (gedeclareerd in `virtueel.h`, door `build.sh` meegegeven met `-import-objc-header`) en laat het echte scherm dat spiegelen. macOS tekent dan op 2× en schaalt terug naar de echte resolutie. Steve controleert daarna tot 6 seconden lang of het echte scherm echt spiegelt, in de gekozen stand (macOS zet soms de vorige indeling terug); zo niet, dan haalt hij het virtuele scherm weg, piept en onthoudt hij niets. Pas als het gelukt is, onthoudt hij de keuze. Was het echte scherm het hoofdscherm, dan wordt het virtuele scherm dat ook. Het virtuele scherm verdwijnt als Steve stopt of crasht, als je een gewone stand kiest of Schaal uitzet; de keuze per scherm (`scherp` in de defaults) komt terug bij opstarten en bij opnieuw aansluiten. Een macOS-update kan de private API breken.

## Uit main.swift

```swift
        ("display", "Schaal", "Kies per extern scherm hoe groot alles is, zoals 100% of 125% in Windows. De standen onder Scherp houden je resolutie en blijven scherp."),

    let scherp = Scherp()

        if aan("Schaal") { scherp.start() }

        case "Schaal": on ? scherp.start() : scherp.stop()

    @objc func zetSchaal(_ item: NSMenuItem) {
        guard let (id, mode) = item.representedObject as? (CGDirectDisplayID, CGDisplayMode) else { return }
        guard scherp.procent(id) != nil else { return Schaal.zet(id, mode) }
        scherp.kies(id, nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { Schaal.zet(id, mode) }
    }

    @objc func zetScherp(_ item: NSMenuItem) {
        guard let (id, p) = item.representedObject as? (CGDirectDisplayID, Int) else { return }
        scherp.kies(id, p)
    }

        if aan("Schaal"), let schaal = Schaal.menuItem(self, #selector(zetSchaal(_:)), scherp: scherp, #selector(zetScherp(_:))) { menu.addItem(schaal) }

    precondition(Scherp.maat(3440, 1440, 125) == (2752, 1152) && Scherp.maat(2560, 1440, 150) == (1706, 960), "schaal")

```
