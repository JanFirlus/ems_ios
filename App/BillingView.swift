import EMSCore
import SwiftUI
import UIKit

extension EmsApi {
    /// Einstellungen der Ladeabrechnung; nil = EMS kennt das Modul noch nicht (vor ems-stack PR #70).
    func loadBillingSettings() async throws -> BillingSettings? {
        do {
            return try await get("/api/v1/billing/settings", as: BillingSettings.self)
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }
}

/// Einstieg im Laden-Tab: nur sichtbar, wenn das Modul im EMS eingeschaltet ist.
struct BillingEntryCard: View {
    let settings: BillingSettings
    let onOpen: () -> Void

    var body: some View {
        SectionCard("Ladeabrechnung", trailing: { Image(systemName: "doc.text").foregroundStyle(EmsColor.muted) }) {
            Muted(settings.ownOnly
                  ? "Deine Ladevorgänge (\(settings.myDriverName ?? "–")) je Monat, mit Kosten und Export."
                  : "Wer welches Auto wann und für wie viel geladen hat, je Monat, mit CSV/PDF-Export.")
            Button(action: onOpen) {
                Text("Abrechnung öffnen").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}

/// Ladeabrechnung je Monat mit Gruppierung, optionalem Abrechnungspreis und PDF/CSV-Export (wie BillingScreen.kt).
struct BillingView: View {
    @Environment(AppModel.self) private var model
    private let api: EmsApi
    private let settings: BillingSettings

    @State private var month = Billing.currentMonth()
    @State private var groupBy = "vehicle"
    @State private var rateText: String
    @State private var months: [String] = []
    @State private var tick = 0
    @State private var data: BillingReport?
    @State private var error: String?
    @State private var loading = true
    @State private var exporting: String?
    @State private var shareFile: ShareFile?

    init(api: EmsApi, settings: BillingSettings) {
        self.api = api
        self.settings = settings
        let initial = settings.rateCt.map { Billing.ct($0).removingSuffix(" ct/kWh") } ?? ""
        _rateText = State(initialValue: initial)
    }

    private var rate: Double? { Billing.parseRate(rateText) }

    private struct Query: Hashable {
        let month: String
        let groupBy: String
        let rate: Double?
        let tick: Int
    }

    var body: some View {
        ScreenList(onRefresh: { tick += 1 }) {
            if settings.ownOnly {
                Muted("Du siehst nur deine eigenen Ladevorgänge (\(settings.myDriverName ?? "–")).").fullRow()
            }
            SectionCard {
                HStack {
                    Text("Monat")
                    Spacer()
                    Picker("Monat", selection: $month) {
                        ForEach(months.isEmpty ? [month] : months, id: \.self) { m in
                            Text(Billing.monthLabel(m)).tag(m)
                        }
                    }
                    .pickerStyle(.menu)
                }
                // Passen nicht alle Gruppen nebeneinander, eine Auswahlzeile statt abgeschnittener Wörter
                ViewThatFits(in: .horizontal) {
                    groupPicker.pickerStyle(.segmented).fixedSize()
                    HStack {
                        Text("Gruppierung")
                        Spacer()
                        groupPicker.pickerStyle(.menu)
                    }
                }
                LabeledField(label: "Abrechnungspreis (ct/kWh, optional)", text: $rateText, keyboard: .decimalPad,
                             invalid: !rateText.trimmed.isEmpty && rate == nil)
            }
            .card(weight: 2, twoColumnOrder: 1)
            if let error { ErrorNote(error).fullRow(maxWidth: nil) }
            if let rep = data {
                totals(rep).card(span: 2, weight: 1, twoColumnOrder: 0)
                SectionCard("Je \(rep.groupLabel)") {
                    if rep.groups.isEmpty { Muted("Keine Ladevorgänge in \(rep.period.label).") }
                    ForEach(Array(rep.groups.enumerated()), id: \.offset) { _, g in
                        GroupRow(g: g, withRate: rep.rateCt != nil)
                        Divider()
                    }
                    if !rep.groups.isEmpty {
                        GroupRow(g: withName(rep.totals, "Gesamt"), withRate: rep.rateCt != nil, bold: true)
                    }
                }
                .card(weight: 2, twoColumnOrder: 2)
                HStack(spacing: 8) {
                    exportButton("pdf", "PDF teilen")
                    exportButton("csv", "CSV teilen")
                }
                .frame(maxWidth: 480)
                .fullRow(maxWidth: nil)
                if !rep.sessions.isEmpty {
                    Text("Ladevorgänge").font(.headline).fullRow(maxWidth: nil)
                    ForEach(rep.sessions.reversed(), id: \.id) { s in sessionCard(s) }
                }
            } else if error == nil {
                Muted("Lade …").fullRow()
            }
        }
        .navigationTitle(settings.title)
        .task {
            months = (try? await api.get("/api/v1/billing/months", as: [String].self)) ?? [month]
        }
        .task(id: Query(month: month, groupBy: groupBy, rate: rate, tick: tick)) {
            // Neue Auswahl bricht den laufenden Abruf ab (task(id:)), statt übersprungen zu werden.
            loading = true
            do {
                let rep = try await api.get("/api/v1/billing/report?" + Billing.query(month, groupBy, rate),
                                            as: BillingReport.self)
                guard !Task.isCancelled else { return }
                data = rep
                error = nil
            } catch is CancellationError {
                return
            } catch {
                if Task.isCancelled { return }
                self.error = error.localizedDescription
            }
            loading = false
        }
        .sheet(item: $shareFile) { file in ShareSheet(items: [file.url]) }
    }

    private var groupPicker: some View {
        Picker("Gruppierung", selection: $groupBy) {
            ForEach(Billing.groups.indices, id: \.self) { i in
                Text(Billing.groups[i].1).tag(Billing.groups[i].0)
            }
        }
    }

    private func withName(_ t: BillingTotals, _ name: String) -> BillingTotals {
        var copy = t
        copy.name = name
        return copy
    }

    private func totals(_ rep: BillingReport) -> some View {
        let t = rep.totals
        return TileRow {
            StatTile(label: "Geladen", value: Billing.kwh(t.energyKwh), sub: "\(t.sessions) Ladevorgänge")
            StatTile(label: "Kosten", value: Billing.eur(t.costEur, estimated: t.costEstimated),
                     sub: t.avgCtKwh.map { "Ø " + Billing.ct($0) })
            StatTile(label: "PV-Anteil", value: Billing.percent(t.pvShare), sub: Billing.kwh(t.pvKwh) + " PV/Akku",
                     accent: EmsColor.amber)
            if let r = rep.rateCt {
                StatTile(label: "Abrechnung", value: Billing.eur(t.amountEur), sub: Billing.ct(r))
            } else {
                StatTile(label: "Zeitraum", value: rep.period.label)
            }
        }
    }

    private func exportButton(_ ext: String, _ label: String) -> some View {
        Button {
            export(ext)
        } label: {
            Text(exporting == ext ? "Wird erstellt …" : label).frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .disabled(exporting != nil)
    }

    private func export(_ ext: String) {
        exporting = ext
        let path = "/api/v1/billing/report.\(ext)?" + Billing.query(month, groupBy, rate)
        let name = Billing.fileName(month, ext)
        Task {
            defer { exporting = nil }
            do {
                let bytes = try await api.download(path)
                shareFile = ShareFile(url: try ShareFile.write(bytes, name: name))
            } catch {
                model.notify(error.localizedDescription.isEmpty ? "Export fehlgeschlagen" : error.localizedDescription)
            }
        }
    }

    private func sessionCard(_ s: BillingSession) -> some View {
        SectionCard {
            HStack {
                Text(BillingView.localTime(s.startedAt) + (s.running ? " · läuft" : "")).fontWeight(.medium)
                Spacer()
                Text(Billing.kwh(s.energyKwh)).fontWeight(.medium)
            }
            Muted([s.vehicleName ?? "Fahrzeug unbekannt", s.driverName ?? "Fahrer unbekannt", s.wallboxName, s.costCenter]
                .compactMap { $0 }.joined(separator: " · "))
            KeyValue("Kosten", Billing.eur(s.costEur, estimated: s.costEstimated)
                     + (s.pvKwh.flatMap { $0 > 0 ? " (PV \(Billing.kwh($0)))" : nil } ?? ""))
            if let a = s.amountEur { KeyValue("Abrechnung", Billing.eur(a)) }
        }
    }

    /// ISO-Zeit -> "dd.MM. HH:mm" in lokaler Zeit, unlesbar bleibt stehen.
    static func localTime(_ iso: String) -> String {
        guard let d = EMSTime.parse(iso) else { return iso }
        let p = EMSTime.parts(d, zone: .current)
        return "\(Fmt.pad2(p.day)).\(Fmt.pad2(p.month)). \(Fmt.pad2(p.hour)):\(Fmt.pad2(p.minute))"
    }
}

private struct GroupRow: View {
    let g: BillingTotals
    let withRate: Bool
    var bold = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(g.name).fontWeight(bold ? .semibold : .medium)
                Spacer()
                Text(Billing.kwh(g.energyKwh)).fontWeight(bold ? .semibold : .regular)
            }
            HStack {
                Muted("\(g.sessions) Vorgänge · PV \(Billing.kwh(g.pvKwh))")
                Spacer()
                Text(Billing.eur(g.costEur, estimated: g.costEstimated) + (withRate ? " · " + Billing.eur(g.amountEur) : ""))
                    .fontWeight(bold ? .semibold : .regular)
            }
        }
    }
}

/// Export im Temp-Ordner, damit das Teilen-Menü (Mail, Dateien, Drucken …) ihn anbieten kann.
struct ShareFile: Identifiable {
    let url: URL
    var id: URL { url }

    static func write(_ data: Data, name: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        // nur den letzten Export behalten
        try? FileManager.default.removeItem(at: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        return url
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
