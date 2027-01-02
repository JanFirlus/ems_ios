import EMSCore
import SwiftUI

/// Übersicht (wie OverviewScreen.kt): §14a-Hinweis, Energiefluss jetzt, Strompreis,
/// Bilanz mit Sankey, Kurzstand der Ladepunkte und Zählerstand zum Jahreswechsel.
struct OverviewView: View {
    @Environment(AppModel.self) private var model
    @State private var price: Loader<PriceControl?>
    @State private var flow: Loader<EnergyFlow>
    @State private var lm: Loader<LoadManagementStatus>
    @State private var tariff: Loader<Tariff>
    @State private var charge: Loader<ChargingOverview?>
    @State private var octopus: Loader<OctopusSnapshot>
    @State private var reports: Loader<ReportsOverview?>
    @State private var yearEnd: Loader<YearEnd.Card?>
    @State private var balanceTick = 0
    @State private var showReports = false
    /// Aus einem Hinweis geöffneter Bericht, nil = letzter Tag
    @State private var openReport: ReportRef?
    private let api: EmsApi
    private let onOpenCharging: () -> Void

    init(api: EmsApi, onOpenCharging: @escaping () -> Void = {}) {
        self.api = api
        self.onOpenCharging = onOpenCharging
        _flow = State(initialValue: Loader { try await api.get("/api/v1/energyflow/status", as: EnergyFlow.self) })
        _lm = State(initialValue: Loader { try await api.get("/api/v1/loadmanagement/status", as: LoadManagementStatus.self) })
        _tariff = State(initialValue: Loader { try await api.get("/api/v1/octopus/tariff?hours=24", as: Tariff.self) })
        _charge = State(initialValue: Loader { try await api.loadChargingOverview() })
        _octopus = State(initialValue: Loader { try await api.loadOctopusSnapshot() })
        _price = State(initialValue: Loader { try await api.loadPriceControl() })
        _reports = State(initialValue: Loader { try await api.loadReports() })
        _yearEnd = State(initialValue: Loader { try await api.loadYearEnd() })
    }

    var body: some View {
        ScreenList(onRefresh: refreshAll) {
            if let status = lm.data, status.active {
                ErrorNote(Grid14a.headline(status.active, status.signalState, status.limitW, status.testActive,
                                           status.source?.label) ?? "§14a-Begrenzung aktiv")
                    .fullRow(maxWidth: nil)
            }

            NowCard(loader: flow).card(weight: 3, twoColumnOrder: 1)

            if let t = tariff.data { PriceCard(tariff: t, loader: tariff).card(weight: 1, twoColumnOrder: 2) }

            EnergyBalanceCard(api: api, refreshTick: balanceTick)
                .card(span: 2, weight: 4, twoColumnOrder: 5)

            let c = charge.data ?? nil
            if (c != nil && !(c?.points.isEmpty ?? true)) || (c == nil && charge.error != nil) {
                ChargeSummaryCard(loader: charge, octopus: octopus, lm: lm.data)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onOpenCharging)
                    .card(weight: 1.5, twoColumnOrder: 3)
            }

            // Günstige Zeiten: mit Regeln für alle, ohne Regeln nur für Admins zum Einrichten
            if FeatureFlags.isOn(model.features, PriceControls.feature), let pc = price.data ?? nil, pc.enabled,
               !pc.rules.isEmpty || (api.isAdmin && !pc.devices.isEmpty) {
                PriceControlCard(api: api, data: pc, onSaved: { price.set($0) })
                    .card(weight: 2, twoColumnOrder: 4)
            }

            if let data = reports.data ?? nil {
                ReportsEntryCard(data: data) { ref in
                    openReport = ref
                    showReports = true
                }
                .card(weight: 1, twoColumnOrder: 6)
            }

            if let data = yearEnd.data ?? nil { YearEndCard(data: data).card(weight: 1, twoColumnOrder: 7) }
        }
        .polling(flow, every: 5)
        .polling(lm, every: 15)
        .polling(tariff, every: 120)
        .polling(charge, every: 15)
        .polling(octopus, every: 60)
        .polling(price, every: 60)
        .polling(reports, every: 900)
        .polling(yearEnd, every: 900)
        .navigationDestination(isPresented: $showReports) {
            if let data = reports.data ?? nil { ReportsView(api: api, overview: data, initial: openReport) }
        }
        .onChange(of: showReports) { _, shown in
            if !shown { Task { await reports.reload() } }
        }
    }

    private func refreshAll() async {
        balanceTick += 1
        async let a: Void = flow.reload()
        async let b: Void = lm.reload()
        async let c: Void = tariff.reload()
        async let d: Void = charge.reload()
        async let e: Void = octopus.reload()
        async let f: Void = price.reload()
        async let g: Void = reports.reload()
        async let h: Void = yearEnd.reload()
        _ = await (a, b, c, d, e, f, g, h)
    }
}

// MARK: - Energiefluss jetzt

private struct NowCard: View {
    let loader: Loader<EnergyFlow>

    var body: some View {
        Ticking { now in
            content(now: now)
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let flow = loader.data
        let freshness = loader.freshness(ageS: flow?.ageS, stale: flow?.stale == true,
                                         staleSources: flow?.staleSources ?? [], now: now)
        SectionCard("Energiefluss") {
            FreshnessNote(freshness: freshness, error: loader.error, showFresh: true, now: now)
            if let flow {
                let summary = EnergyFlows.describe(flow) { Fmt.power($0) }
                Text(summary.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(summary.tone.color)
                if !summary.text.isEmpty { Muted(summary.text) }
                if EnergyFlows.hasValues(flow) {
                    // Veraltete Werte bzw. Verbindung weg: Diagramm abblenden und Flüsse anhalten
                    let dimmed = freshness.phase == .stale || freshness.phase == .connectionLost
                    EnergyFlowDiagram(flow: flow, dimmed: dimmed,
                                      description: [summary.title, summary.text].joined(separator: ". "))
                    batteryLine(flow)
                    if flow.batteryPowerSourceCount > 1 {
                        Muted("Akku-Leistung aus \(flow.batteryPowerSourceCount) Quellen summiert")
                    }
                    let meter = [
                        flow.gridImportEnergyKwh.map { "Bezug \(Fmt.kwh($0))" },
                        flow.gridExportEnergyKwh.map { "Einsp. \(Fmt.kwh($0))" },
                    ].compactMap { $0 }
                    if !meter.isEmpty { KeyValue("Zähler Netz", meter.joined(separator: " · ")) }
                }
            } else if loader.error == nil {
                Muted("Lade …")
            }
        }
    }

    @ViewBuilder
    private func batteryLine(_ flow: EnergyFlow) -> some View {
        if let battery = flow.batteryPowerW {
            if abs(battery) <= EnergyFlows.noiseW {
                KeyValue("Akku", "Ruhe")
            } else if battery > 0 {
                KeyValue("Akku", "lädt mit \(Fmt.power(battery))", color: EmsColor.purple)
            } else {
                KeyValue("Akku", "entlädt mit \(Fmt.power(-battery))", color: EmsColor.purple)
            }
        }
    }
}

extension FlowTone {
    var color: Color {
        switch self {
        case .good: return EmsColor.green
        case .warn: return EmsColor.amber
        case .neutral: return EmsColor.onBackground
        }
    }
}

// MARK: - Strompreis

private struct PriceCard: View {
    let tariff: Tariff
    let loader: Loader<Tariff>

    var body: some View {
        SectionCard("Strompreis") {
            FreshnessNote(freshness: loader.freshness(), error: loader.error)
            KeyValue("Aktuell", Fmt.ct(tariff.currentPriceCtKwh))
            if tariff.dispatchActive {
                KeyValue("Intelligent-Dispatch", "aktiv – günstiger Satz fürs Haus", color: EmsColor.green)
            }
            if tariff.timeOfUse, let cheapest = Self.cheapest(tariff.slots) {
                KeyValue("Günstigster Slot (24 h)", "\(Fmt.ct(cheapest.priceCtKwh)) ab \(Fmt.time(cheapest.start))")
            }
            if let name = tariff.productName { Muted(name) }
        }
    }

    static func cheapest(_ slots: [PriceSlot], now: Date = Date()) -> PriceSlot? {
        slots.filter { (EMSTime.parse($0.end) ?? now) > now }.min { $0.priceCtKwh < $1.priceCtKwh }
    }
}

// MARK: - Laden

private struct ChargeSummaryCard: View {
    let loader: Loader<ChargingOverview?>
    let octopus: Loader<OctopusSnapshot>
    let lm: LoadManagementStatus?

    var body: some View {
        Ticking { now in content(now: now) }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let c = loader.data ?? nil
        // Alter der Ladepunkt-Telemetrie: age_s (neuere EMS), sonst aus updated_at
        let ageS = c.flatMap { ChargeStates.telemetryAgeS($0, receivedAt: loader.receivedAt) }
        let freshness = loader.freshness(ageS: ageS, now: now)
        let windows: OctopusWindows? = octopus.data.map { OctopusWindows.of($0.status, $0.devices) }
            ?? octopus.error.map { _ in OctopusWindows.error("Octopus nicht abrufbar") }
        // Verbindung weg: letzten bekannten Zustand zeigen (Hinweis oben kennzeichnet ihn als alt).
        // Sonst zählt das laufende Alter, damit veraltete Telemetrie zu "Ladestatus unbekannt" wird.
        let liveAge = freshness.phase == .connectionLost ? ageS : (freshness.ageNowS(now: now) ?? ageS)
        let activeIds = windows?.planValue?.activeDeviceIds ?? []

        SectionCard("Laden") {
            FreshnessNote(freshness: freshness, error: loader.error, now: now)
            if let c {
                ForEach(c.points, id: \.wallboxId) { p in
                    // Wirksame Zuordnung (erkanntes Fahrzeug), nicht die fest gespeicherte Konfiguration
                    let windowActive = ChargeView.effectiveOctopusId(p).map { activeIds.contains($0) } ?? false
                    let s = ChargeStates.of(p, ageS: liveAge, windowActive: windowActive, lm: lm)
                    KeyValue(p.name, ChargeStates.text(s), color: s.kind.color)
                    let who = ChargeView.identity(p).flatMap { $0.kind == .noVehicle ? nil : $0 }
                    let sub = [who?.label, s.detail].compactMap { $0 }.joined(separator: " · ")
                    if !sub.isEmpty { Muted(sub) }
                }
            }
            octopusLine(windows)
            if let c, c.grid.config.enabled, c.grid.status.limiting {
                Muted("Hausanschluss-Limit bremst gerade das Laden.")
            }
            if let surplus = c?.grid.status.surplusW {
                KeyValue("PV-Überschuss", Fmt.power(surplus))
            }
        }
    }

    @ViewBuilder
    private func octopusLine(_ windows: OctopusWindows?) -> some View {
        switch windows {
        case .error?:
            KeyValue("Octopus-Ladefenster", "nicht abrufbar", color: EmsColor.amber)
        case .plan(let plan)?:
            if let next = plan.next {
                KeyValue(plan.active ? "Ladefenster aktiv" : "Nächstes Ladefenster", Fmt.window(next.start, next.end))
            } else if plan.degraded != nil {
                // gestörter Abruf ohne Fenster ist nicht "nichts geplant"
                KeyValue("Octopus-Ladefenster", ChargeView.unknownLabel, color: EmsColor.amber)
            } else {
                KeyValue("Octopus-Ladefenster", "Kein Ladefenster geplant")
            }
            if let degraded = plan.degraded { Muted(degraded) }
        default:
            EmptyView()
        }
    }
}
