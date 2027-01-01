import EMSCore
import SwiftUI
import WidgetKit
import XCTest

/// Zeichnet die Widgets in der kleinsten und einer großen iPhone-Größe, hell und dunkel, dazu Sonderfälle. Die Bilder liegen
/// als Artefakt am Lauf; geprüft wird nur, dass etwas gezeichnet wird.
@MainActor
final class RenderTests: XCTestCase {
    private let now = Date()

    private func sheet(_ name: String, @ViewBuilder _ view: @escaping (WidgetFamily) -> some View) {
        for scheme in [ColorScheme.light, .dark] {
            // iPhone SE und iPhone 16 Pro Max, Innenabstand 16 wie auf dem Home-Bildschirm
            let home = VStack(spacing: 12) {
                ForEach([(141.0, 292.0, 141.0), (170.0, 364.0, 170.0)], id: \.0) { small, medium, height in
                    HStack(spacing: 12) {
                        self.tile(view(.systemSmall), small, height)
                        self.tile(view(.systemMedium), medium, height)
                    }
                }
            }
            .padding(12)
            .background(Color.gray)
            .environment(\.colorScheme, scheme)
            add(name + (scheme == .dark ? "-dunkel" : "-hell"), home)
        }
        let lock = HStack(spacing: 12) {
            view(.accessoryCircular).frame(width: 58, height: 58)
            view(.accessoryRectangular).frame(width: 141, height: 58)
        }
        .padding(12)
        .background(Color(white: 0.25))
        .environment(\.colorScheme, .dark)
        add(name + "-sperrbildschirm", lock)
    }

    private func tile(_ view: some View, _ width: Double, _ height: Double) -> some View {
        view.padding(16).frame(width: width, height: height).background(EmsColor.surface, in: RoundedRectangle(cornerRadius: 22))
    }

    private func add(_ name: String, _ view: some View) {
        let renderer = ImageRenderer(content: view.environment(\.locale, Locale(identifier: "de_DE")))
        renderer.scale = 2
        guard let image = renderer.uiImage, image.size.width > 100 else { return XCTFail("\(name) nicht gezeichnet") }
        let attachment = XCTAttachment(image: image, quality: .original)
        attachment.name = "widget-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testEnergy() {
        sheet("energie") { EnergyWidgetView(snapshot: Samples.snapshot, now: self.now, family: $0) }
        let night = WatchSnapshot(updatedAt: now.addingTimeInterval(-3600), error: "keine Verbindung",
                                  energy: WatchEnergy(pvW: 0, houseW: 12850, gridW: 12400, batteryW: -2450, batterySoc: 100),
                                  vehicles: [WatchVehicle(id: "1", name: "Volkswagen ID. Buzz Pro", soc: 80, socEstimated: true, charging: true, powerW: 10950)])
        sheet("energie-lang") { EnergyWidgetView(snapshot: night, now: self.now, family: $0) }
        sheet("abgemeldet") { EnergyWidgetView(snapshot: WatchSnapshot(loggedIn: false), now: self.now, family: $0) }
    }

    func testVehicles() {
        sheet("fahrzeuge") { VehiclesWidgetView(snapshot: Samples.snapshot, now: self.now, family: $0) }
        let three = WatchSnapshot(updatedAt: now, vehicles: [
            WatchVehicle(id: "1", name: "Škoda Elroq"),
            WatchVehicle(id: "2", name: "Volkswagen ID. Buzz Pro", soc: 100, chargePoint: "Carport hinten", connected: true, paused: true),
            WatchVehicle(id: "3", name: "Zoe", soc: 7, socEstimated: true, charging: true, powerW: 3700, chargePoint: "Garage", connected: true)])
        sheet("fahrzeuge-drei") { VehiclesWidgetView(snapshot: three, now: self.now, family: $0) }
    }

    func testPrice() {
        sheet("preis") { PriceWidgetView(state: Samples.prices, now: self.now, family: $0) }
        let fixed = WidgetState(updatedAt: now, value: WidgetPrices(current: 31.9, slots: [], dynamic: false))
        sheet("preis-fest") { PriceWidgetView(state: fixed, now: self.now, family: $0) }
        var negative = Samples.prices
        negative.value!.slots = negative.value!.slots.enumerated().map { .init(start: $1.start, end: $1.end, ct: $1.ct - ($0 > 14 && $0 < 19 ? 28 : 0)) }
        sheet("preis-negativ") { PriceWidgetView(state: negative, now: self.now, family: $0) }
    }

    func testDay() {
        sheet("heute") { DayWidgetView(state: Samples.day, now: self.now, family: $0) }
        let big = WidgetState(updatedAt: now, value: WidgetDay(end: now, pv: 141.3, consumption: 143, gridImport: 112.4, gridExport: 109.6, autarkyPct: 100))
        sheet("gestern") { DayWidgetView(state: big, now: self.now, family: $0) }
    }
}
