import Charts
import EMSCore
import SwiftUI
import WidgetKit

/// Strompreis jetzt und die günstigste Stunde. Wechselt mit jedem Preisslot, auch ohne neuen Abruf.
struct PriceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "price", provider: Provider(
            sample: Samples.prices, load: { await Widgets.loader.prices() },
            changes: { s, _ in (s.value?.slots ?? []).flatMap { [$0.start, $0.end] } })) { entry in
            FamilyReader { PriceWidgetView(state: entry.value, now: entry.date, family: $0) }.widgetStyle(.overview)
        }
        .configurationDisplayName("Strompreis")
        .description("Aktueller Preis und die günstigste Zeit.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct PriceWidgetView: View {
    let state: WidgetState<WidgetPrices>
    let now: Date
    let family: WidgetFamily

    private var price: Double? { state.value?.price(at: now, fetchedAt: state.updatedAt) }
    private var number: String { price.map { Fmt.fixed($0, 1) } ?? "–" }
    private var cheapest: String? { state.value.flatMap { WidgetTexts.cheapest($0, now: now) } }

    /// Preise gelten im Voraus. Ein alter Stand zählt erst, wenn für jetzt keiner mehr bekannt ist.
    private var status: String {
        if price == nil { return state.loggedIn && state.updatedAt != nil && state.error == nil ? "Kein Preis bekannt" : WidgetTexts.status(state, now: now) }
        return cheapest ?? (state.value?.dynamic == false ? "Fester Preis" : "")
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: -1) {
                    Text(number).font(.system(.title3, design: .rounded).weight(.semibold)).minimumScaleFactor(0.6)
                    Text("ct").font(.caption2)
                }
                .lineLimit(1)
                .padding(.horizontal, 5)
                .widgetAccentable()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Strompreis \(Fmt.ct(price))")
        case .accessoryInline:
            Label("Strom \(price.map(WidgetTexts.ct) ?? "–")", systemImage: "eurosign.circle")
        case .accessoryRectangular:
            AccessoryLines(title: "Strom \(price.map(WidgetTexts.ct) ?? "–")", symbol: "eurosign.circle", lines: [status].filter { !$0.isEmpty })
        case .systemMedium:
            WidgetFrame(title: "Strompreis", status: status) {
                HStack(alignment: .center, spacing: 14) {
                    headline
                    if let hours = state.value?.hours(from: now), let low = WidgetPrices.cheapest(hours) {
                        PriceChart(hours: hours, low: low)
                    }
                }
            }
        default:
            WidgetFrame(title: "Strompreis", status: status) { headline }
        }
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(number).font(.system(.largeTitle, design: .rounded).weight(.semibold)).foregroundStyle(EmsColor.onBackground)
                .widgetAccentable()
            Text("ct/kWh").font(.caption).foregroundStyle(EmsColor.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }
}

/// Stundenpreise ab jetzt. Hervorgehoben: laufende Stunde (Primärfarbe) und günstigste (grün), sie steht auch im Text darunter.
private struct PriceChart: View {
    let hours: [WidgetPrices.Slot]
    let low: WidgetPrices.Slot

    var body: some View {
        // Balken beginnen bei null, sonst wirken kleine Unterschiede groß. Negative Preise zeigen nach unten.
        Chart(hours, id: \.start) { h in
            BarMark(x: .value("Zeit", h.start, unit: .hour), y: .value("ct/kWh", h.ct), width: .ratio(0.7))
                .foregroundStyle(h == low ? EmsColor.green : h == hours.first ? EmsColor.primary : EmsColor.muted.opacity(0.45))
                .cornerRadius(2)
        }
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 6)) { mark in
                AxisValueLabel {
                    if let date = mark.as(Date.self) { Text(EMSTime.clock(date, zone: .current)).font(.caption2) }
                }
                .foregroundStyle(EmsColor.muted)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preisverlauf, günstigste Stunde ab \(EMSTime.clock(low.start, zone: .current)) mit \(Fmt.ct(low.ct))")
    }
}
