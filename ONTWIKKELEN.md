# Ontwikkelen

## Bouwen

```sh
./build.sh            # bouwt naar build.noindex/Steve.app en draait de selftest
./build.sh --install  # zet hem in /Applications en start hem opnieuw
```

Nodig: de Swift-compiler (Xcode Command Line Tools). Steve draait op macOS 15 of nieuwer, op Apple silicon. De Suisse Intl-font wordt bij het bouwen uit `~/Documents/Projecten/Servers/mijn-omelette/static/fonts` (of de Omelette-site in de Hugo-map) gehaald, net als bij Bakje. Zonder die font gebruikt Steve het systeemlettertype.

Steve tekent zijn app-icoon zelf (`Steve --icon <map>.iconset`, gebruikt door `build.sh`); verwijder `AppIcon.icns` en bouw opnieuw om het te vernieuwen.

Steve volgt standaard de lichte of donkere weergave van macOS; bovenaan Instellingen (⌘,) kies je Systeem, Licht of Donker, en daaronder Open bij inloggen. De kleuren staan als paren (licht, donker) in `Brand.palet` in `main.swift`, afgeleid van de kleuren van de Omelette-site; de selftest controleert dat tekst in beide weergaven WCAG AA haalt. Lime knoppen en de sleepzone blijven in donker licht met zwarte tekst (`OpLime`).

## Hoe de functies werken

Onderaan het menu zet je in **Instellingen** functies aan of uit: wat uit staat verdwijnt uit het menu en doet niets meer (ook de sneltoetsen ⌃⌘C en ⌃⌘V, opmaak weghalen en Apple Muziek blokkeren); opgeslagen als `uit` in de defaults. De schakelaar **Alles** bovenaan zet alle functies in één keer aan of uit; hij staat aan zolang er niets uit staat. **Uitleg** opent een venster met alle functies en een korte omschrijving (`UitlegPanel` in `main.swift`; nieuwe functie = daar ook een regel bij).

- **Opmaak weghalen bij kopiëren** (was Pure Paste): opgemaakte tekst op het klembord wordt platte tekst. Wachtwoorden, bestanden, gekopieerde afbeeldingen en het klembord van je iPhone (Universal Clipboard) blijven ongemoeid.
- **Apple Muziek blokkeren** (was noTunes en SpotifyPlay): opent de Muziek-app vanzelf, bijvoorbeeld door de play-toets, dan sluit Steve hem en laat het Spotify afspelen. Vraagt één keer toestemming om Spotify te besturen.
- **Kleuren** (was ColorSlurp en Pika): ⌃⌘C kiest een kleur van je scherm en kopieert hem. Het Kleurenvenster heeft schuifjes in RGB, HSL of HSB, een HEX-veld en je laatste 12 kleuren in blokjes.
- **Internetsnelheid testen** (was Speediness): draait het ingebouwde `networkQuality` van macOS.

- **Wakker houden** (was Amphetamine): houdt je Mac en scherm wakker, en ook dichtgeklapt zonder monitor. Waarschuwt bij aanzetten als je op accu zit. Stopt vanzelf op batterij bij 10% of minder, en als Steve stopt (ook via `pkill`). Na een crash zet Steve bij het starten het slapen bij dichtklappen weer aan. Het icoon in de menubalk is gevuld zolang het aanstaat. Na opnieuw opstarten staat het uit.
- **Op afstand werken** (was de skill jarvis): zet Wakker houden aan en opent de Claude-app en Tailscale, zodat je dichtgeklapt vanaf je telefoon verder kunt (Claude-app → Code → Apparaten). Waarschuwt als je op accu zit. Uitzetten zet Wakker houden altijd uit, en stopt verder alleen wat Steve erbij aanzette: devservers die er bij het aanzetten nog niet waren, en Tailscale (incl. de preview via `tailscale serve`) als Steve het opende. Werkt met Tailscale van de website en uit de App Store. Zet je Wakker houden zelf uit, dan gaat dit ook uit. Zolang het aanstaat heeft het icoon in de menubalk een antenne. Dichtgeklapt op accu laat macOS de Mac toch slapen; daarom vraagt Steve de eerste keer om je wachtwoord en zet het `/etc/sudoers.d/steve-wakker` neer, waarmee Steve alleen `pmset -a disablesleep 0/1` zonder wachtwoord mag draaien. Wakker houden zet dat aan, uitzetten (ook bij stoppen, starten of accu op 10%) zet het terug. Herstart Steve door een update of herinstallatie terwijl dit aanstaat, dan gaat het na de herstart weer aan.
- **Apps verwijderen** (was AppCleaner): sleep één of meer apps in het venster of kies ze. Je kunt later apps toevoegen; Lijst leegmaken en het kruisje per app halen alleen uit de lijst. Steve zoekt de bijbehorende bestanden in je eigen Bibliotheek (op bundle-id en appnaam) en verplaatst wat aangevinkt is naar de prullenmand. Apps van Apple blijven staan, en bestanden van andere geïnstalleerde apps met een gelijkende bundle-id (zoals Chrome Canary bij Chrome) ook. Staat dezelfde app ook ergens anders (bijvoorbeeld een oude kopie uit Downloads naast die in `/Applications`), dan staan de restjes standaard uit. `/Library` buiten je thuismap wordt niet doorzocht.
- **Devservers**: toont welke Hugo-, Node-, Python- en andere devservers luisteren, met poort en projectmap. Openen in de browser of stoppen met één klik.
- **Git overzicht**: kijkt in `~/Documents/Projecten` en `~/Documents/RMD Innovations` (tot 5 mappen diep, zonder `node_modules` en `Archive`) welke repo's wijzigingen hebben die nog niet gecommit zijn, commits die nog niet gepusht zijn, of geen remote. Haalt op de achtergrond GitHub op (`git fetch`, hooguit eens per 5 minuten, of meteen met de ververs-knop) en laat zien wat er "achter" loopt; de pijl omlaag doet `git pull --ff-only`. Per project een knop naar VS Code.
- **Claude sessies**: welke Claude Code-processen er draaien (VS Code, Claude-app of Terminal), met de titel van de sessie (eigen naam gaat voor de automatische), de map, hoe lang al en hoeveel cpu, plus een stopknop (SIGTERM).
- **Toetsenbord schoonmaken** (was KeyboardCleanTool): blokkeert alle toetsen, ook volume en helderheid, tot je met de muis op Klaar klikt. Stopt vanzelf na 5 minuten, als je scherm gaat slapen of als je het uitzet in Instellingen. Vraagt één keer toegang tot Toegankelijkheid. De aan/uit-knop en Touch ID blijven werken.
- **Volume per app** (zoals de volumemixer van Windows): ⌃⌘V opent het venster, de resetknop zet alle apps terug op 100% (en ongedempt); elke app die geluid maakt krijgt een schuif en een dempknop. Steve onthoudt het volume per app en zet het terug zodra die app weer speelt. Alleen apps die zachter of gedempt staan en geluid maken (of dat de laatste 30 seconden deden) worden omgeleid, zodat je Mac gewoon kan slapen; van een kort geluidje van een gedempte app kan het begin nog doorkomen. Dat omleiden gaat via de audiotaps van macOS zelf (geen extra driver); de aan/uit-knop in het venster zet alles terug. Vraagt één keer toestemming voor systeemaudio-opname. Bovenaan staat het hoofdvolume van je geluidsapparaat; de lijst toont alle open apps die geluid kunnen maken, ook als ze even stil zijn.
- **Bakje** (was de losse app Bakje, zoals Dropover): staat in `bakje.swift` (de class `Bakje`, met eigen kleuren in `Bak` en `BakjePanel`); `build.sh` compileert `main.swift` en `bakje.swift` samen. Geen eigen icoon: het icoon van Steve neemt bestanden aan en toont tijdens het slepen het bakje-icoon (`Bak.menuBarIcon(active:)`, daarna `icoon()`), en de bakje-regels staan in het menu van Steve (`addItems(to:)`). Aan zet de notch-zone en de schud-monitor neer, uit haalt alles weg (opgeslagen bakjes blijven in `shelves`). Bij de eerste start neemt Steve `shelves`, `recent`, `sort` en `listView` over uit de defaults van `nl.rmd.bakje` en sluit de oude app; wie Bakje nooit had, krijgt hem uit (vlag `bakjeOvergezet`). Bestanden op Steve.app slepen opent een bakje (`CFBundleDocumentTypes`). Quick Look loopt via de AppDelegate, die het doorgeeft aan Bakje. De selftest van Bakje staat in `bakjeSelftest()`.
- **Contrast** (was Pika): klik op Voorgrond of Achtergrond om die kleur te bewerken, met de contrastverhouding en WCAG AA/AAA voor normale en grote tekst.

Elk hulpje staat los aan of uit in het menu.

## Kleurnamen

`colornames.csv` zijn de ongeveer 5.000 "goede" namen uit [color-names](https://github.com/meodai/color-names) van David Aerne (MIT, zie `colornames-LICENSE`). Steve kiest de naam die het dichtst bij je kleur ligt.

## Delen met anderen

- Nieuwe gebruikers krijgen de functies voor developers (Op afstand werken, Devservers, Git overzicht, Claude sessies) en Apple Muziek blokkeren uit; aanzetten kan in Instellingen.
- Git overzicht kijkt standaard in `~/Documents/Projecten` en `~/Documents/RMD Innovations` als die bestaan; met de mapknop kies je zelf mappen (opgeslagen als `gitMappen`).
- Updates: Steve kijkt bij het opstarten en elke 6 uur naar de nieuwste release op `github.com/Remy2072/steve`. Met "Zoek naar updates…" onder Instellingen kijkt Steve meteen. Is er een nieuwere versie, dan vraagt een venster "Steve … is uit" met Bijwerken en Later (bij het automatisch zoeken één keer per versie zolang Steve draait). Steve haalt dan de dmg op, controleert dat de app erin met het Developer ID van team PY62MX2LJW is ondertekend en nieuwer is, vervangt zichzelf en herstart. Lukt dat niet, dan opent hij de dmg-link in de browser.
- Nieuwe versie uitbrengen: verhoog `VERSIE` in `build.sh`, draai `./build.sh --dmg` en zet `Steve.dmg` (vaste naam, zonder versie) bij een release met tag `v<versie>` op GitHub; de menuregel en de README linken naar `releases/latest/download/Steve.dmg`. De repo moet openbaar zijn, anders ziet Steve de release niet.
- Ondertekenen: `build.sh` tekent met "Developer ID Application: GGDEV B.V. (PY62MX2LJW)" (team van Guus) als dat certificaat in de sleutelhanger staat, anders lokaal. `--dmg` notariseert met het sleutelhangerprofiel `steve`, eenmalig aangemaakt met `xcrun notarytool store-credentials steve --apple-id <Apple ID> --team-id PY62MX2LJW` en een app-specifiek wachtwoord.
