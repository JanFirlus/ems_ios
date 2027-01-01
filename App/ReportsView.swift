import EMSCore
import SwiftUI

extension EnergyReports.Tone {
    var color: Color {
        switch self {
        case .good: return EmsColor.green
        case .bad: return EmsColor.amber
        case .neutral: return EmsColor.onBackground
        }
    }
}

/// Einstieg auf der Übersicht, neue Berichte direkt antippbar.
struct ReportsEntryCard: View {
    let data: ReportsOverview
    let onOpen: (ReportRef?) -> Void

    var body: some View {
        let fresh = EnergyReports.fresh(data)
        SectionCard("Energieberichte", trailing: { Image(systemName: "chart.bar").foregroundStyle(EmsColor.muted) }) {
            if fresh.isEmpty {
                Muted("Verbrauch, PV und Kosten je Tag, Woche, Monat und Jahr, mit Vergleich zu früher.")
            } else {
                ForEach(fresh, id: \.period) { ref in
                    Button { onOpen(ref) } label: {
                        HStack {
                            Text("Neu: \(EnergyReports.title(ref.period, ref.start))").multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(EmsColor.muted)
                        }
                        .contentShape(Rectangle())
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            Button { onOpen(nil) } label: {
                Text("Berichte öffnen").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}

/// Energieberichte (wie energy-reports.js im Web): Zeitraum wählen und blättern, Werte, Vergleiche, eigene Auswahl.
struct ReportsView: View {
    @Environment(AppModel.self) private var model
    private let api: EmsApi
    @State private var overview: ReportsOverview
    @State private var period: String
    @State private var start: String
    @State private var report: EnergyReport?
    @State private var error: String?
    @State private var tick = 0
    @State private var saving = false

    init(api: EmsApi, overview: ReportsOverview, initial: ReportRef?) {
        self.api = api
        let period = initial?.period ?? "day"
        _overview = State(initialValue: overview)
        _period = State(initialValue: period)
        _start = State(initialValue: initial?.start ?? overview.latest[period] ?? "")
    }

    private struct Query: Hashable {
        let period: String
        let start: String
        let tick: Int
    }

    var body: some View {
        ScreenList(onRefresh: refresh) {
            chooser.fullRow(maxWidth: 560)
            if let error { ErrorNote(error).fullRow(maxWidth: nil) }
            if let r = report, r.period == period, r.start == start {
                content(r)
            } else if error == nil {
                Muted(start.isEmpty ? "Noch kein Bericht für diesen Zeitraum." : "Lade …").fullRow()
            }
            settings.card(weight: 2)
        }
        .navigationTitle("Energieberichte")
        .task(id: Query(period: period, start: start, tick: tick)) { await load() }
    }

    private var chooser: some View {
        SectionCard {
            Picker("Zeitraum", selection: Binding(get: { period }, set: select)) {
                ForEach(EnergyReports.periods, id: \.self) { p in Text(EnergyReports.periodLabels[p] ?? p).tag(p) }
            }
            .pickerStyle(.segmented)
            if !start.isEmpty {
                HStack {
                    stepButton("chevron.left", "Früher", -1, enabled: EnergyReports.canGoBack(overview, start))
                    Text(EnergyReports.title(period, start))
                        .fontWeight(.medium)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                    stepButton("chevron.right", "Später", 1, enabled: EnergyReports.canGoForward(overview, period, start))
                }
            }
        }
    }

    private func stepButton(_ icon: String, _ label: String, _ by: Int, enabled: Bool) -> some View {
        Button {
            start = EnergyReports.step(period, start, by)
        } label: {
            Image(systemName: icon).frame(minWidth: 32, minHeight: 32)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(label)
        .disabled(!enabled)
    }

    @ViewBuilder
    private func content(_ r: EnergyReport) -> some View {
        if r.hasData {
            if let gaps = EnergyReports.gaps(r) { NoteBox(text: gaps, tint: EmsColor.amber).fullRow(maxWidth: nil) }
            SectionCard("Werte") {
                TileRow {
                    ForEach(EnergyReports.tiles(r), id: \.label) { t in StatTile(label: t.label, value: t.value, sub: t.sub) }
                }
            }
            .card(span: 2, weight: 3)
            if !r.summary.isEmpty {
                SectionCard("Zusammenfassung") { sentences(r.summary) }.card(weight: 1.5)
            }
            ForEach(r.comparisons, id: \.key) { c in
                comparisonCard(EnergyReports.comparison(r, c)).card(weight: c.available ? 3 : 1)
            }
        } else {
            Muted("Für diesen Zeitraum gibt es keine Messwerte.").fullRow()
        }
    }

    private func comparisonCard(_ c: EnergyReports.Comparison) -> some View {
        SectionCard("Vergleich: \(c.label)") {
            Muted(c.title)
            sentences(c.findings)
            if let note = c.note { Muted(note) }
            if !c.findings.isEmpty && !c.rows.isEmpty { Divider() }
            ForEach(c.rows, id: \.label) { row in
                VStack(alignment: .leading, spacing: 2) {
                    KeyValue(row.label, row.change, color: row.tone.color)
                    Text([row.amount, "\(row.now) statt \(row.reference)", row.scope].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(EmsColor.muted)
                }
            }
        }
    }

    private func sentences(_ list: [String]) -> some View {
        ForEach(list, id: \.self) { Text($0).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
    }

    private var settings: some View {
        SectionCard("Meine Berichte") {
            if model.readOnly {
                Muted("Hinweis auf neue Berichte: \(EnergyReports.choiceText(overview.settings))")
            } else {
                Muted("Zu welchen neuen Berichten soll die Übersicht einen Hinweis zeigen?")
                ForEach(EnergyReports.periods, id: \.self) { p in
                    SwitchRow(label: EnergyReports.choiceLabels[p] ?? p, isOn: overview.settings.periods.contains(p),
                              enabled: !saving) { on in save(p, on) }
                }
                if overview.settings.method == "ai" {
                    Muted("Neue Berichte wertet das EMS so aus, wie du es in der Weboberfläche gewählt hast.")
                }
            }
        }
    }

    // MARK: Aktionen

    private func select(_ p: String) {
        period = p
        start = overview.latest[p] ?? ""
    }

    private func refresh() async {
        if let fresh = try? await api.loadReports() { overview = fresh }
        tick += 1
    }

    private func load() async {
        guard !start.isEmpty else { return }
        error = nil
        do {
            let r = try await api.loadReport(period, start)
            guard !Task.isCancelled else { return }
            report = r
            // Gelesen melden darf scheitern, dann bleibt der Hinweis stehen
            if r.unread && !model.readOnly { try? await api.markReportRead(r.period, r.start) }
        } catch is CancellationError {
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func save(_ p: String, _ on: Bool) {
        saving = true
        let body = EnergyReports.body(overview.settings, p, on: on)
        model.run(nil, after: { saving = false }) { overview = try await api.saveReportSettings(body) }
    }
}
