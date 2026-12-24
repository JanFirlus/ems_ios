Fassung vom 24. Dezember 2026

## 1 Verantwortlicher und Kontakt

Jan Firlus, handelnd unter Webservice Firlus\
Fricken Garten 22, 38539 Müden (Aller), Deutschland\
info@webservice-firlus.de; Telefon: +49 1523 1383872

Diese Erklärung betrifft die kostenlose Firlus EMS-Begleit-App für iPhone und iPad und die vom Anbieter tatsächlich betriebenen Zusatzangebote. Für die Verarbeitung in einem kundeneigenen EMS ist grundsätzlich der jeweilige Betreiber verantwortlich; rein persönliche oder familiäre Tätigkeiten können vom Anwendungsbereich der DSGVO ausgenommen sein. Bei betrieblichem Einsatz muss der Betreiber die Datenschutzpflichten gegenüber seinen Nutzern erfüllen. Webservice Firlus ist für eigene Verarbeitungen verantwortlich; bei weisungsgebundener Unterstützung eines Geschäftskunden kann eine Auftragsverarbeitung vorliegen.

## 2 Verbindung mit dem eigenen EMS

Die App verbindet sich mit dem vom Nutzer gewählten EMS-Server. Im regulären Eigenbetrieb werden Anmeldedaten, Geräte- und Energiedaten sowie Bedienbefehle zwischen App und diesem Server verarbeitet, nicht über einen zwingend vorgeschriebenen Anbieter-Cloud-Dienst. Die Serveradresse kann ein lokales Netzwerk oder ein vom Betreiber eingerichteter sicherer Fernzugriff sein. Die App benötigt dafür Netzwerkzugriff; bei iOS wird die Berechtigung für das lokale Netzwerk abgefragt, soweit das System sie verlangt.

Zur Anmeldung werden Benutzername, Passwort, ggf. ein Zwei-Faktor-Code und die Gerätebezeichnung (Typ und Modellkennung, z. B. „iPhone (iPhone16,1)“) verarbeitet; anschließend werden Sitzungs-Token verwendet. Der EMS-Server verarbeitet je nach Konfiguration Messwerte zu Energie, PV, Verbrauch, Netzbezug, Speichern, Fahrzeugen, Ladevorgängen, Heiz- und Gerätezuständen, Regeln und Nutzern. Solche Daten können Rückschlüsse auf Anwesenheit, Nutzung und Gewohnheiten zulassen. Je nach eingeschalteten Funktionen können Kostenstellen, Fahrerzuordnungen, Abrechnungen, Standortkoordinaten, Tarife und Fremddienst-Zugangsdaten hinzukommen.

Zweck ist die authentifizierte Anzeige, Konfiguration und Bedienung der kundeneigenen Anlage. Soweit Webservice Firlus selbst personenbezogene Daten zur Erfüllung eines Vertrags verarbeitet, ist Art. 6 Abs. 1 Buchst. b DSGVO maßgeblich; die Rechtsgrundlagen für die Verarbeitung durch den EMS-Betreiber bestimmt dieser entsprechend seinem Einsatz. Nicht alle Optionen sind für die Basisnutzung erforderlich. Ohne erforderliche Verbindungs- und Anmeldedaten ist die Produktivnutzung nicht möglich.

## 3 Speicherung auf Endgeräten

Die App speichert Serveradresse, Benutzername und Rolle, um die Verbindung wiederherzustellen, sowie Einstellungen der Oberfläche. Ein Refresh-Token sorgt dafür, dass sich Nutzer nicht bei jedem Zugriff neu anmelden müssen. Das Benutzerpasswort speichert die App nicht. Der Refresh-Token liegt im gerätegebundenen Schlüsselbund (kein iCloud-Sync, keine Übertragung auf andere Geräte). Serveradresse, Benutzername und Rolle können in einer Gerätesicherung (iCloud oder Computer) enthalten sein. Ein PDF- oder CSV-Export liegt bis zum nächsten Export oder bis zur Bereinigung durch iOS im temporären Ordner der App. Der Gesprächsverlauf mit dem KI-Assistenten liegt in der App nur im Arbeitsspeicher.

Abmelden beendet die App-Sitzung und entfernt den lokal gespeicherten Refresh-Token; Serveradresse und Benutzername können für das nächste Anmelden erhalten bleiben. Die Löschung des App-Speichers oder die Deinstallation entfernt lokale App-Dateien nach Maßgabe des Betriebssystems; iOS-Schlüsselbunddaten können eine Deinstallation überdauern. Sitzungen können im EMS widerrufen werden. Auf dem Server gespeicherte Daten bzw. selbst erstellte Exporte werden durch die App-Deinstallation nicht gelöscht. Berechtigungen und Sitzungslaufzeit richten sich nach dem EMS und der Konfiguration.

## 4 Zusätzliche Funktionen und Empfänger

Export: Bei einem angeforderten PDF- oder CSV-Export werden die betreffenden Daten zur Erstellung bzw. Weitergabe der Datei verarbeitet. Mit dem Teilen-Menü bestimmen Nutzer den Empfänger. Externe Kopien bleiben bis zur Löschung am gewählten Ziel bestehen.

Externe Integrationen: Ausschließlich soweit im eigenen EMS eingerichtet, kann dieses Daten an Gerätehersteller, Fahrzeugdienste, Energieversorger, Tarif-, Wetter- und Prognosedienste sowie weitere ausgewählte Integrationen übermitteln. Welche Empfänger, Kategorien, Datenflüsse, Aufbewahrung und Drittlandübermittlungen vorliegen, hängt von der jeweiligen Konfiguration ab. Der Betreiber muss Nutzer über die konkreten Dienste und Rechtsgrundlagen informieren, erforderliche Verträge treffen und Zugriffe minimieren. Der Anbieter einer Softwarelizenz erhält dadurch nicht automatisch Zugang zu den Daten.

KI-Assistent: Wenn eingerichtet, übermittelt das EMS die eingegebenen Fragen und gegebenenfalls für die Beantwortung relevante Anlagen-, Verbrauchs-, Tarif- oder Gerätedaten an den ausgewählten KI-Dienst (laut Dokumentation OpenAI, Anthropic oder Google). Der Assistent dient der Information, nicht der eigenständigen Steuerung. In der Demo ist er nicht verfügbar. Geben Sie keine vertraulichen oder für die Frage unnötigen personenbezogenen Daten ein. Betreiber müssen Anbieter, tatsächlichen Datenumfang, Aufbewahrung, Auftragsverarbeitung, Drittlandtransfer und dessen Garantien sowie datenschutzrechtliche Rechtsgrundlage vor Aktivierung prüfen und transparent machen.

## 5 Öffentliche Demo

Die Demo ist ein separater Nur-Lese-Zugang zu einer Beispielanlage. Die Demo dient der Ansicht; es können keine Steuerbefehle, Regeländerungen oder Konfigurationsänderungen an realen oder simulierten Anlagen vorgenommen werden. Geben Sie keine persönlichen oder produktiven Zugangsdaten ein. Der Demo-Zugang arbeitet ausschließlich mit Beispieldaten. Die App meldet sich mit einer gemeinsamen, öffentlichen Kennung an. Dabei werden technisch erforderliche Verbindungsdaten (z. B. IP-Adresse und Zeitpunkt) und die Gerätebezeichnung verarbeitet. Die Gerätebezeichnung wird bei der Anmeldung übertragen, auf dem Demo-Server aber nicht gespeichert. Zweck: Bereitstellung, Stabilität und Missbrauchsschutz, Art. 6 Abs. 1 Buchst. f DSGVO (berechtigtes Interesse an einer sicheren Demonstration).

Der Demo-Server läuft im Rechenzentrum Nürnberg der netcup GmbH, Emmy-Noether-Straße 10, 76131 Karlsruhe, die die Daten als Auftragsverarbeiter nach Art. 28 DSGVO für uns verarbeitet. Protokolliert werden nur technische Zugriffsdaten; sie werden nach spätestens 30 Tagen gelöscht.

## 6 Fernzugriff

Der eigene Fernzugriff kann über eine vom Betreiber eingerichtete geeignete VPN- oder HTTPS-Verbindung erfolgen; der jeweilige Betreiber trägt für seine Umgebung und eingesetzte Dienstleister die datenschutzrechtliche Verantwortung.

## 7 App Stores, Diagnose und Support

Apple verarbeitet beim Download über App Store oder TestFlight und bei der Store-Nutzung Daten (z. B. Konto- und Geräteinformationen) in eigener Verantwortung. Informationen: [Apple Datenschutz](https://www.apple.com/de/legal/privacy/). Die App wird kostenlos bereitgestellt; es findet kein In-App-Kauf der EMS-Software statt. Die App enthält keine eigenen Analyse-, Werbe- oder Absturzberichtsdienste. Je nach den Einstellungen des Nutzers stellt Apple uns Diagnoseberichte bereit; soweit sie personenbezogen sind und wir sie verarbeiten, dienen sie der Stabilität und Fehleranalyse (Art. 6 Abs. 1 Buchst. f DSGVO).

Wenn Sie Kontakt aufnehmen, verarbeiten wir Namen, Kontaktdaten, Nachricht und freiwillig zugesandte Anhänge zur Anfragenbearbeitung (Art. 6 Abs. 1 Buchst. b DSGVO bei vertraglicher/vorvertraglicher Anfrage, ansonsten lit. f: Bearbeitung und Fehlerbehebung). „E-Mail schreiben“ in der App trägt App-Version, iOS-Version und Gerätemodell in den Entwurf ein; diese Angaben sind vor dem Senden sichtbar und können gelöscht werden. E-Mail-/IT-Dienstleister erhalten erforderliche Daten. Supportdaten werden gelöscht, sobald sie für die Bearbeitung, Rückfragen und zulässige Rechtsverteidigung nicht mehr benötigt werden; gesetzliche Aufbewahrungspflichten beruhen auf lit. c. Senden Sie keine Passwörter, Token oder unnötigen personenbezogenen Anlageninformationen per E-Mail. Fernwartung erfolgt nur nach Freigabe.

## 8 Webseite, Endgerätezugriff und Speicherdauer

Beim Aufruf der öffentlich zugänglichen Datenschutzerklärung fallen technisch erforderliche Verbindungsdaten an. Zweck ist der sichere Seitenbetrieb (Art. 6 Abs. 1 Buchst. f DSGVO). Für weitere Angaben gilt die aktuelle Website-Datenschutzerklärung des Anbieters: [Webservice Firlus](https://webservice-firlus.de/). Endgerätezugriffe, die zur ausdrücklich gewünschten App-Funktion unbedingt erforderlich sind, richten sich nach § 25 Abs. 2 TDDDG; andere einwilligungspflichtige Zugriffe nur nach vorheriger wirksamer Einwilligung.

Daten im eigenen EMS: Wie lange Daten im kundeneigenen EMS gespeichert bleiben, bestimmt und verantwortet dessen Betreiber. Webservice Firlus gibt dafür keine Aufbewahrungsfristen vor. Das EMS kann Daten nach voreingestellten Fristen löschen; welche Fristen sich ändern lassen, hängt von der eingesetzten Version ab. Energiedaten aus Kundenanlagen speichern wir nicht; ausgenommen sind Angaben, die Sie uns selbst für den Support senden (Abschnitt 7).

Unsere öffentlichen Server: Anmelde-, Zugriffs- und Verlaufsdaten (z. B. IP-Adresse und Zeitpunkt) löschen wir nach spätestens 30 Tagen. Unsere Server und die Webseite liegen bei der netcup GmbH, die als Auftragsverarbeiter nach Art. 28 DSGVO für uns tätig ist (Anschrift in Abschnitt 5).

Vertragsdaten: Daten unserer Kunden, die wir für einen Vertrag verarbeiten (Art. 6 Abs. 1 Buchst. b DSGVO), löschen wir ein Jahr nach Vertragsende. Unterlagen mit längerer gesetzlicher Aufbewahrungspflicht bewahren wir bis zu deren Ablauf auf (Art. 6 Abs. 1 Buchst. c DSGVO), derzeit nach § 147 AO und § 257 HGB in der Regel Geschäftsbriefe sechs, Rechnungen und andere Buchungsbelege acht und Bücher zehn Jahre, jeweils ab Ende des Kalenderjahres.

Lizenz: Zu jeder EMS-Lizenz speichern wir Lizenznummer, Name und E-Mail-Adresse des Kunden, Art der Lizenz, Ausstellungsdatum, Angaben zum Vertrag, zur Bereitstellung und zu einem Servicevertrag, Sperren, freigegebene Gerätewechsel und Notizen dazu. Den Lizenzschlüssel speichern wir nur als Prüfwert mit den letzten fünf Zeichen. Wird die Lizenz in einem EMS aktiviert, kommen Gerätekennung, EMS-Version, Aktivierungsdatum und ein Prüfwert für den Zugang hinzu. So bleibt die Lizenz zuordenbar und wird nicht doppelt vergeben (Art. 6 Abs. 1 Buchst. b und f DSGVO). Diese Daten bleiben gespeichert, solange die Lizenz gültig ist. Eine gesperrte Lizenz gilt für die Löschung als beendet; dann gilt die Frist für Vertragsdaten. Die App selbst braucht keine Lizenz und übermittelt dafür keine Daten.

Die gesetzlichen Auskunfts- und Löschpflichten bleiben unberührt.

## 9 Ihre Rechte

Nach Maßgabe der DSGVO bestehen Rechte auf Auskunft, Berichtigung, Löschung, Einschränkung und Datenübertragbarkeit (Art. 15–20); Einwilligungen können mit Wirkung für die Zukunft widerrufen werden. Bei Verarbeitung nach Art. 6 Abs. 1 Buchst. f besteht aus Gründen Ihrer besonderen Situation ein Widerspruchsrecht nach Art. 21. Sie können sich bei einer Datenschutzaufsicht beschweren, insbesondere am Wohn- oder Arbeitsort oder am Ort des mutmaßlichen Verstoßes. Für uns kommt insbesondere der [Landesbeauftragte für den Datenschutz Niedersachsen](https://www.lfd.niedersachsen.de/) in Betracht. Wenden Sie sich für Daten im eigenen EMS an den Betreiber, für unsere Verarbeitungen an die oben genannte Kontaktadresse.

## 10 Änderungen

Die Erklärung wird angepasst, wenn sich die tatsächlich eingesetzten Datenverarbeitungen ändern. Die zur App-Version gehörende Fassung ist ohne Login in der App abrufbar.
