# EMS iOS

**Webservice Firlus** – native iOS-App (SwiftUI) für das EMS
([ems-stack](https://github.com/JanFirlus/ems-stack)), Port der
[Android-App](https://github.com/JanFirlus/ems-android). Reines Frontend auf die
REST-API des EMS (`/api/v1/...`), im LAN oder über einen Reverse-Proxy.

## Stand

| Phase | Inhalt | Stand |
|---|---|---|
| 1 | Projekt (XcodeGen), CI auf macOS, Theme, App-Icon | ✓ |
| 2 | Datenschicht: Modelle, API-Client mit Token-Refresh, Schlüsselbund, Logik aus `data/` + Tests | ✓ |
| 3 | Login, 2FA, Demo, Übersicht mit Energiefluss/Sankey | ✓ |
| 4 | Laden (Ladepunkte, Freigabe, Abfahrten) | ✓ |
| 5 | Geräte/Stromkreise, Heizung, Abrechnung, Assistent, Hilfe, Konto | ✓ (inkl. §14a, Günstige Zeiten, PDF/CSV-Export) |
| 6 | iPad und Querformat (0.2.0), Demo ohne Passwort | ✓ |
| 7 | Apple Watch: App und Komplikation | vorbereitet, noch nicht in TestFlight |
| 8 | Widgets für Home- und Sperrbildschirm | vorbereitet, noch nicht in TestFlight |
| 9 | NFC-Freigabe, Feinschliff | offen |

## Aufbau

- `EMSCore/` – Swift Package ohne UI: Modelle, `EmsApi`, Logik. Testbar mit `swift test`.
  - `Models/Models.generated.swift` wird aus den Kotlin-Modellen erzeugt:
    `python3 tools/gen_models.py ../ems-android` (gleiche JSON-Regeln wie kotlinx.serialization:
    snake_case, fehlende/`null`-Felder → Standardwert, unbekannte Felder ignoriert, `nil` wird nicht gesendet).
    Was Android noch nicht hat, steht in `tools/models_extra.kt`. Stand der letzten Erzeugung: Kopf von `gen_models.py`.
  - `Logic/` – 1:1-Port von `ems-android/app/src/main/java/de/firlus/ems/data/*.kt`, gleiche Texte wie App und Web.
  - `API/EmsApi.swift` – `actor`; Access-Token nur im Speicher, parallele Requests teilen sich einen Refresh,
    bei 401 einmal wiederholen, abgelehnter Refresh-Token meldet ab.
  - `API/AssistantConsentApi.swift` – Zustimmung zum KI-Assistenten, einzige Stelle mit Pfaden und Feldnamen dieser
    Schnittstelle. `Logic/AssistantChat.swift` ist der einzige Weg zum Chat und sendet nur mit gültiger Zustimmung;
    ein EMS ohne diese Schnittstelle (404) lässt den Assistenten gesperrt.
  - `API/SessionStore.swift` – Refresh-Token im Schlüsselbund (`AfterFirstUnlockThisDeviceOnly`), nie das Passwort.
- `App/` – SwiftUI-App (iOS 17+), eine App für iPhone und iPad.
  - `Adaptive.swift` – gemeinsames Layout: Karten in 1 bis 4 Spalten je nach Fensterbreite und Schriftgröße.
    Neue Karten einfach in `ScreenList` setzen, `.card(span:weight:)` und `.fullRow()` steuern die Verteilung.
  - `Navigation.swift` – Seitenleiste ab 700 pt Fensterbreite, darunter Tab-Leiste.
  - `VehiclesView.swift` – Ladestand, Anmeldung beim Hersteller, Mindestladestand. Leitet die Anmeldeseite an eine
    App-Adresse weiter (Peugeot, Citroën, DS, Opel), fängt iOS sie ab; sonst Adresse einfügen (Volvo) oder Code bestätigen (BMW).
    Anlegen und Zugangsdaten bleiben im Web-Dashboard.
  - `ReportsView.swift` – Energieberichte. Zahlen und Sätze kommen vom EMS, ohne die Schnittstelle (vor v0.28.0) fehlt die Karte.
  - `YearEndCard.swift` – Zählerstand zum Jahreswechsel auf der Übersicht, gerechnet im EMS. Bis EMS v0.28.0 fehlt die Karte.
- `Watch/` – Uhren-App (watchOS 10+), siehe unten.
- `Widgets/` – Widgets für iPhone und iPad, siehe unten.
- `Legal/` – Rechtstexte als Markdown, siehe unten.
- `project.yml` – XcodeGen; das `.xcodeproj` wird nicht eingecheckt.

## KI-Assistent

`EMS_AI_ASSISTANT` in `project.yml` legt beim Bauen fest, ob die App den KI-Assistenten enthält. Standard ist `NO`: kein Bereich
„KI“, keine Zustimmung im Konto, kein Schalter unter „Funktionen“ und keine Hilfeseite. EMS und Weboberfläche sind davon nicht
betroffen. Zum Testen `xcodebuild … EMS_AI_ASSISTANT=YES`. Die Layout-Tests prüfen beide Zustände.

## Apple Watch

Funktionen wie die Wear-OS-App: Energiewerte, Fahrzeuge, Laden freigeben, starten, stoppen und fortsetzen, Verbindungstest.
Statt der Kachel gibt es die Komplikation „EMS Energie“ für Zifferblatt und Smart-Stapel.

- `Watch/App`, `Watch/Widgets` (Komplikation), `Watch/Shared`. Texte und Abruf liegen in `EMSCore/…/Logic/WatchData.swift`.
- Anmelden: App auf der Uhr öffnen, am iPhone **Konto → Apple Watch → Verbinden**. Die Uhr bekommt eine eigene Sitzung im EMS
  (`API/WatchSession.swift`), einzeln abmeldbar unter „Angemeldete Geräte“. In der Demo teilt sie sich deren Anmeldung.
- Danach fragt die Uhr das EMS selbst ab. Den Weg (iPhone, WLAN, Mobilfunk) wählt watchOS.
- Anmeldung und letzter Stand liegen im Schlüsselbund der Uhr, in einer Gruppe mit der Komplikation. Eine App-Gruppe braucht es nicht.
- Die Komplikation fragt alle 15 Minuten nach neuen Werten, wann genau entscheidet watchOS.

Bauen mit `xcodegen generate --spec project.watch.yml`. Vorerst nur vorbereitet (Jan, 24.12.2026): `project.yml` und damit
Codemagic bauen weiter die iPhone-App ohne Uhr. Für TestFlight mit Uhr, in dieser Reihenfolge:

1. Bei Apple die App-IDs `de.firlus.ems.watchkitapp` und `de.firlus.ems.watchkitapp.widgets` (keine Zusatzfunktionen nötig) und
   je ein App-Store-Profil mit dem vorhandenen Verteilungszertifikat.
2. Beide Profile in Codemagic unter **Code signing identities → iOS provisioning profiles** abrufen. `bundle_identifier: de.firlus.ems`
   in `codemagic.yaml` erfasst sie mit.
3. In `codemagic.yaml` beide `xcodegen generate` um `--spec project.watch.yml` ergänzen.
4. In App Store Connect Screenshots der Uhren-App hochladen (erst für die Veröffentlichung).

`.github/workflows/watch.yml` baut die App mit Uhr und testet die Oberfläche auf zwei Uhrengrößen. Die Anmeldung vom iPhone
an die Uhr und die Komplikation auf dem Zifferblatt sind noch auf echten Geräten zu prüfen.

## Widgets

| Widget | Inhalt | Home-Bildschirm | Sperrbildschirm |
|---|---|---|---|
| Energie | PV, Haus, Netz, Akku; mittel auch das ladende Auto | klein, mittel | rund, breit, Zeile |
| Fahrzeuge | Ladestand, Ladeleistung, Ladepunkt; mittel bis zu drei Autos | klein, mittel | rund, breit, Zeile |
| Strompreis | Preis jetzt, günstigste Stunde; mittel mit Verlauf | klein, mittel | rund, breit, Zeile |
| Heute | Autarkie, PV-Ertrag, Verbrauch, Netzbezug | klein, mittel | rund, breit |

- Widgets zeigen nur an. Ein Tipp öffnet Übersicht oder Laden, der Pfeil oben rechts fragt neue Werte ab.
- Abruf und Texte: `EMSCore/…/Logic/WidgetData.swift`, Energie und Fahrzeuge gemeinsam mit der Uhr (`WatchData.swift`).
- Die App legt ihre Anmeldung für die Widgets im Schlüsselbund ab (`App/PhoneWidgets.swift`), dort liegen auch die letzten
  Werte. Abmelden entfernt beides. Eine App-Gruppe braucht es nicht.
- Gewünscht ist ein Abruf alle 15 Minuten, wann genau entscheidet iOS. Der Strompreis wechselt auch ohne Abruf.
- Preise kommen aus `GET /api/v1/prices` (alle Anbieter), bei älteren EMS aus dem Octopus-Tarif.

Bauen mit `xcodegen generate --spec project.widgets.yml`. `project.yml` und damit Codemagic bauen vorerst ohne Widgets, weil sonst
das Signieren am fehlenden Profil scheitert. Für TestFlight:

1. Bei Apple die App-ID `de.firlus.ems.widgets` (keine Zusatzfunktionen nötig) und ein App-Store-Profil mit dem vorhandenen
   Verteilungszertifikat anlegen.
2. Das Profil in Codemagic unter **Code signing identities → iOS provisioning profiles** abrufen.
3. In `codemagic.yaml` beide `xcodegen generate` um `--spec project.widgets.yml` ergänzen. Soll auch die Uhr mit, stattdessen
   `project.watch.yml` angeben und dort unter `include` `project.yml` durch `project.widgets.yml` ersetzen.

`.github/workflows/widgets.yml` zeichnet alle Größen als Bilder und legt im Simulator ein echtes Widget auf den Home-Bildschirm.

## Bauen

Lokal (Mac mit Xcode 16):

```bash
brew install xcodegen
xcodegen generate
open EMS.xcodeproj
swift test --package-path EMSCore   # Unit-Tests der Datenschicht
```

GitHub Actions (`.github/workflows/build.yml`) testet und baut bei jedem Push auf einem macOS-Runner.

### Layout-Tests

`.github/workflows/layout.yml` öffnet bei jedem Pull Request alle Ansichten auf sechs Gerätegrößen (hoch und quer)
unter iOS 18, auf fünf unter iOS 27 (Xcode wie bei Codemagic) und auf zwei unter iOS 26,
prüft auf abgeschnittene und überlappende Texte und legt die Screenshots als Artefakt ab. Lokal:

```bash
xcodegen generate --spec project.uitests.yml
python3 tools/mock_ems.py 8099 &
xcodebuild test -project EMS.xcodeproj -scheme EMSUITests EMS_DEMO_URL="http://localhost:8099" \
  -destination 'platform=iOS Simulator,name=iPad mini (A17 Pro)'
```

### Demo-Server

Standard ist `https://ems-demo.webservice-firlus.de` („Demo ansehen“ auf der Anmeldung). Die App meldet sich dort ohne
Eingabe des Nutzers mit der festen Kennung `demo`/`demo` über `POST /api/v1/auth/app-login` an und erwartet eine Sitzung
mit Rolle `user`. Sie zeigt nur an: Bedienelemente sind ausgeblendet, schreibende Aufrufe hält `DemoAccess.swift` zurück.
Oben steht dauerhaft „Demo – nur Ansicht, keine Steuerung oder Konfigurationsänderung“.
Der Server muss Schreibzugriffe zusätzlich selbst ablehnen.

Andere Adresse wie in der Android-App über die Repo-Variablen `EMS_DEMO_URL`, `EMS_DEMO_USER`, `EMS_DEMO_PASSWORD`
(Settings → Secrets and variables → Actions → Variables). Lokal als Build-Setting in `project.yml`.

## Rechtliches

Impressum, Datenschutzerklärung, Nutzungs- und Lizenzbedingungen, Sicherheits- und Betriebshinweise,
Open-Source-Lizenzen und Support liegen in `Legal/*.md`. Die App zeigt sie unter **Konto → Rechtliches** (mit Version und
Buildnummer) und alle auch auf der Anmeldung. Quellen, Datenflüsse und offene Punkte: `docs/rechtliches.md`. `\` am Zeilenende = Zeilenumbruch. Keine Tabellen
verwenden, sie passen nicht auf schmale iPhones.

- Impressum: Änderungen auch in `ems-android/app/src/main/assets/legal/impressum.md` und in `Provider`
  (`App/LegalView.swift`) nachziehen.
- Ändert sich, welche Daten die App verarbeitet (neue Berechtigung wie NFC, neuer Dienst), `datenschutz.md` mitziehen.
- Kommt ein Swift-Paket oder anderer fremder Code dazu, `lizenzen.md` mit Lizenztext ergänzen.

## Hinweise

- `NSAllowsArbitraryLoads` ist an, weil das EMS im Heimnetz meist per `http://` auf einer IP läuft.
  Unverschlüsseltes `http://` über das Internet zeigt die App beim Login als Warnung (wie Android).
- Für TestFlight/App Store und das NFC-Entitlement wird ein Apple-Developer-Account gebraucht.
