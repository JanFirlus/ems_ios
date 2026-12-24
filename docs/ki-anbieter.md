# KI-Anbieter: Bedingungen und gemeinsamer Wortlaut

Stand 24.12.2026, nach den Seiten der Anbieter. Der Wortlaut gilt für EMS Core, EMS Android und iOS. Ob ein Vertrag zur
Auftragsverarbeitung für ein bestimmtes EMS gilt, hängt vom Konto des Betreibers ab; die Texte sichern deshalb nichts zu.

## Bedingungen der Anbieter

| | OpenAI | Anthropic | Google (Gemini API) |
|---|---|---|---|
| Vertragspartner im EWR | OpenAI Ireland Ltd. | Anthropic Ireland, Limited | Text nicht geprüft |
| Auftragsverarbeitung | [DPA](https://openai.com/policies/data-processing-addendum/), Bestandteil des Services Agreement | [DPA](https://www.anthropic.com/legal/data-processing-addendum), Bestandteil der Commercial Terms | [DPA](https://business.safety.google/processorterms/), laut API-Bedingungen für bezahlte Dienste |
| Training mit API-Daten | nein, außer der Kunde stimmt ausdrücklich zu | nein („may not train models on Customer Content“) | bezahlt: nein; unbezahlt: ja, mit menschlicher Durchsicht. Im EWR gelten die Datenregeln der bezahlten Dienste auch für unbezahlte |
| Speicherung | bis 30 Tage, länger bei gesetzlicher Pflicht oder zum Schutz vor Schaden | 30 Tage; bei Regelverstößen bis 2 Jahre, Bewertungen bis 7 Jahre | [55 Tage](https://ai.google.dev/gemini-api/docs/usage-policies), Durchsicht durch Mitarbeiter möglich |
| Privatkunden | Vertrag gilt für die API und richtet sich an „businesses and developers“; Nutzung in Privathaushalten nicht eindeutig geregelt | „Services under these Terms are not for consumer use“ | „for professional or business purposes, not for consumer use“ |
| Minderjährige | nur mit Zustimmung der Erziehungsberechtigten (3.3 c) | erlaubt mit zusätzlichen [Schutzmaßnahmen](https://support.claude.com/en/articles/9307344-responsible-use-of-anthropic-s-models-guidelines-for-organizations-serving-minors) des Anbieters der Anwendung | ab 18; auch nicht in Anwendungen, die wahrscheinlich von Minderjährigen genutzt werden |
| Kostenloser Zugang | keine eigene Regel gefunden | keine eigene Regel gefunden | für Anwendungen mit Nutzern im EWR nur bezahlte Dienste, also Cloud-Projekt mit aktiver Abrechnung |
| Bedingungen | [Services Agreement](https://openai.com/policies/services-agreement/), gültig ab 1.1.2026 | [Commercial Terms](https://www.anthropic.com/legal/commercial-terms), 17.6.2025 | [Gemini API Terms](https://ai.google.dev/gemini-api/terms), gültig ab 23.3.2026 |

Weitere Quellen: [OpenAI: Your data](https://developers.openai.com/api/docs/guides/your-data),
[Anthropic: Speicherdauer](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data),
[Anthropic Usage Policy](https://www.anthropic.com/legal/aup),
[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) (Stand 16.10.2026).

## Pflichten der Betreiber

- Konto auf den eigenen Namen, Vertrag samt Auftragsverarbeitung prüfen, Nutzung im eigenen Fall erlaubt.
- Gemini: nur mit aktiver Abrechnung, nur beruflich oder geschäftlich, nicht für EMS, die wahrscheinlich auch Minderjährige nutzen.
- Anthropic: nicht für Verbraucher; bei Minderjährigen die zusätzlichen Schutzmaßnahmen.
- OpenAI: vor der Nutzung im Privathaushalt klären, ob die Bedingungen sie erlauben; Minderjährige nur mit Zustimmung der Erziehungsberechtigten; Datenfreigabe fürs Training ausgeschaltet lassen.

## Datenweg laut Code

`ems-core/app/core/assistant_providers.py` und `voice_io.py` rufen feste Adressen der Anbieter auf: `api.openai.com`,
`api.anthropic.com`, `generativelanguage.googleapis.com`. Kein Weg über Server von Webservice Firlus.

Vor dem Start des Relay-Fernzugriffs ergänzen: Dann läuft die Verbindung zwischen App und EMS samt Fragen und Antworten über den
Relay-Server, und TLS endet dort (Prüfung durch EMS Android am Code von ems-stack, ems-relay nicht eingesehen). Der Satz im
Zustimmungstext bleibt richtig, die Datenschutztexte brauchen dann einen eigenen Abschnitt.

## Zustimmungstext

Überschrift „Nutzung externer KI-Dienste“, Schaltflächen „Zustimmen und KI-Assistent nutzen“ und „Ablehnen“. Den Text liefert das
EMS; die Textversion muss mit dieser Änderung steigen.

> Der KI-Assistent verwendet einen externen KI-Anbieter, den Ihr EMS-Betreiber mit eigenem Konto eingerichtet hat. Bei der Nutzung werden Ihre Anfragen, der bisherige Gesprächsverlauf sowie für die Beantwortung relevante Anlagen-, Verbrauchs-, Tarif- und Gerätedaten einschließlich Gerätenamen, Ladeständen, Zählerständen und Kontostand beim Stromanbieter an diesen Anbieter übertragen.
>
> Ihr EMS sendet KI-Anfragen direkt an den ausgewählten KI-Anbieter, nicht über Server von Webservice Firlus. Webservice Firlus stellt die Software mit dieser Schnittstelle bereit.
>
> Der KI-Anbieter verarbeitet die Daten nach seinen Vertrags- und Datenschutzbedingungen, gegebenenfalls auch außerhalb der EU. Welche Bedingungen gelten, hängt vom Konto Ihres EMS-Betreibers ab. Ihr EMS-Betreiber wählt den Anbieter aus, schließt die nötigen Verträge und beantwortet Fragen zur Verarbeitung.
>
> Geben Sie keine vertraulichen Angaben und keine unnötigen personenbezogenen Daten ein, auch nicht über andere Personen.
>
> Die Nutzung ist freiwillig. Ohne Zustimmung bleibt nur der KI-Assistent gesperrt. Sie können Ihre Zustimmung jederzeit unter Konto → Datenschutz mit Wirkung für die Zukunft widerrufen. Für bereits übermittelte Daten gelten die Löschregelungen des KI-Anbieters.

## Hinweise je Anbieter

Zusätzlich zu den Hinweisen zu Wanddisplay und Sprachaufnahme, die EMS Core schon liefert.

**OpenAI**

> Laut OpenAI (Stand 24.12.2026) werden Daten aus der API ohne ausdrückliche Freigabe des Kontoinhabers nicht zum Training verwendet und zur Missbrauchserkennung in der Regel bis zu 30 Tage gespeichert, in Ausnahmefällen länger.
>
> OpenAI richtet die API-Bedingungen an Unternehmen und Entwickler. Ob sie die Nutzung in Privathaushalten erlauben, geht daraus nicht eindeutig hervor.
>
> Minderjährige dürfen den Dienst nach den Bedingungen von OpenAI nur mit Zustimmung ihrer Erziehungsberechtigten nutzen.

**Anthropic**

> Laut Anthropic (Stand 24.12.2026) werden Inhalte aus der API nicht zum Training verwendet und in der Regel innerhalb von 30 Tagen gelöscht. Bei Verdacht auf Regelverstöße können sie bis zu 2 Jahre gespeichert bleiben, zugehörige Bewertungen bis zu 7 Jahre.
>
> Die API ist nach den Bedingungen von Anthropic nicht für die Nutzung durch Verbraucher bestimmt.

**Google**

> Laut Google (Stand 24.12.2026) werden Daten aus der Gemini API bei Nutzern im Europäischen Wirtschaftsraum nicht zur Verbesserung von Google-Produkten verwendet und zur Missbrauchserkennung 55 Tage gespeichert.
>
> Die Gemini API ist nach den Bedingungen von Google nur für Personen ab 18 Jahren und nur für berufliche oder geschäftliche Zwecke bestimmt, nicht für Verbraucher. Sie darf nicht in Anwendungen eingesetzt werden, die wahrscheinlich von Minderjährigen genutzt werden.

## Datenschutzerklärung

Wortlaut: `Legal/datenschutz.md` Abschnitt 4, Absätze „KI-Assistent im EMS“ bis „Pflichten der Betreiber“. „Verfügbarkeit in der App“ gilt nur für die Apps,
im EMS selbst entfällt der Absatz.
