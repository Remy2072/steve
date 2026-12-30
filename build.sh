#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
VERSIE=2.3
APP=build.noindex/Steve.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -target arm64-apple-macos15.0 main.swift bakje.swift helderheid.swift mail.swift mailmappen.swift -o "$APP/Contents/MacOS/Steve"
cp colornames.csv colornames-LICENSE "$APP/Contents/Resources/"
FONT=$(ls ~/Documents/Projecten/Servers/mijn-omelette/static/fonts/SuisseIntl-Regular.woff2 \
  ~/Documents/Projecten/Hugo/omelette-du-fromage/static/fonts/SuisseIntl-Regular.woff2 2>/dev/null | head -1 || true)
if [[ -n "$FONT" ]]; then
  cp "$FONT" "$APP/Contents/Resources/"
else
  echo "Let op: Suisse Intl niet gevonden, Steve gebruikt het systeemlettertype"
fi
if [[ ! -f AppIcon.icns ]]; then
  TMP=$(mktemp -d)
  "$APP/Contents/MacOS/Steve" --icon "$TMP/AppIcon.iconset"
  iconutil -c icns "$TMP/AppIcon.iconset" -o AppIcon.icns
  rm -rf "$TMP"
fi
cp AppIcon.icns "$APP/Contents/Resources/"
"$APP/Contents/MacOS/Steve" --selftest || { echo "Selftest mislukt, bouw zonder -O voor de melding"; exit 1; }
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>nl</string>
  <key>CFBundleAllowMixedLocalizations</key><true/>
  <key>CFBundleExecutable</key><string>Steve</string>
  <key>CFBundleIdentifier</key><string>nl.rmd.gereedschap</string>
  <key>CFBundleName</key><string>Steve</string>
  <key>CFBundleDisplayName</key><string>Steve</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSIE</string>
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeName</key><string>Bestand of map</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSHandlerRank</key><string>None</string>
      <key>LSItemContentTypes</key><array><string>public.item</string></array>
    </dict>
  </array>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSUIElement</key><true/>
  <key>NSAppleEventsUsageDescription</key><string>Steve laat Spotify afspelen als de Muziek-app opent, en vraagt Finder om apps waarvoor je wachtwoord nodig is naar de prullenbak te zetten. Met Mail opruimen verplaatst Steve de mail die je selecteert.</string>
  <key>NSAudioCaptureUsageDescription</key><string>Steve regelt het volume per app. Daarvoor leidt Steve het geluid van die apps om en speelt het zachter of gedempt af.</string>
  <key>NSLocationUsageDescription</key><string>Steve gebruikt dit alleen om de naam van je wifinetwerk bij een snelheidstest te tonen.</string>
  <key>NSLocationWhenInUseUsageDescription</key><string>Steve gebruikt dit alleen om de naam van je wifinetwerk bij een snelheidstest te tonen.</string>
</dict>
</plist>
PLIST
DEVID="Developer ID Application: GGDEV B.V. (PY62MX2LJW)"
if security find-identity -p codesigning -v 2>/dev/null | grep -q "$DEVID"; then
  # hardened runtime blokkeert Apple Events, audio en locatie zonder deze rechten
  ENT=$(mktemp)
  cat > "$ENT" <<ENTS
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.security.automation.apple-events</key><true/>
  <key>com.apple.security.device.audio-input</key><true/>
  <key>com.apple.security.personal-information.location</key><true/>
</dict></plist>
ENTS
  codesign --force --options runtime --timestamp --entitlements "$ENT" --sign "$DEVID" "$APP"
  rm "$ENT"
else
  SIGN=-
  security find-identity -p codesigning 2>/dev/null | grep -q '"RMD Lokaal"' && SIGN="RMD Lokaal"
  codesign --force --sign "$SIGN" "$APP"
  DEVID=
fi
echo "Gebouwd: $PWD/$APP"
if [[ "${1:-}" == "--dmg" ]]; then
  DMG=$(mktemp -d)
  ditto "$APP" "$DMG/Steve.app"
  ln -s /Applications "$DMG/Applications"
  hdiutil create -quiet -volname Steve -srcfolder "$DMG" -ov -format UDZO "build.noindex/Steve.dmg"
  rm -rf "$DMG"
  if [[ -n "$DEVID" ]]; then
    codesign --sign "$DEVID" --timestamp build.noindex/Steve.dmg
    # wachtwoord staat in de sleutelhanger: xcrun notarytool store-credentials steve --apple-id ... --team-id PY62MX2LJW
    xcrun notarytool submit build.noindex/Steve.dmg --keychain-profile steve --wait
    xcrun stapler staple build.noindex/Steve.dmg
  else
    echo "Let op: niet ondertekend met Developer ID, macOS houdt deze dmg tegen op andere Macs"
  fi
  echo "Dmg: $PWD/build.noindex/Steve.dmg (zet die bij een release v$VERSIE op github.com/Remy2072/steve)"
fi
if [[ "${1:-}" == "--install" ]]; then
  pkill -x Steve || true
  for i in {1..50}; do pgrep -x Steve >/dev/null || break; sleep 0.1; done
  rm -rf /Applications/Steve.app
  ditto "$APP" /Applications/Steve.app
  open /Applications/Steve.app
  echo "Geinstalleerd: /Applications/Steve.app"
fi
