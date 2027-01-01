import EMSCore
import SwiftUI
import WidgetKit

/// Bilanz des laufenden Tages: Autarkie, PV-Ertrag, Verbrauch, Netzbezug.
struct DayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "day", provider: Provider(
            sample: Samples.day, load: { await Widgets.loader.day() },
            changes: { s, _ in Provider<WidgetState<WidgetDay>>.outdated(s.updatedAt) + [s.value?.end].compactMap { $0 } })) { entry in
            FamilyReader { DayWidgetView(state: entry.value, now: entry.date, family: $0) }.widgetStyle(.overview)
        }
        .configurationDisplayName("Heute")
        .description("Autarkie, PV-Ertrag und Verbrauch des Tages.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

struct DayWidgetView: View {
    let state: WidgetState<WidgetDay>
    let now: Date
    let family: WidgetFamily

    private var day: WidgetDay? { state.value }
    /// Nach Mitternacht nicht die Werte von gestern als heutige zeigen.
    private var title: String { day?.isOver(at: now) == true ? "Gestern" : "Heute" }
    private var status: String { WidgetTexts.status(state, now: now) }

    var body: some View {
        switch family {
        case .accessoryCircular:
            CircularPercent(value: title == "Heute" && isCurrent(state.updatedAt, now) ? day?.autarkyPct : nil,
                            symbol: "leaf.fill", label: "Autarkie")
        case .accessoryRectangular:
            AccessoryLines(title: "\(title) \(Fmt.percent(day?.autarkyPct)) autark", symbol: "leaf.fill",
                           lines: day == nil ? [status] : ["PV \(Fmt.kwh(day?.pv))", "Verbrauch \(Fmt.kwh(day?.consumption))"])
        case .systemMedium:
            WidgetFrame(title: title, status: status) {
                if let day {
                    HStack(spacing: 16) {
                        autarky(day, AnyLayout(VStackLayout(alignment: .leading, spacing: 0))).fixedSize(horizontal: true, vertical: false)
                        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
                            GridRow {
                                tile(.pv, "PV-Ertrag", day.pv)
                                tile(.house, "Verbrauch", day.consumption)
                            }
                            GridRow {
                                tile(.grid, "Netzbezug", day.gridImport)
                                ValueTile(symbol: "bolt.fill", color: EmsColor.green, label: "Einspeisung", value: Self.kwh(day.gridExport))
                            }
                        }
                    }
                } else { empty }
            }
        default:
            WidgetFrame(title: title, status: status) {
                if let day {
                    VStack(alignment: .leading, spacing: 5) {
                        autarky(day, AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 5)))
                        row(.pv, "PV", day.pv)
                        row(.house, "Haus", day.consumption)
                        row(.grid, "Netz", day.gridImport)
                    }
                } else { empty }
            }
        }
    }

    @ViewBuilder
    private var empty: some View {
        if state.updatedAt != nil { EmptyNote(text: "Für heute gibt es noch keine Aufzeichnung.") }
    }

    /// Ab 100 kWh ohne Nachkommastelle, sonst reicht der Platz nicht.
    private static func kwh(_ v: Double?) -> String {
        guard let v, v >= 100 else { return Fmt.kwh(v) }
        return Fmt.fixed(v, 0) + " kWh"
    }

    private func autarky(_ day: WidgetDay, _ layout: AnyLayout) -> some View {
        layout {
            Text(Fmt.percent(day.autarkyPct)).font(.system(.title, design: .rounded).weight(.semibold))
                .foregroundStyle(EmsColor.onBackground).widgetAccentable()
            Text("autark").font(.caption).foregroundStyle(EmsColor.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }

    private func row(_ kind: WatchLines.Kind, _ label: String, _ v: Double?) -> some View {
        ValueRow(symbol: kind.symbol, color: kind.color, label: label, value: Self.kwh(v))
    }

    private func tile(_ kind: WatchLines.Kind, _ label: String, _ v: Double?) -> some View {
        ValueTile(symbol: kind.symbol, color: kind.color, label: label, value: Self.kwh(v))
    }
}
