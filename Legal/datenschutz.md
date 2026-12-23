Stand: 23. Dezember 2026

## Kurz gesagt

- Die App ist nur eine Bedienoberfläche für **dein eigenes EMS**. Sie spricht ausschließlich mit der Server-Adresse, die du beim Anmelden einträgst, oder mit unserer Demo, wenn du sie öffnest.
- Wir als Anbieter der App bekommen dabei keine Daten von dir. Es gibt keine Werbung, keine eigenen Analyse- oder Tracking-Dienste und kein Nutzerkonto bei uns.
- Ausnahmen, bei denen Daten zu uns kommen: die **Demo**, der **Fernzugriff über unseren Relay-Server** und eine **Support-Anfrage**, jeweils nur wenn du sie nutzt (siehe unten).

## Verantwortlicher

Verantwortlich für die Datenverarbeitung durch die App und für Demo- und Relay-Server ist:

**Webservice Firlus**\
Jan Firlus\
Fricken Garten 22\
38539 Müden (Aller)\
E-Mail: info@webservice-firlus.de

Für die Daten auf deinem EMS (Messwerte, Geräte, Nutzerkonten, Ladevorgänge) ist verantwortlich, wer das EMS betreibt, in der Regel du selbst bzw. dein Haushalt. Das EMS läuft bei dir zu Hause, wir haben darauf keinen Zugriff.

## Was die App auf dem Gerät speichert

- **Server-Adresse, Benutzername und Rolle:** für die Verbindung und zum Vorausfüllen beim nächsten Anmelden.
- **Anmelde-Token (Refresh-Token):** damit du angemeldet bleibst, ohne dass das Passwort gespeichert wird.
- **Exportierte Abrechnungen (PDF/CSV):** nur die zuletzt geteilte Datei, im temporären Ordner der App.
- **Zustand der Oberfläche:** zum Beispiel, ob die Seitenleiste ausgeklappt ist.

Das **Passwort speichert die App nicht**. Bietet iOS an, es in deinem Passwort-Manager zu sichern, entscheidest du das selbst. Der Anmelde-Token liegt im Schlüsselbund von iOS, wird nicht über iCloud synchronisiert und lässt sich nicht auf ein anderes Gerät übertragen. Server-Adresse, Benutzername und Rolle können in deinem Geräte-Backup (iCloud oder Computer) enthalten sein. Chat-Verläufe mit dem KI-Assistenten liegen nur im Arbeitsspeicher und sind nach dem Beenden der App weg.

Abmelden löscht den Token vom Gerät. Melde dich ab, bevor du die App löschst: iOS kann Einträge im Schlüsselbund auch nach dem Löschen einer App behalten. Alle übrigen Daten der App entfernt iOS beim Löschen.

## Was die App an dein EMS schickt

- **Anmeldung:** Benutzername, Passwort, ggf. Zwei-Faktor-Code und die Gerätebezeichnung (Typ und Modellkennung, z. B. „iPhone (iPhone16,1)“). Die Bezeichnung steht im EMS unter „Angemeldete Apps“, damit du Geräte einzeln abmelden kannst.
- **Bedienung:** Abfragen und Schaltbefehle (z. B. Lademodus, Ladefreigabe, Geräte ein/aus).
- **KI-Assistent:** deine Fragen und eine Kennung für das laufende Gespräch.

Wohin die Verbindung geht, bestimmst du über die Server-Adresse: direkt ins Heimnetz, über VPN, über deinen eigenen Reverse-Proxy oder über unseren Relay-Server. Rechtsgrundlage ist die Erfüllung des Nutzungsvertrags über die App (Art. 6 Abs. 1 lit. b DSGVO).

## KI-Assistent

Den Assistenten gibt es nur, wenn er im EMS eingeschaltet ist. Das EMS (nicht die App) schickt deine Frage und die dafür abgerufenen Energiedaten (z. B. Gerätenamen, Leistungswerte, Preise, Prognosen) an den KI-Anbieter, den der Betreiber des EMS eingerichtet hat: Anthropic, OpenAI oder Google. Diese Anbieter sitzen in den USA. Zugangsdaten und Passwörter gibt das EMS nicht weiter. Die Einrichtung und der Vertrag mit dem KI-Anbieter liegen beim Betreiber des EMS. Wer das nicht möchte, schaltet den Assistenten im EMS aus. In der Demo gibt es den Assistenten nicht.

## Fernzugriff über unseren Relay-Server

Nutzt dein EMS den Fernzugriff über unseren Relay-Server (relay.webservice-firlus.de), läuft die Verbindung zwischen App und EMS über diesen Server. Der Relay-Server ist nur verschlüsselt per HTTPS erreichbar. Dabei werden technisch nötige Verbindungsdaten verarbeitet (IP-Adresse, Zeitpunkt, angefragte Adresse) und höchstens 90 Tage in Protokollen gespeichert, um den Dienst zu betreiben und Missbrauch abzuwehren. Wir betreiben den Server selbst auf einem gemieteten virtuellen Server bei der netcup GmbH, Daimlerstraße 25, 76185 Karlsruhe (Rechenzentrum in Nürnberg), mit der ein Vertrag zur Auftragsverarbeitung nach Art. 28 DSGVO besteht. Rechtsgrundlage ist der Vertrag über den Fernzugriff (Art. 6 Abs. 1 lit. b DSGVO) bzw. unser berechtigtes Interesse an einem sicheren Betrieb (Art. 6 Abs. 1 lit. f DSGVO).

## Demo

„Demo ansehen“ verbindet die App mit unserem öffentlichen Demo-Server, einer simulierten Anlage mit gemeinsamem Demo-Zugang nur zum Ansehen. Du gibst dafür keine Zugangsdaten ein. Dabei werden technisch nötige Verbindungsdaten verarbeitet (IP-Adresse, Zeitpunkt, Gerätebezeichnung) und höchstens 90 Tage gespeichert. Wir betreiben den Server selbst auf einem gemieteten virtuellen Server bei der netcup GmbH, Daimlerstraße 25, 76185 Karlsruhe (Rechenzentrum in Nürnberg), mit der ein Vertrag zur Auftragsverarbeitung nach Art. 28 DSGVO besteht. Rechtsgrundlage ist unser berechtigtes Interesse, die App vorführen zu können (Art. 6 Abs. 1 lit. f DSGVO).

## Support-Anfragen

Schreibst du uns oder rufst du an, verarbeiten wir deine Kontaktdaten und den Inhalt deiner Anfrage, um sie zu beantworten. „E-Mail schreiben“ unter Support und Kontakt trägt App-Version, iOS-Version und Gerätemodell in den Entwurf ein. Du siehst diese Angaben vor dem Senden und kannst sie löschen. Rechtsgrundlage ist Art. 6 Abs. 1 lit. b DSGVO bzw. unser berechtigtes Interesse, Anfragen zu beantworten (Art. 6 Abs. 1 lit. f DSGVO). Wir löschen die Anfrage, wenn sie erledigt ist und keine gesetzlichen Aufbewahrungspflichten bestehen.

## Berechtigungen

- **Lokales Netzwerk:** Verbindung zu deinem EMS im Heimnetz. iOS fragt dich beim ersten Zugriff.

Die App nutzt keinen Standort, keine Kamera, kein Mikrofon, keine Kontakte, keine Fotos und kein Tracking.

## App Store und TestFlight

Lädst du die App über den App Store oder TestFlight, verarbeitet Apple dabei Daten (z. B. Apple-Account, Gerät, Installation) in eigener Verantwortung. Es gilt die Datenschutzerklärung von Apple: [apple.com/legal/privacy](https://www.apple.com/legal/privacy/). Je nach deinen Einstellungen stellt Apple uns Absturzberichte und Nutzungsstatistiken bereit. Bei TestFlight gehören dazu auch Rückmeldungen, die du uns dort schickst.

## Deine Rechte

Du hast das Recht auf Auskunft (Art. 15 DSGVO), Berichtigung (Art. 16), Löschung (Art. 17), Einschränkung der Verarbeitung (Art. 18), Datenübertragbarkeit (Art. 20) und Widerspruch gegen Verarbeitungen auf Grundlage berechtigter Interessen (Art. 21). Wende dich dazu an die oben genannte Adresse. Für Daten auf deinem EMS wende dich an dessen Betreiber.

Du kannst dich außerdem bei einer Datenschutz-Aufsichtsbehörde beschweren (Art. 77 DSGVO), zum Beispiel bei der Behörde deines Bundeslandes.

## Änderungen

Ändert sich die App so, dass andere Daten verarbeitet werden, passen wir diese Erklärung an. Die Fassung zu deiner App-Version steht immer in der App unter Konto → Rechtliches.
