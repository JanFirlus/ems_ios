# Rechtstexte der iOS-App

Grundlage sind Jans Dokumente „Firlus EMS“, Entwurf 0.9 vom 23.12.2026. Interne Hinweise und Platzhalter sind entfernt.

| Datei | Quelle |
|---|---|
| `Legal/nutzungsbedingungen.md` | 01 Lizenzbedingungen, ohne die Relay-Sätze in § 5 |
| `Legal/datenschutz.md` | 03 App-Datenschutz, auf die iOS-App gekürzt und gegen den Code geprüft |
| `Legal/sicherheit.md` | 04 Sicherheits- und Betriebshinweise, ohne internen Abschnitt 8 |
| `Legal/impressum.md` | Android-App, Name wie in den Dokumenten |
| `Legal/lizenzen.md`, `Legal/support.md` | für die App geschrieben |

02 Servicevertrag und 05 Widerruf gehören nicht in die App: Sie sind vor Vertragsschluss per E-Mail oder PDF zu übergeben,
und die App enthält keine Käufe.

Jan hat alle Texte am 23.12.2026 freigegeben. Die Speicherdauer in `datenschutz.md` Abschnitt 8 folgt Jans Vorgabe vom
24.12.2026: EMS-Daten bestimmt der Betreiber, öffentliche Server höchstens 30 Tage, Vertragsdaten bis ein Jahr nach
Vertragsende, Lizenznachweis (Kunde, Ausstellungsdatum, Version) solange die Lizenz besteht. Die gesetzlichen Fristen (§ 147 AO, § 257 HGB) sind ergänzt, Stand Dezember 2026.

## Vor der Veröffentlichung offen

- Demo-Server so einrichten, wie es in `datenschutz.md` Abschnitt 5 steht: netcup Nürnberg, nur technische Zugriffslogs,
  Löschung nach höchstens 30 Tagen. Die Gerätebezeichnung aus der Anmeldung speichert er nicht (ems-stack PR 200).
- Die 30 Tage gelten laut Abschnitt 8 für alle öffentlichen Server, also auch für Website und später den Lizenzserver.
- Vor dem Start des Lizenzservers prüfen, ob er mehr speichert als den Lizenznachweis in Abschnitt 8 (z. B. die
  Gerätekennung aus der Aktivierung), und den Text dann ergänzen.
- Öffentliche Datenschutz-URL, danach `LegalDoc.webURL` ergänzen.
- `Resources/PrivacyInfo.xcprivacy` nennt nur den Zugriff auf UserDefaults (Grund CA92.1) und keine erhobenen Daten.
  Wegen der Demo-Protokolle vor dem Upload `NSPrivacyCollectedDataTypes` und die Angaben in App Store Connect prüfen.

## Später

Der Relay-Server hat noch keine Nutzer und kommt als eigenes Fernzugriffspaket (Jan, 23.12.2026). Deshalb steht er in keinem
Text der App. Vor dem Start Datenschutz und Bedingungen dafür ergänzen.

## Datenflüsse laut Code

| Daten | Wohin / wo | Zweck | Ende | Code |
|---|---|---|---|---|
| Server, Benutzername, Rolle | UserDefaults | Verbindung, Vorausfüllen | Rolle beim Abmelden, Rest beim Löschen der App | `SessionStore.swift`, `DemoAccess.swift` |
| Refresh-Token | Schlüsselbund, nur dieses Gerät | angemeldet bleiben | Abmelden; kann das Löschen der App überdauern | `SessionStore.swift` |
| Access-Token, Chat | Arbeitsspeicher | Sitzung, Assistent | App-Ende oder Abmelden | `EmsApi.swift`, `EMSApp.swift` |
| Export PDF/CSV | temporärer Ordner | Teilen | nächster Export oder iOS | `BillingView.swift` |
| Seitenleiste auf/zu | Szenenzustand von iOS | Oberfläche | iOS | `EMSApp.swift` |
| Benutzername, Passwort, 2FA-Code, Gerätebezeichnung | EMS des Nutzers oder Demo | Anmeldung | EMS-Betreiber | `LoginView.swift` |
| Fragen an den Assistenten | EMS, von dort KI-Anbieter | Antwort | Gespräch im EMS 1 h nach letzter Nutzung | `AssistantView.swift` |
| App-, iOS-Version, Modell | E-Mail-Entwurf des Nutzers | Support | nach Bearbeitung | `LegalView.swift` |

Berechtigung: nur lokales Netzwerk. NFC ist noch nicht eingebaut. Keine Bibliotheken Dritter, keine Analyse.
