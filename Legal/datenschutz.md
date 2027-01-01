Fassung vom 1. Januar 2027

## 1 Verantwortlicher und Kontakt

Jan Firlus, handelnd unter Webservice Firlus\
Fricken Garten 22, 38539 Müden (Aller), Deutschland\
info@webservice-firlus.de; Telefon: +49 1523 1383872

Diese Erklärung betrifft die kostenlose Firlus EMS-Begleit-App für iPhone, iPad und Apple Watch sowie die öffentliche Demo, den Support und die öffentlich zugängliche Datenschutzerklärung. Kauf und Lizenz der EMS-Software sind nicht Gegenstand dieser Erklärung; über die Datenverarbeitung dabei informieren wir gesondert. Für die Verarbeitung in einem kundeneigenen EMS ist grundsätzlich der jeweilige Betreiber verantwortlich; rein persönliche oder familiäre Tätigkeiten können vom Anwendungsbereich der DSGVO ausgenommen sein. Bei betrieblichem Einsatz muss der Betreiber die Datenschutzpflichten gegenüber seinen Nutzern erfüllen. Webservice Firlus ist für eigene Verarbeitungen verantwortlich; bei weisungsgebundener Unterstützung eines Geschäftskunden kann eine Auftragsverarbeitung vorliegen.

## 2 Verbindung mit dem eigenen EMS

Die App verbindet sich mit dem vom Nutzer gewählten EMS-Server. Im regulären Eigenbetrieb werden Anmeldedaten, Geräte- und Energiedaten sowie Bedienbefehle zwischen App und diesem Server verarbeitet, nicht über einen zwingend vorgeschriebenen Anbieter-Cloud-Dienst. Die Serveradresse kann ein lokales Netzwerk oder ein vom Betreiber eingerichteter sicherer Fernzugriff sein. Die App benötigt dafür Netzwerkzugriff; bei iOS wird die Berechtigung für das lokale Netzwerk abgefragt, soweit das System sie verlangt.

Zur Anmeldung werden Benutzername, Passwort, ggf. ein Zwei-Faktor-Code und die Gerätebezeichnung (Typ und Modellkennung, z. B. „iPhone (iPhone16,1)“) verarbeitet; anschließend werden Sitzungs-Token verwendet. Der EMS-Server verarbeitet je nach Konfiguration Messwerte zu Energie, PV, Verbrauch, Netzbezug, Speichern, Fahrzeugen, Ladevorgängen, Heiz- und Gerätezuständen, Regeln und Nutzern. Solche Daten können Rückschlüsse auf Anwesenheit, Nutzung und Gewohnheiten zulassen. Je nach eingeschalteten Funktionen können Kostenstellen, Fahrerzuordnungen, Abrechnungen, Standortkoordinaten, Tarife und Fremddienst-Zugangsdaten hinzukommen.

Zweck ist die authentifizierte Anzeige, Konfiguration und Bedienung der kundeneigenen Anlage. Soweit Webservice Firlus selbst personenbezogene Daten zur Erfüllung eines Vertrags verarbeitet, ist Art. 6 Abs. 1 Buchst. b DSGVO maßgeblich; die Rechtsgrundlagen für die Verarbeitung durch den EMS-Betreiber bestimmt dieser entsprechend seinem Einsatz. Nicht alle Optionen sind für die Basisnutzung erforderlich. Ohne erforderliche Verbindungs- und Anmeldedaten ist die Produktivnutzung nicht möglich.

## 3 Speicherung auf Endgeräten

Die App speichert Serveradresse, Benutzername und Rolle, um die Verbindung wiederherzustellen, sowie Einstellungen der Oberfläche. Ein Refresh-Token sorgt dafür, dass sich Nutzer nicht bei jedem Zugriff neu anmelden müssen. Das Benutzerpasswort speichert die App nicht. Der Refresh-Token liegt im gerätegebundenen Schlüsselbund (kein iCloud-Sync, keine Übertragung auf andere Geräte). Serveradresse, Benutzername und Rolle können in einer Gerätesicherung (iCloud oder Computer) enthalten sein. Ein PDF- oder CSV-Export liegt bis zum nächsten Export oder bis zur Bereinigung durch iOS im temporären Ordner der App. Der Gesprächsverlauf mit dem KI-Assistenten liegt in der App nur im Arbeitsspeicher und wird beim Abmelden und beim Widerruf der Zustimmung (Abschnitt 4) verworfen.

Apple Watch: Soweit die App eine Uhren-App enthält und Sie eine Apple Watch verbinden (Konto → Apple Watch), legt die App im EMS eine eigene Anmeldung für die Uhr an. Serveradresse, Benutzername, Rolle und der Anmelde-Token der Uhr gehen dabei über die Verbindung von Apple zwischen iPhone und Uhr an die Uhr. In der Demo erhält die Uhr stattdessen die gemeinsame Demo-Anmeldung. Auf der Uhr liegen diese Angaben und die zuletzt abgerufenen Energie- und Fahrzeugwerte im gerätegebundenen Schlüsselbund. Danach ruft die Uhr die Daten selbst vom EMS ab, auch über das iPhone. Unter „Angemeldete Geräte“ können Sie die Uhr jederzeit abmelden. Ohne verbundene Uhr werden diese Daten nicht übertragen.

Widgets: Soweit die App Widgets für iPhone und iPad enthält, speichert sie Serveradresse, Benutzername, Rolle und Refresh-Token zusätzlich im gerätegebundenen Schlüsselbund, auf den die App und ihre Widget-Erweiterung zugreifen können.

Haben Sie ein Widget hinzugefügt, ruft dieses Energie-, Verbrauchs-, Fahrzeug-, Ladezustands-, Strompreis- und Kostendaten sowie Tagesbilanzen auch im Hintergrund direkt vom verbundenen EMS ab. Bei Nutzung der Demo erfolgt der Abruf vom Demo-Server. Die zuletzt abgerufenen Werte werden ebenfalls im gerätegebundenen Schlüsselbund gespeichert.

Der Zeitpunkt der Hintergrundaktualisierung wird durch das Betriebssystem bestimmt. Angezeigte Werte können daher vom aktuellen Anlagenzustand abweichen. Beim Abmelden in der App werden die für die Widgets gespeicherten Anmeldedaten und zwischengespeicherten Werte entfernt.

Widgets auf dem Sperrbildschirm können abhängig von den Geräteeinstellungen auch bei gesperrtem Gerät für Dritte sichtbar sein. Die Widget-Inhalte sind als datenschutzsensibel gekennzeichnet. Die Anzeige im gesperrten Zustand kann in den Systemeinstellungen deaktiviert werden. Die Verwendung der Widgets ist freiwillig.

Abmelden beendet die App-Sitzung und entfernt den lokal gespeicherten Refresh-Token; Serveradresse und Benutzername können für das nächste Anmelden erhalten bleiben. Die Löschung des App-Speichers oder die Deinstallation entfernt lokale App-Dateien nach Maßgabe des Betriebssystems; iOS-Schlüsselbunddaten können eine Deinstallation überdauern. Sitzungen können im EMS widerrufen werden. Auf dem Server gespeicherte Daten bzw. selbst erstellte Exporte werden durch die App-Deinstallation nicht gelöscht. Berechtigungen und Sitzungslaufzeit richten sich nach dem EMS und der Konfiguration.

## 4 Zusätzliche Funktionen und Empfänger

Export: Bei einem angeforderten PDF- oder CSV-Export werden die betreffenden Daten zur Erstellung bzw. Weitergabe der Datei verarbeitet. Mit dem Teilen-Menü bestimmen Nutzer den Empfänger. Externe Kopien bleiben bis zur Löschung am gewählten Ziel bestehen.

Externe Integrationen: Ausschließlich soweit im eigenen EMS eingerichtet, kann dieses Daten an Gerätehersteller, Fahrzeugdienste, Energieversorger, Tarif-, Wetter- und Prognosedienste sowie weitere ausgewählte Integrationen übermitteln. Welche Empfänger, Kategorien, Datenflüsse, Aufbewahrung und Drittlandübermittlungen vorliegen, hängt von der jeweiligen Konfiguration ab. Der Betreiber muss Nutzer über die konkreten Dienste und Rechtsgrundlagen informieren, erforderliche Verträge treffen und Zugriffe minimieren. Der Anbieter einer Softwarelizenz erhält dadurch nicht automatisch Zugang zu den Daten.

KI-Assistent im EMS: Das EMS ist eine selbst betriebene Software (Self-Hosted) auf der Anlage des Betreibers. Webservice Firlus stellt keinen eigenen KI-Dienst bereit. Der Betreiber kann im EMS einen externen KI-Anbieter mit eigenem Konto und eigenem API-Schlüssel einrichten (Bring Your Own Key); zur Auswahl stehen OpenAI, Anthropic und Google. Den Schlüssel speichert das EMS des Betreibers. Ohne diese Einrichtung gibt es keine KI-Funktion.

Verfügbarkeit in der App: Der KI-Assistent ist nicht in jeder Version dieser App enthalten. Fehlt er, zeigt die App ihn nicht an und sendet keine KI-Anfragen. Im EMS und in der Weboberfläche kann er unabhängig davon verfügbar sein. In der Demo gibt es ihn nicht. Die folgenden Angaben gelten für die Nutzung in der App, soweit er dort enthalten ist, und für die Nutzung über das EMS.

Übertragene Daten: Bei der Nutzung werden die Anfragen, der bisherige Gesprächsverlauf sowie für die Beantwortung relevante Anlagen-, Verbrauchs-, Tarif- und Gerätedaten einschließlich Gerätenamen, Ladeständen, Zählerständen und Kontostand beim Stromanbieter an den eingerichteten KI-Anbieter übertragen. Das EMS sendet KI-Anfragen direkt an den ausgewählten KI-Anbieter, nicht über Server von Webservice Firlus. Der Assistent dient der Information, nicht der eigenständigen Steuerung. Geben Sie keine vertraulichen Angaben und keine unnötigen personenbezogenen Daten ein, auch nicht über andere Personen.

Zustimmung: Jeder Nutzer muss vor der ersten Nutzung selbst zustimmen; die Einrichtung durch den Betreiber ersetzt das nicht. Vorher werden keine Daten an den KI-Anbieter übertragen. Rechtsgrundlage ist die Einwilligung (Art. 6 Abs. 1 Buchst. a DSGVO), soweit die DSGVO anwendbar ist. Die Zustimmung ist freiwillig. Ohne sie bleibt nur der KI-Assistent gesperrt. Sie gilt je KI-Anbieter; bei einem anderen KI-Anbieter oder einem wesentlich geänderten Zustimmungstext wird erneut gefragt. Das EMS speichert dazu Benutzer-ID, KI-Anbieter, Version des Zustimmungstextes und Zeitpunkt der Zustimmung. Zustimmung und Widerruf stehen außerdem mit Benutzername im Ereignisprotokoll des EMS, bis dessen Speicherfrist abläuft.

Geräte und Sprache: Die Zustimmung gilt auch für Geräte, die mit dem Konto des Nutzers am EMS angemeldet sind, zum Beispiel ein Wanddisplay oder Home Assistant, und damit für Anfragen anderer Personen an diesen Geräten. Nutzer sollten diese Personen informieren. Bei einem Wanddisplay ohne Home Assistant gehen außerdem die Sprachaufnahme (höchstens 15 Sekunden), Namen von Fahrzeugen und Ladepunkten sowie die vorzulesende Antwort an OpenAI oder Google, je nach Einrichtung. Diese App selbst nimmt keine Sprache auf.

Widerruf: Die Zustimmung lässt sich jederzeit mit Wirkung für die Zukunft widerrufen, in der Weboberfläche unter Mein Konto → Datenschutz und in dieser App unter Konto → Datenschutz, soweit der KI-Assistent in der App enthalten ist. Der Widerruf in der App gilt für alle KI-Anbieter; das EMS erlaubt auch den Widerruf für einen einzelnen Anbieter. Für die betroffenen Anbieter sperrt das EMS den KI-Assistenten, übermittelt keine weiteren Daten und löscht die aktiven Gespräche des Nutzers. Für bereits übermittelte Daten gelten die Löschregelungen des KI-Anbieters.

Verarbeitung beim KI-Anbieter: Der KI-Anbieter verarbeitet die Daten nach seinen Vertrags- und Datenschutzbedingungen, gegebenenfalls auch außerhalb der EU. Für ihre API bieten die Anbieter Verträge zur Auftragsverarbeitung an: [OpenAI](https://openai.com/policies/data-processing-addendum/), [Anthropic](https://www.anthropic.com/legal/data-processing-addendum), [Google](https://business.safety.google/processorterms/). Welche Bedingungen gelten, hängt vom Konto des Betreibers ab. Die Bedingungen und Datenschutzbestimmungen des eingerichteten Anbieters sind im Hinweis vor der Zustimmung verlinkt.

Pflichten der Betreiber: Der EMS-Betreiber ist für die Auswahl des KI-Anbieters und die Übermittlung verantwortlich. Er darf den KI-Assistenten nur mit einem Konto einrichten, für das ein Vertrag zur Auftragsverarbeitung mit einem Schutz gilt, der dieser Erklärung und der DSGVO gleichwertig ist, und nur, soweit die Bedingungen des Anbieters die Nutzung erlauben. Anthropic und Google schließen die Nutzung ihrer API durch Verbraucher aus. OpenAI richtet seine API-Bedingungen an Unternehmen und Entwickler; ob sie die Nutzung in Privathaushalten erlauben, geht daraus nicht eindeutig hervor. Google verlangt ein Mindestalter von 18 Jahren, untersagt den Einsatz in Anwendungen, die sich an Minderjährige richten oder wahrscheinlich von ihnen genutzt werden, und verlangt für Nutzer im Europäischen Wirtschaftsraum einen kostenpflichtigen Zugang. Bei OpenAI dürfen Minderjährige den Dienst nur mit Zustimmung ihrer Erziehungsberechtigten nutzen.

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

Demo-Server und Webseite: Anmelde- und Zugriffsdaten (z. B. IP-Adresse und Zeitpunkt) löschen wir nach spätestens 30 Tagen. Beide liegen bei der netcup GmbH, die als Auftragsverarbeiter nach Art. 28 DSGVO für uns tätig ist (Anschrift in Abschnitt 5).

Die gesetzlichen Auskunfts- und Löschpflichten bleiben unberührt.

## 9 Ihre Rechte

Nach Maßgabe der DSGVO bestehen Rechte auf Auskunft, Berichtigung, Löschung, Einschränkung und Datenübertragbarkeit (Art. 15–20); Einwilligungen können mit Wirkung für die Zukunft widerrufen werden, die Zustimmung zum KI-Assistenten wie in Abschnitt 4 beschrieben. Bei Verarbeitung nach Art. 6 Abs. 1 Buchst. f besteht aus Gründen Ihrer besonderen Situation ein Widerspruchsrecht nach Art. 21. Sie können sich bei einer Datenschutzaufsicht beschweren, insbesondere am Wohn- oder Arbeitsort oder am Ort des mutmaßlichen Verstoßes. Für uns kommt insbesondere der [Landesbeauftragte für den Datenschutz Niedersachsen](https://www.lfd.niedersachsen.de/) in Betracht. Wenden Sie sich für Daten im eigenen EMS an den Betreiber, für unsere Verarbeitungen an die oben genannte Kontaktadresse.

## 10 Änderungen

Die Erklärung wird angepasst, wenn sich die tatsächlich eingesetzten Datenverarbeitungen ändern. Die zur App-Version gehörende Fassung ist ohne Login in der App abrufbar.
