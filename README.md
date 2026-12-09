# Steve

![Steve, één menubalk-app met kleine hulpjes die losse apps vervangen](docs/hero.png)

Eén menubalk-app met kleine hulpjes die losse apps vervangen. Elk hulpje staat los aan of uit.

Vernoemd naar Steve uit Minecraft en Steve Jobs: allebei alleskunners, net als deze app.

**[Download Steve](https://github.com/Remy2072/steve/releases)** · macOS 15 of nieuwer · Apple silicon

## Wat Steve kan

### Wakker houden en op afstand werken

![De drie iconen in de menubalk: uit, wakker houden en op afstand werken](docs/wakker.png)

Wakker houden houdt je Mac en scherm wakker, ook dichtgeklapt. Op afstand werken opent daar de Claude-app en Tailscale bij, zodat je vanaf je telefoon verder kunt. Aan het icoon in de menubalk zie je wat aanstaat.

### Devservers en Claude sessies

![De vensters Devservers en Claude sessies](docs/devservers.png)

Zie welke lokale servers en Claude Code-sessies er draaien, in welk project en hoe lang al. Openen in de browser of stoppen kan met één klik.

### Git overzicht

![Het venster Git overzicht met vijf projecten](docs/git.png)

Projecten met werk dat nog niet gecommit of gepusht is, of die achterlopen op GitHub. Bijwerken en openen in VS Code kan vanuit het venster.

### Kleur kiezen

![Het Kleurenvenster met schuifjes en met contrast](docs/kleur.png)

Met ⌃⌘C pak je een kleur van je scherm; hij staat meteen op je klembord. Het Kleurenvenster toont de waarde in HEX, RGB, HSL of HSB, het contrast volgens WCAG en je laatste kleuren.

### Internetsnelheid testen

![Het venster Internetsnelheid met download, upload en geschiedenis](docs/snelheid.png)

Meet download, upload en ping. Steve bewaart je laatste tien metingen, met de naam van het wifinetwerk erbij.

### Volume per app

![Het venster Volume per app met een schuif per app](docs/volume.png)

Elke app die geluid maakt krijgt een eigen schuif en dempknop, met het hoofdvolume erboven. Steve onthoudt het volume per app.

### Toetsenbord schoonmaken en apps verwijderen

![De vensters Toetsenbord schoonmaken en Apps verwijderen](docs/opruimen.png)

Toetsenbord schoonmaken zet alle toetsen uit tot je op Klaar klikt. Apps verwijderen zoekt de restjes van een app in je Bibliotheek en zet alles wat aangevinkt is in de prullenmand.

### Instellingen

![Het venster Instellingen in licht en donker](docs/instellingen.png)

Kies Systeem, Licht of Donker en zet per functie aan of uit wat je gebruikt. Wat uit staat verdwijnt uit het menu en doet niets meer.

### En verder

- **Opmaak weghalen bij kopiëren**: gekopieerde tekst plak je zonder opmaak.
- **Apple Muziek blokkeren**: opent de Muziek-app vanzelf, dan sluit Steve hem en speelt Spotify.
- **Uitleg**: een venster met alle functies en een korte omschrijving.

## Installeren

Steve werkt op macOS 15 of nieuwer, op een Mac met Apple silicon.

1. Download `Steve-<versie>.dmg` bij [Releases](https://github.com/Remy2072/steve/releases).
2. Open de dmg en sleep Steve naar Apps.
3. Open Steve. De eerste keer houdt macOS de app tegen, omdat hij niet door Apple is gecontroleerd. Ga naar Systeeminstellingen → Privacy en beveiliging, scrol naar beneden en klik bij Steve op "Open toch".

Steve staat daarna in je menubalk. Steve kijkt zelf of er een nieuwe versie is; die staat dan bovenaan het menu.

## Voor ontwikkelaars

### Bouwen

```sh
./build.sh            # bouwt naar build.noindex/Steve.app en draait de selftest
./build.sh --install  # zet hem in /Applications en start hem opnieuw
```

Nodig: de Swift-compiler (Xcode Command Line Tools). Steve draait op macOS 15 of nieuwer, op Apple silicon. De Suisse Intl-font wordt bij het bouwen uit `~/Documents/Projecten/Servers/mijn-omelette/static/fonts` (of de Omelette-site in de Hugo-map) gehaald, net als bij Bakje. Zonder die font gebruikt Steve het systeemlettertype.

Steve tekent zijn app-icoon zelf (`Steve --icon <map>.iconset`, gebruikt door `build.sh`); verwijder `AppIcon.icns` en bouw opnieuw om het te vernieuwen.

Steve volgt standaard de lichte of donkere weergave van macOS; bovenaan Instellingen (⌘,) kies je Systeem, Licht of Donker, en daaronder Open bij inloggen. De kleuren staan als paren (licht, donker) in `Brand.palet` in `main.swift`, afgeleid van de kleuren van de Omelette-site; de selftest controleert dat tekst in beide weergaven WCAG AA haalt. Lime knoppen en de sleepzone blijven in donker licht met zwarte tekst (`OpLime`).

### Hoe de functies werken

Onderaan het menu zet je in **Instellingen** functies aan of uit: wat uit staat verdwijnt uit het menu en doet niets meer (ook de sneltoets ⌃⌘C, opmaak weghalen en Apple Muziek blokkeren); opgeslagen als `uit` in de defaults. De schakelaar **Alles** bovenaan zet alle functies in één keer aan of uit; hij staat aan zolang er niets uit staat. **Uitleg** opent een venster met alle functies en een korte omschrijving (`UitlegPanel` in `main.swift`; nieuwe functie = daar ook een regel bij).

- **Opmaak weghalen bij kopiëren** (was Pure Paste): opgemaakte tekst op het klembord wordt platte tekst. Wachtwoorden, bestanden, gekopieerde afbeeldingen en het klembord van je iPhone (Universal Clipboard) blijven ongemoeid.
- **Apple Muziek blokkeren** (was noTunes en SpotifyPlay): opent de Muziek-app vanzelf, bijvoorbeeld door de play-toets, dan sluit Steve hem en laat het Spotify afspelen. Vraagt één keer toestemming om Spotify te besturen.
- **Kleuren** (was ColorSlurp en Pika): ⌃⌘C kiest een kleur van je scherm en kopieert hem. Het Kleurenvenster heeft schuifjes in RGB, HSL of HSB, een HEX-veld en je laatste 12 kleuren in blokjes.
- **Internetsnelheid testen** (was Speediness): draait het ingebouwde `networkQuality` van macOS.

- **Wakker houden** (was Amphetamine): houdt je Mac en scherm wakker, en ook dichtgeklapt zonder monitor. Stopt vanzelf op batterij bij 10% of minder, en als Steve stopt (ook via `pkill`). Na een crash zet Steve bij het starten het slapen bij dichtklappen weer aan. Het icoon in de menubalk is gevuld zolang het aanstaat. Na opnieuw opstarten staat het uit.
- **Op afstand werken** (was de skill jarvis): zet Wakker houden aan en opent de Claude-app en Tailscale, zodat je dichtgeklapt vanaf je telefoon verder kunt (Claude-app → Code → Apparaten). Waarschuwt als je op accu zit. Uitzetten stopt alleen wat Steve erbij aanzette: Wakker houden als dat nog niet aanstond, devservers die er bij het aanzetten nog niet waren, en Tailscale (incl. de preview via `tailscale serve`) als Steve het opende. Werkt met Tailscale van de website en uit de App Store. Zet je Wakker houden zelf uit, dan gaat dit ook uit. Zolang het aanstaat heeft het icoon in de menubalk stekelhaar. Dichtgeklapt op accu laat macOS de Mac toch slapen; daarom vraagt Steve de eerste keer om je wachtwoord en zet het `/etc/sudoers.d/steve-wakker` neer, waarmee Steve alleen `pmset -a disablesleep 0/1` zonder wachtwoord mag draaien. Wakker houden zet dat aan, uitzetten (ook bij stoppen, starten of accu op 10%) zet het terug. Herstart Steve door een update of herinstallatie terwijl dit aanstaat, dan gaat het na de herstart weer aan.
- **Apps verwijderen** (was AppCleaner): sleep één of meer apps in het venster of kies ze. Je kunt later apps toevoegen; Lijst leegmaken en het kruisje per app halen alleen uit de lijst. Steve zoekt de bijbehorende bestanden in je eigen Bibliotheek (op bundle-id en appnaam) en verplaatst wat aangevinkt is naar de prullenmand. Apps van Apple blijven staan, en bestanden van andere geïnstalleerde apps met een gelijkende bundle-id (zoals Chrome Canary bij Chrome) ook. Staat dezelfde app ook ergens anders (bijvoorbeeld een oude kopie uit Downloads naast die in `/Applications`), dan staan de restjes standaard uit. `/Library` buiten je thuismap wordt niet doorzocht.
- **Devservers**: toont welke Hugo-, Node-, Python- en andere devservers luisteren, met poort en projectmap. Openen in de browser of stoppen met één klik.
- **Git overzicht**: kijkt in `~/Documents/Projecten` en `~/Documents/RMD Innovations` (tot 5 mappen diep, zonder `node_modules` en `Archive`) welke repo's wijzigingen hebben die nog niet gecommit zijn, commits die nog niet gepusht zijn, of geen remote. Haalt op de achtergrond GitHub op (`git fetch`, hooguit eens per 5 minuten, of meteen met de ververs-knop) en laat zien wat er "achter" loopt; de pijl omlaag doet `git pull --ff-only`. Per project een knop naar VS Code.
- **Claude sessies**: welke Claude Code-processen er draaien (VS Code, Claude-app of Terminal), met de titel van de sessie (eigen naam gaat voor de automatische), de map, hoe lang al en hoeveel cpu, plus een stopknop (SIGTERM).
- **Toetsenbord schoonmaken** (was KeyboardCleanTool): blokkeert alle toetsen, ook volume en helderheid, tot je met de muis op Klaar klikt. Stopt vanzelf na 5 minuten, als je scherm gaat slapen of als je het uitzet in Instellingen. Vraagt één keer toegang tot Toegankelijkheid. De aan/uit-knop en Touch ID blijven werken.
- **Volume per app** (zoals de volumemixer van Windows): elke app die geluid maakt krijgt een schuif en een dempknop. Steve onthoudt het volume per app en zet het terug zodra die app weer speelt. Alleen apps die zachter of gedempt staan en geluid maken (of dat de laatste 30 seconden deden) worden omgeleid, zodat je Mac gewoon kan slapen; van een kort geluidje van een gedempte app kan het begin nog doorkomen. Dat omleiden gaat via de audiotaps van macOS zelf (geen extra driver); de aan/uit-knop in het venster zet alles terug. Vraagt één keer toestemming voor systeemaudio-opname. Bovenaan staat het hoofdvolume van je geluidsapparaat; de lijst toont alle open apps die geluid kunnen maken, ook als ze even stil zijn.
- **Contrast** (was Pika): klik op Voorgrond of Achtergrond om die kleur te bewerken, met de contrastverhouding en WCAG AA/AAA voor normale en grote tekst.

Elk hulpje staat los aan of uit in het menu.

### Kleurnamen

`colornames.csv` zijn de ongeveer 5.000 "goede" namen uit [color-names](https://github.com/meodai/color-names) van David Aerne (MIT, zie `colornames-LICENSE`). Steve kiest de naam die het dichtst bij je kleur ligt.

### Delen met anderen

- Nieuwe gebruikers krijgen de functies voor developers (Op afstand werken, Devservers, Git overzicht, Claude sessies) en Apple Muziek blokkeren uit; aanzetten kan in Instellingen.
- Git overzicht kijkt standaard in `~/Documents/Projecten` en `~/Documents/RMD Innovations` als die bestaan; met de mapknop kies je zelf mappen (opgeslagen als `gitMappen`).
- Updates: Steve kijkt bij het opstarten en elke 6 uur naar de nieuwste release op `github.com/Remy2072/steve`. Is die nieuwer dan de eigen versie, dan staat bovenaan het menu "Nieuwe versie … downloaden".
- Nieuwe versie uitbrengen: verhoog `VERSIE` in `build.sh`, draai `./build.sh --dmg` en zet de dmg bij een release met tag `v<versie>` op GitHub. De repo moet openbaar zijn, anders ziet Steve de release niet.
- Nog niet geregeld: ondertekenen met een Apple Developer ID en notarisatie. Zonder dat blokkeert macOS de app op andere Macs.
