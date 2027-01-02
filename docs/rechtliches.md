# Rechtstexte der iOS-App

Grundlage sind Jans Dokumente „Firlus EMS“, Entwurf 0.9 vom 23.12.2026. Interne Hinweise und Platzhalter sind entfernt.

| Datei | Quelle |
|---|---|
| `Legal/nutzungsbedingungen.md` | 01 Lizenzbedingungen, auf App und Demo gekürzt (nichts zu Kauf und Lizenz des EMS) |
| `Legal/datenschutz.md` | 03 App-Datenschutz, auf die iOS-App gekürzt und gegen den Code geprüft |
| `Legal/sicherheit.md` | 04 Sicherheits- und Betriebshinweise, ohne internen Abschnitt 8 |
| `Legal/impressum.md` | Android-App, Name „Jan Firlus“ nach Jans Vorgabe vom 24.12.2026 |
| `Legal/lizenzen.md`, `Legal/support.md` | für die App geschrieben |

02 Servicevertrag und 05 Widerruf gehören nicht in die App: Sie sind vor Vertragsschluss per E-Mail oder PDF zu übergeben,
und die App enthält keine Käufe.

Jan hat alle Texte am 23.12.2026 freigegeben. Die Speicherdauer in `datenschutz.md` Abschnitt 8 folgt Jans Vorgabe vom
24.12.2026: EMS-Daten bestimmt der Betreiber, Demo-Server und Website höchstens 30 Tage.

Die KI-Texte (`datenschutz.md` Abschnitte 3, 4 und 9, gemeinsamer Wortlaut in `ki-anbieter.md`) hat Jan am 24.12.2026
freigegeben.

Den Absatz „Apple Watch“ in `datenschutz.md` Abschnitt 3 (und „Apple Watch“ in Abschnitt 1) hat Jan am 25.12.2026
freigegeben. Vorlage ist der freigegebene Absatz zur Wear-OS-Uhr in der Android-App.

Die Kürzung in `datenschutz.md` Abschnitt 4 „Geräte und Sprache“ (ohne „die vorzulesende Antwort“) hat Jan am 01.01.2027
freigegeben. Seit EMS v0.28.0 liest ein Wanddisplay ohne Home Assistant keine Antworten mehr vor.

Den Teil „Widgets“ in `datenschutz.md` Abschnitt 3 hat Jan am 01.01.2027 freigegeben. Der Wortlaut stammt von ihm und ist gegen
den Code geprüft.

Die Texte beschränken sich auf App, Demo, Support und Website (Jan, 24.12.2026). Kauf, Lizenz, Lizenzserver und
Vertragsdaten (bis ein Jahr nach Vertragsende, gesetzliche Aufbewahrungsfristen gehen vor) gehören in die Unterlagen zum EMS.

## Vor der Veröffentlichung offen

- Demo-Server so einrichten, wie es in `datenschutz.md` Abschnitt 5 steht: netcup Nürnberg, nur technische Zugriffslogs,
  Löschung nach höchstens 30 Tagen. Die Gerätebezeichnung aus der Anmeldung speichert er nicht (ems-stack PR 200).
- Die 30 Tage gelten laut Abschnitt 8 für Demo-Server und Website.
- `datenschutz.md` kündigt an, dass Käufer des EMS gesondert über Vertragsdaten und Lizenzserver informiert werden. Einen
  solchen Text gibt es noch nicht. Er muss vor dem ersten EMS-Verkauf fertig sein.
- „Energiedaten aus Kundenanlagen speichern wir nicht“ stimmt heute: Das Firmen-Monitoring ist nur geplant
  (Jan, 24.12.2026). Vor dessen Start den Satz anpassen.
- Öffentliche Datenschutz-URL, danach `LegalDoc.webURL` ergänzen.
- App Store Connect → App-Datenschutz ausfüllen, siehe unten.

- KI-Assistent in der App: ab Werk nicht enthalten (`EMS_AI_ASSISTANT: "NO"` in `project.yml`). Erst einschalten, wenn die
  rechtlichen Fragen und Apples Vorgaben zur Weitergabe an KI-Anbieter geklärt sind (Jan, 24.12.2026). Dann neu einreichen und
  die Funktion in den Prüfhinweisen beschreiben. Der Schalter wirkt nur beim Bauen, weil Apple versteckte oder ruhende
  Funktionen in der App untersagt.
- KI-Zustimmung: `datenschutz.md` Abschnitte 3, 4 und 9 beschreiben Speicherung, Widerruf und Sperre im EMS. Das stimmt
  erst mit der EMS-Version, die `/api/v1/assistant/consent` mitbringt; vorher bleibt der Assistent in der App gesperrt.
- „Übermittelt keine weiteren Daten“ nach dem Widerruf stimmt auch für laufende Anfragen erst mit ems-stack PR 207.
- KI-Anbieter: Bedingungen und gemeinsamer Wortlaut für alle Apps stehen in `ki-anbieter.md`; rechtliche Prüfung steht aus.

## Datenschutzangaben für Apple

Muss mit `Resources/PrivacyInfo.xcprivacy` übereinstimmen. Stand 01.01.2027, App ohne KI-Assistent. Die Widgets ändern nichts:
Sie fragen nur das eigene EMS oder die Demo ab, in der Demo mit denselben Protokolldaten wie die App.

Apple meint mit „erheben“, dass Webservice Firlus oder ein Partner Daten länger behalten kann, als die Anfrage dauert
([App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)). Das trifft nur auf das
Zugriffsprotokoll der Demo zu (Zeitpunkt, IP-Adresse, Methode, Pfad, Statuscode; 14 Tage, `ems-stack` `demo/access_log.py`).
IP-Adressen ordnet Apple nach ihrer Verwendung ein. Hier dienen sie der Abwehr von Missbrauch, nicht der Ortung.

| Frage | Antwort |
|---|---|
| Werden Daten erhoben? | Ja |
| Datentypen | Kennungen → Geräte-ID (IP-Adresse); Diagnose → Andere Diagnosedaten (Pfad, Statuscode, Zeitpunkt) |
| Zweck, für beide | App-Funktionalität |
| Mit der Identität verknüpft? | Ja, für beide: IP-Adressen sind personenbezogene Daten |
| Tracking? | Nein, für beide |

Nicht anzugeben:

- Daten im eigenen EMS (Anmeldung, Energie, Fahrzeuge): Webservice Firlus hat darauf keinen Zugriff.
- Gerätebezeichnung in der Demo: wird übertragen, aber nicht gespeichert.
- Support: Die App öffnet nur einen E-Mail-Entwurf, gesendet wird im Mailprogramm des Nutzers.

Neu prüfen, sobald der KI-Assistent, der Relay-Server oder ein Firmen-Monitoring dazukommt oder der Demo-Server mehr speichert.

## Später

Der Relay-Server hat noch keine Nutzer und kommt als eigenes Fernzugriffspaket (Jan, 23.12.2026). Deshalb steht er in keinem
Text der App. Vor dem Start Datenschutz und Bedingungen dafür ergänzen, auch für Fragen und Antworten
des KI-Assistenten (siehe `ki-anbieter.md`).

## Datenflüsse laut Code

| Daten | Wohin / wo | Zweck | Ende | Code |
|---|---|---|---|---|
| Server, Benutzername, Rolle | UserDefaults | Verbindung, Vorausfüllen | Rolle beim Abmelden, Rest beim Löschen der App | `SessionStore.swift`, `DemoAccess.swift` |
| Refresh-Token | Schlüsselbund, nur dieses Gerät | angemeldet bleiben | Abmelden; kann das Löschen der App überdauern | `SessionStore.swift` |
| Access-Token, Chat | Arbeitsspeicher | Sitzung, Assistent | App-Ende oder Abmelden | `EmsApi.swift`, `EMSApp.swift` |
| Export PDF/CSV | temporärer Ordner | Teilen | nächster Export oder iOS | `BillingView.swift` |
| Seitenleiste auf/zu | Szenenzustand von iOS | Oberfläche | iOS | `EMSApp.swift` |
| Benutzername, Passwort, 2FA-Code, Gerätebezeichnung | EMS des Nutzers oder Demo | Anmeldung | EMS-Betreiber | `LoginView.swift` |
| Fragen an den Assistenten | EMS, nach Zustimmung von dort KI-Anbieter | Antwort | Gespräch im EMS 1 h nach letzter Nutzung oder bei Widerruf | `AssistantChat.swift` |
| Zustimmung zum KI-Assistenten (Benutzer, Anbieter, Textversion, Zeitpunkt) | EMS | Nachweis, Sperre | EMS-Betreiber | `AssistantConsentApi.swift` |
| Anmeldung der Uhr (Server, Benutzername, Rolle, eigener Token) | per WatchConnectivity an die Uhr, dort Schlüsselbund | Uhren-App | Abmelden der Uhr unter „Angemeldete Geräte“ | `WatchSession.swift`, `WatchCard.swift` |
| Letzte Energie- und Fahrzeugwerte der Uhr | Schlüsselbund der Uhr | sofortige Anzeige, Komplikation | nächster Abruf oder Abmelden | `WatchData.swift` |
| Anmeldung für die Widgets (Server, Benutzername, Rolle, Refresh-Token der App) | Schlüsselbund, nur dieses Gerät | Abruf durch die Widgets | Abmelden; kann das Löschen der App überdauern | `PhoneWidgets.swift` |
| Letzte Werte der Widgets (Energie, Fahrzeuge, Strompreise, Tagesbilanz mit Kosten) | Schlüsselbund, nur dieses Gerät | sofortige Anzeige | nächster Abruf oder Abmelden | `WidgetData.swift` |
| Ladestand und Ladegrenzen, Mindestladestand, Auswahl der Energieberichte | EMS | Laden, Hinweise | EMS-Betreiber | `ChargeSession.swift`, `Vehicles.swift`, `EnergyReports.swift` |
| Adresse mit Anmeldecode des Fahrzeugherstellers (Anmeldung auf dessen Seite) | EMS, in der App nur im Arbeitsspeicher | Ladestand abrufen | nach dem Absenden | `VehiclesView.swift` |
| App-, iOS-Version, Modell | E-Mail-Entwurf des Nutzers | Support | nach Bearbeitung | `LegalView.swift` |

Berechtigung: nur lokales Netzwerk. NFC ist noch nicht eingebaut. Keine Bibliotheken Dritter, keine Analyse.
