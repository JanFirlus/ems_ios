import EMSCore
import SwiftUI
import WidgetKit

/// Energie jetzt: PV, Haus, Netz, Akku und das ladende Auto.
struct EnergyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "energy", provider: Samples.snapshotProvider) { entry in
            FamilyReader { EnergyWidgetView(snapshot: entry.value, now: entry.date, family: $0) }.widgetStyle(.overview)
        }
        .configurationDisplayName("Energie")
        .description("PV, Haus, Netz und Akku auf einen Blick.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

/// Reicht die Größe als Wert weiter, damit WidgetTests die Ansichten ohne WidgetKit zeichnen kann.
struct FamilyReader<Content: View>: View {
    @Environment(\.widgetFamily) private var family
    @ViewBuilder let content: (WidgetFamily) -> Content

    var body: some View { content(family) }
}

struct EnergyWidgetView: View {
    let snapshot: WatchSnapshot
    let now: Date
    let family: WidgetFamily

    private var energy: WatchEnergy? { snapshot.energy }
    private var lines: [WatchLines.Line] { energy.map(WatchLines.energy) ?? [] }
    private var status: String { WidgetTexts.status(snapshot, now: now) }
    /// Auf dem Sperrbildschirm fehlt teils der Platz für den Stand: dort keine alten Werte als aktuelle zeigen.
    private var current: Bool { isCurrent(snapshot.updatedAt, now) }

    var body: some View {
        switch family {
        case .accessoryCircular:
            if energy?.batterySoc == nil, let line = short {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: line.kind.symbol).font(.caption)
                        Text(line.value).font(.caption2).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 4)
                    }
                    .widgetAccentable()
                }
            } else {
                CircularPercent(value: current ? energy?.batterySoc : nil, symbol: "house.fill", label: "Hausakku")
            }
        case .accessoryInline:
            let soc = current ? energy?.batterySoc.map { "Akku " + Fmt.percent($0) } : nil
            let text = [short.map { "\($0.label) \($0.value)" }, soc].compactMap { $0 }.joined(separator: " · ")
            Label(text.isEmpty ? "EMS –" : text, systemImage: "bolt.fill")
        case .accessoryRectangular: rectangular
        case .systemMedium: medium
        default: small
        }
    }

    /// Wichtigster einzelner Wert: PV, nachts Haus oder Netz.
    private var short: WatchLines.Line? {
        guard current else { return nil }
        let values = lines.filter { $0.kind != .battery }
        return (energy?.pvW ?? 0) > EnergyFlows.noiseW ? values.first : values.first { $0.kind != .pv } ?? values.first
    }

    private var small: some View {
        WidgetFrame(title: "Energie", status: status) {
            if lines.isEmpty { empty } else {
                VStack(spacing: 5) {
                    ForEach(lines) { line in
                        ValueRow(symbol: line.kind.symbol, color: color(line), label: line.kind == .battery ? battery.label : line.label,
                                 value: line.kind == .battery ? battery.value : line.value)
                    }
                    if let soc = energy?.batterySoc { SocBar(soc: soc, color: WatchLines.Kind.battery.color) }
                }
            }
        }
    }

    private var medium: some View {
        WidgetFrame(title: "Energie", status: status) {
            if lines.isEmpty { empty } else {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
                    ForEach(Array(stride(from: 0, to: lines.count, by: 2)), id: \.self) { i in
                        GridRow {
                            tile(lines[i])
                            if i + 1 < lines.count { tile(lines[i + 1]) }
                        }
                    }
                }
                if let car = WatchLines.chargingCar(snapshot) {
                    ValueRow(symbol: car.kind.symbol, color: car.kind.color, label: car.label, value: car.value).padding(.top, 4)
                }
            }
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
            Text(status).font(.caption2).foregroundStyle(.secondary).lineLimit(lines.isEmpty ? 2 : 1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var empty: some View {
        if snapshot.updatedAt != nil { EmptyNote(text: "Keine Live-Werte im EMS") }
    }

    private func tile(_ line: WatchLines.Line) -> some View {
        let isBattery = line.kind == .battery && energy?.batterySoc != nil
        return ValueTile(symbol: line.kind.symbol, color: color(line), label: line.label,
                         value: isBattery ? Fmt.percent(energy?.batterySoc) : line.value,
                         detail: isBattery ? energy?.batteryW.flatMap(Self.flow) : nil)
    }

    private func cell(_ line: WatchLines.Line) -> some View {
        HStack(spacing: 3) {
            Image(systemName: line.kind == .grid ? gridSymbol : line.kind.symbol).font(.caption2).frame(width: 16)
            Text(line.kind == .battery ? energy?.batterySoc.map { Fmt.percent($0) } ?? line.value : line.value)
                .font(.footnote.weight(.semibold))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .widgetAccentable()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(line.label) \(line.value)")
    }

    /// Schmale Zeile: „Akku lädt   62 %“
    private var battery: (label: String, value: String) {
        guard let soc = energy?.batterySoc else { return ("Akku", lines.first { $0.kind == .battery }?.value ?? "–") }
        let w = energy?.batteryW ?? 0
        return (w > EnergyFlows.noiseW ? "Akku lädt" : w < -EnergyFlows.noiseW ? "Entlädt" : "Akku", Fmt.percent(soc))
    }

    private static func flow(_ w: Double) -> String? {
        abs(w) <= EnergyFlows.noiseW ? nil : (w > 0 ? "lädt " : "entlädt ") + WatchLines.power(abs(w))
    }

    private var exporting: Bool { (energy?.gridW ?? 0) < -EnergyFlows.noiseW }
    private var gridSymbol: String {
        guard let w = energy?.gridW, abs(w) > EnergyFlows.noiseW else { return "bolt.fill" }
        return w < 0 ? "arrow.up.right" : "arrow.down.left"
    }

    /// Einspeisung grün, Bezug rot, wie in der App.
    private func color(_ line: WatchLines.Line) -> Color { line.kind == .grid && exporting ? EmsColor.green : line.kind.color }
}
