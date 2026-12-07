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
| 3 | Login, 2FA, Demo, Übersicht mit Energiefluss/Sankey | ✓ (Günstige Zeiten folgt mit Phase 5) |
| 4 | Laden (Ladepunkte, Freigabe, Abfahrten) | ✓ (Abrechnung folgt mit Phase 5) |
| 5 | Geräte/Stromkreise, Heizung, Abrechnung, Assistent, Hilfe, Konto | teilweise: Konto, Hilfe, Assistent, Heizung ✓ |
| 6 | NFC-Freigabe, Feinschliff, TestFlight | offen |

## Aufbau

- `EMSCore/` – Swift Package ohne UI: Modelle, `EmsApi`, Logik. Testbar mit `swift test`.
  - `Models/Models.generated.swift` wird aus den Kotlin-Modellen erzeugt:
    `python3 tools/gen_models.py ../ems-android` (gleiche JSON-Regeln wie kotlinx.serialization:
    snake_case, fehlende/`null`-Felder → Standardwert, unbekannte Felder ignoriert, `nil` wird nicht gesendet).
  - `Logic/` – 1:1-Port von `ems-android/app/src/main/java/de/firlus/ems/data/*.kt`, gleiche Texte wie App und Web.
  - `API/EmsApi.swift` – `actor`; Access-Token nur im Speicher, parallele Requests teilen sich einen Refresh,
    bei 401 einmal wiederholen, abgelehnter Refresh-Token meldet ab.
  - `API/SessionStore.swift` – Refresh-Token im Schlüsselbund (`AfterFirstUnlockThisDeviceOnly`), nie das Passwort.
- `App/` – SwiftUI-App (iOS 17+).
- `project.yml` – XcodeGen; das `.xcodeproj` wird nicht eingecheckt.

## Bauen

Lokal (Mac mit Xcode 16):

```bash
brew install xcodegen
xcodegen generate
open EMS.xcodeproj
swift test --package-path EMSCore   # Unit-Tests der Datenschicht
```

GitHub Actions (`.github/workflows/build.yml`) testet und baut bei jedem Push auf einem macOS-Runner.

### Demo-Server

Wie in der Android-App über die Repo-Variablen `EMS_DEMO_URL`, `EMS_DEMO_USER`, `EMS_DEMO_PASSWORD`
(Settings → Secrets and variables → Actions → Variables). Lokal als Build-Setting in `project.yml`.

## Hinweise

- `NSAllowsArbitraryLoads` ist an, weil das EMS im Heimnetz meist per `http://` auf einer IP läuft.
  Unverschlüsseltes `http://` über das Internet zeigt die App beim Login als Warnung (wie Android).
- Für TestFlight/App Store und das NFC-Entitlement wird ein Apple-Developer-Account gebraucht.
