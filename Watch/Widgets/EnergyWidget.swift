import EMSCore
import SwiftUI
import WidgetKit

@main
struct WatchWidgets: WidgetBundle {
    var body: some Widget { EnergyWidget() }
}

/// Komplikation „EMS Energie“ für Zifferblatt und Smart-Stapel, Gegenstück zur Kachel der Android-Uhr.
struct EnergyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "energy", provider: EnergyProvider()) { entry in
            EnergyWidgetView(entry: entry).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("EMS Energie")
        .description("PV, Haus, Netz, Akku und ladendes Auto")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryCorner, .accessoryInline])
    }
}

struct EnergyEntry: TimelineEntry {
    let date: Date
    let snapshot: WatchSnapshot
}

struct EnergyProvider: TimelineProvider {
    /// Die App hat gerade abgerufen: ihren Stand zeigen statt noch einmal zu fragen.
    private static let reuse: TimeInterval = 60
    private static let interval: TimeInterval = 15 * 60

    private static let sample = WatchSnapshot(
        updatedAt: .now, energy: WatchEnergy(pvW: 3200, houseW: 850, gridW: -1550, batteryW: 800, batterySoc: 62), vehicles: [])

    func placeholder(in context: Context) -> EnergyEntry { EnergyEntry(date: .now, snapshot: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (EnergyEntry) -> Void) {
        let stored = WatchKeychain().snapshot
        completion(EnergyEntry(date: .now, snapshot: context.isPreview && stored.energy == nil ? Self.sample : stored))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EnergyEntry>) -> Void) {
        Task {
            let snapshot = await Self.current()
            let now = Date()
            var entries = [EnergyEntry(date: now, snapshot: snapshot)]
            // watchOS ruft evtl. später ab als gewünscht: dann „veraltet“ zeigen
            if let at = snapshot.updatedAt, case let outdated = at.addingTimeInterval(WatchLines.staleAfter + 1), outdated > now {
                entries.append(EnergyEntry(date: outdated, snapshot: snapshot))
            }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(Self.interval))))
        }
    }

    private static func current() async -> WatchSnapshot {
        let storage = WatchKeychain()
        let old = storage.snapshot
        if !old.loggedIn || old.error == nil && old.updatedAt.map({ Date().timeIntervalSince($0) < reuse }) == true { return old }
        let api = EmsApi.watch(storage, timeout: 10)
        let token = api.refreshToken
        let fresh = await api.watchSnapshot(old: old)
        // Zwischendurch ab- oder neu angemeldet: Das Ergebnis gehört zur alten Sitzung.
        guard api.isLoggedIn, storage.login?.refreshToken == token else { return storage.snapshot }
        storage.save(fresh)
        return fresh
    }
}

struct EnergyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: EnergyEntry

    private var snapshot: WatchSnapshot { entry.snapshot }
    private var lines: [WatchLines.Line] { snapshot.energy.map(WatchLines.energy) ?? [] }
    private var status: String { WatchLines.status(snapshot, now: entry.date) }
    /// Alte Werte nicht als aktuelle zeigen: nur das große Feld hat Platz für die Uhrzeit dazu.
    private var current: Bool { snapshot.updatedAt.map { entry.date.timeIntervalSince($0) <= WatchLines.staleAfter } ?? false }

    var body: some View {
        switch family {
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        case .accessoryCorner: corner
        default: circular
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            if !lines.isEmpty {
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 1) {
                    ForEach(Array(stride(from: 0, to: lines.count, by: 2)), id: \.self) { i in
                        GridRow {
                            cell(lines[i])
                            if i + 1 < lines.count { cell(lines[i + 1]) }
                        }
                    }
                }
            }
            if let car = WatchLines.chargingCar(snapshot) {
                value(car, "\(car.label) \(car.value)")
            }
            Text(status).font(.caption2).foregroundStyle(.secondary).lineLimit(lines.isEmpty ? 3 : 1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cell(_ line: WatchLines.Line) -> some View {
        // Für „lädt/entlädt“ ist in zwei Spalten kein Platz
        let text = line.kind == .battery ? snapshot.energy?.batterySoc.map { Fmt.percent($0) } ?? line.value : line.value
        return value(line, text).accessibilityLabel("\(line.label) \(line.value)")
    }

    private func value(_ line: WatchLines.Line, _ text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol(line)).font(.caption2).frame(width: 16)
            Text(text).font(.system(.footnote, design: .rounded).weight(.semibold))
        }
        .foregroundStyle(line.kind.color)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .widgetAccentable()
    }

    /// Netz: Richtung steht im Symbol, weil die Bezeichnung hier fehlt.
    private func symbol(_ line: WatchLines.Line) -> String {
        guard line.kind == .grid, let w = snapshot.energy?.gridW, abs(w) > EnergyFlows.noiseW else { return line.kind.symbol }
        return w < 0 ? "arrow.up.right" : "arrow.down.left"
    }

    @ViewBuilder
    private var circular: some View {
        if current, let soc = snapshot.energy?.batterySoc {
            Gauge(value: min(max(soc, 0), 100), in: 0...100) {
                Image(systemName: "battery.75percent")
            } currentValueLabel: {
                Text(Fmt.fixed(soc, 0))
            }
            .gaugeStyle(.accessoryCircular)
            .tint(WatchColor.green)
            .accessibilityLabel("Akku \(Fmt.percent(soc))")
        } else {
            VStack(spacing: 0) {
                Image(systemName: (short?.kind ?? .pv).symbol).font(.caption)
                Text(short?.value ?? "–").font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(WatchColor.gold)
            .widgetAccentable()
        }
    }

    private var corner: some View {
        Image(systemName: (short?.kind ?? .pv).symbol)
            .foregroundStyle((short?.kind ?? .pv).color)
            .widgetAccentable()
            .widgetLabel(short.map { "\($0.label) \($0.value)" } ?? "EMS –")
    }

    private var inline: some View {
        let soc = current ? snapshot.energy?.batterySoc.map { "Akku " + Fmt.percent($0) } : nil
        let text = [short.map { "\($0.label) \($0.value)" }, soc].compactMap { $0 }.joined(separator: " · ")
        return Text(text.isEmpty ? "EMS –" : text)
    }

    /// Wichtigster einzelner Wert: PV, sonst Haus oder Netz.
    private var short: WatchLines.Line? { current ? lines.first { $0.kind != .battery } : nil }
}
