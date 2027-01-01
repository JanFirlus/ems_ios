import EMSCore
import SwiftUI
import WidgetKit

/// Ladestand der Fahrzeuge. Kleine Größen zeigen eins: das ladende, sonst das angesteckte, sonst das erste.
struct VehiclesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "vehicles", provider: Samples.snapshotProvider) { entry in
            FamilyReader { VehiclesWidgetView(snapshot: entry.value, now: entry.date, family: $0) }.widgetStyle(.charging)
        }
        .configurationDisplayName("Fahrzeuge")
        .description("Ladestand und Ladeleistung deiner Autos.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct VehiclesWidgetView: View {
    let snapshot: WatchSnapshot
    let now: Date
    let family: WidgetFamily

    private var cars: [WatchVehicle] { WidgetTexts.order(snapshot.vehicles ?? []) }
    private var status: String { WidgetTexts.status(snapshot, now: now) }
    private var current: Bool { isCurrent(snapshot.updatedAt, now) }

    var body: some View {
        switch family {
        case .accessoryCircular:
            CircularPercent(value: current ? cars.first?.soc : nil, symbol: "car.fill", label: cars.first?.name ?? "Fahrzeug")
        case .accessoryInline:
            Label(current ? cars.first?.title ?? "Kein Fahrzeug" : "Fahrzeug –", systemImage: "car.fill")
        case .accessoryRectangular:
            if let car = cars.first {
                AccessoryLines(title: car.name, symbol: "car.fill", lines: [
                    car.soc == nil ? "Ladestand unbekannt" : "Ladestand \(car.socText)",
                    current ? car.detail ?? "nicht angesteckt" : status,
                ])
            } else {
                AccessoryLines(title: "Fahrzeuge", symbol: "car.fill", lines: [note ?? status])
            }
        case .systemMedium: medium
        default: small
        }
    }

    private var note: String? { snapshot.vehicles?.isEmpty == true ? "Kein Fahrzeug angelegt" : nil }

    private var small: some View {
        WidgetFrame(title: cars.first?.name ?? "Fahrzeuge", status: status) {
            if let car = cars.first {
                VStack(alignment: .leading, spacing: 5) {
                    Text(car.socText).font(.system(.largeTitle, design: .rounded).weight(.semibold))
                        .foregroundStyle(EmsColor.onBackground).lineLimit(1).minimumScaleFactor(0.7)
                    SocBar(soc: car.soc, color: tint(car))
                    Text(car.detail ?? "nicht angesteckt").font(.caption).foregroundStyle(EmsColor.muted)
                        .lineLimit(2).minimumScaleFactor(0.8)
                }
            } else if let note { EmptyNote(text: note) }
        }
    }

    private var medium: some View {
        WidgetFrame(title: "Fahrzeuge", status: status) {
            if let note { EmptyNote(text: note) }
            VStack(spacing: cars.count > 2 ? 5 : 9) {
                ForEach(cars.prefix(3)) { car in
                    VStack(spacing: 3) {
                        HStack(spacing: 6) {
                            Text(car.name).fontWeight(.medium).foregroundStyle(EmsColor.onBackground)
                            Text(car.detail ?? "").font(.caption2).foregroundStyle(EmsColor.muted)
                            Spacer(minLength: 2)
                            Text(car.socText).fontWeight(.semibold).foregroundStyle(EmsColor.onBackground).monospacedDigit()
                                .layoutPriority(1)
                        }
                        .font(.footnote)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        SocBar(soc: car.soc, color: tint(car))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func tint(_ car: WatchVehicle) -> Color { car.charging ? EmsColor.green : EmsColor.blue }
}
