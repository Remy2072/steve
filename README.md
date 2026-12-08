# Steve

Eén menubalk-app met kleine hulpjes die losse apps vervangen.

Vernoemd naar Steve uit Minecraft en Steve Jobs: allebei alleskunners, net als deze app.

## Bouwen

```sh
./build.sh            # bouwt naar build.noindex/Steve.app en draait de selftest
./build.sh --install  # zet hem in /Applications en start hem opnieuw
```

Nodig: de Swift-compiler (Xcode Command Line Tools). De Suisse Intl-font wordt bij het bouwen uit `~/Documents/Projecten/Servers/mijn-omelette/static/fonts` (of de Omelette-site in de Hugo-map) gehaald, net als bij Bakje. Zonder die font gebruikt Steve het systeemlettertype.

`icon.swift` tekent het app-icoon; verwijder `AppIcon.icns` en bouw opnieuw om het te vernieuwen.

## Wat het kan

Onderaan het menu zet je in **Instellingen** functies aan of uit: wat uit staat verdwijnt uit het menu en doet niets meer (ook de sneltoets ⌃⌘C, opmaak weghalen en Apple Muziek blokkeren); opgeslagen als `uit` in de defaults. **Uitleg** opent een venster met alle functies en een korte omschrijving (`UitlegPanel` in `main.swift`; nieuwe functie = daar ook een regel bij).

- **Opmaak weghalen bij kopiëren** (was Pure Paste): opgemaakte tekst op het klembord wordt platte tekst. Wachtwoorden en bestanden blijven ongemoeid.
- **Apple Muziek blokkeren** (was noTunes en SpotifyPlay): opent de Muziek-app vanzelf, bijvoorbeeld door de play-toets, dan sluit Steve hem en laat het Spotify afspelen. Vraagt één keer toestemming om Spotify te besturen.
- **Kleuren** (was ColorSlurp en Pika): ⌃⌘C kiest een kleur van je scherm en kopieert hem. Het Kleurenvenster heeft schuifjes in RGB, HSL of HSB, een HEX-veld en je laatste 12 kleuren in blokjes.
- **Internetsnelheid testen** (was Speediness): draait het ingebouwde `networkQuality` van macOS.

- **Wakker houden** (was Amphetamine): houdt je Mac en scherm wakker, en ook dichtgeklapt zonder monitor. Stopt vanzelf op batterij bij 10% of minder, en als Steve stopt. Het icoon in de menubalk is gevuld zolang het aanstaat. Na opnieuw opstarten staat het uit.
- **Op afstand werken** (was de skill jarvis): zet Wakker houden aan en opent de Claude-app en Tailscale, zodat je dichtgeklapt vanaf je telefoon verder kunt (Claude-app → Code → Apparaten). Waarschuwt als je op accu zit. Uitzetten stopt Wakker houden, de devservers en Tailscale (incl. de preview via `tailscale serve`). Zet je Wakker houden zelf uit, dan gaat dit ook uit.
- **Apps verwijderen** (was AppCleaner): sleep één of meer apps in het venster of kies ze. Je kunt later apps toevoegen; Lijst leegmaken en het kruisje per app halen alleen uit de lijst. Steve zoekt de bijbehorende bestanden in je eigen Bibliotheek (op bundle-id en appnaam) en verplaatst wat aangevinkt is naar de prullenbak. Apps van Apple blijven staan. `/Library` buiten je thuismap wordt niet doorzocht.
- **Devservers**: toont welke Hugo-, Node-, Python- en andere devservers luisteren, met poort en projectmap. Openen in de browser of stoppen met één klik.
- **Git overzicht**: kijkt in `~/Documents/Projecten` en `~/Documents/RMD Innovations` (tot 5 mappen diep, zonder `node_modules` en `Archive`) welke repo's wijzigingen hebben die nog niet gecommit zijn, commits die nog niet gepusht zijn, of geen remote. Haalt op de achtergrond GitHub op (`git fetch`, hooguit eens per 5 minuten, of meteen met de ververs-knop) en laat zien wat er "achter" loopt; de pijl omlaag doet `git pull --ff-only`. Per project een knop naar VS Code.
- **Claude sessies**: welke Claude Code-processen er draaien (VS Code, Claude-app of Terminal), met de titel van de sessie (eigen naam gaat voor de automatische), de map, hoe lang al en hoeveel cpu, plus een stopknop (SIGTERM).
- **Toetsenbord schoonmaken** (was KeyboardCleanTool): blokkeert alle toetsen, ook volume en helderheid, tot je met de muis op Klaar klikt. Vraagt één keer toegang tot Toegankelijkheid. De aan/uit-knop en Touch ID blijven werken.
- **Volume per app** (zoals de volumemixer van Windows): elke app die geluid maakt krijgt een schuif en een dempknop. Steve onthoudt het volume per app en zet het terug zodra die app weer speelt. Alleen apps die niet op 100% staan worden omgeleid, via de audiotaps van macOS zelf (geen extra driver); de aan/uit-knop in het venster zet alles terug. Vraagt één keer toestemming voor systeemaudio-opname. Bovenaan staat het hoofdvolume van je geluidsapparaat; de lijst toont alle open apps die geluid kunnen maken, ook als ze even stil zijn.
- **Contrast** (was Pika): klik op Voorgrond of Achtergrond om die kleur te bewerken, met de contrastverhouding en WCAG AA/AAA voor normale en grote tekst.

Elk hulpje staat los aan of uit in het menu.

## Kleurnamen

`colornames.csv` zijn de ongeveer 5.000 "goede" namen uit [color-names](https://github.com/meodai/color-names) van David Aerne (MIT, zie `colornames-LICENSE`). Steve kiest de naam die het dichtst bij je kleur ligt.

## Delen met anderen

- Nieuwe gebruikers krijgen de functies voor developers (Op afstand werken, Devservers, Git overzicht, Claude sessies) en Apple Muziek blokkeren uit; aanzetten kan in Instellingen.
- Git overzicht kijkt standaard in `~/Documents/Projecten` en `~/Documents/RMD Innovations` als die bestaan; met de mapknop kies je zelf mappen (opgeslagen als `gitMappen`).
- Updates: Steve kijkt bij het opstarten en elke 6 uur naar de nieuwste release op `github.com/Remy2072/steve`. Is die nieuwer dan de eigen versie, dan staat bovenaan het menu "Nieuwe versie … downloaden".
- Nieuwe versie uitbrengen: verhoog `VERSIE` in `build.sh`, draai `./build.sh --zip` en zet de zip bij een release met tag `v<versie>` op GitHub. De repo moet openbaar zijn, anders ziet Steve de release niet.
- Nog niet geregeld: ondertekenen met een Apple Developer ID en notarisatie. Zonder dat blokkeert macOS de app op andere Macs.
