import EMSCore
import Foundation

/// Beispielwerte für die Widget-Galerie.
enum Samples {
    static let snapshot = WatchSnapshot(
        updatedAt: .now, energy: WatchEnergy(pvW: 3200, houseW: 850, gridW: -1550, batteryW: 800, batterySoc: 62),
        vehicles: [WatchVehicle(id: "1", name: "Mein Auto", soc: 64, charging: true, powerW: 11000, chargePoint: "Garage", connected: true),
                   WatchVehicle(id: "2", name: "Zweitwagen", soc: 48)])

    static let snapshotProvider = Provider(sample: snapshot, load: { await Widgets.loader.snapshot() },
                                           changes: { s, _ in Provider<WatchSnapshot>.outdated(s.updatedAt) })

    static let prices: WidgetState<WidgetPrices> = {
        let start = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 3600).rounded(.down) * 3600)
        let ct = [31.2, 30.1, 28.4, 26.0, 24.3, 23.1, 22.4, 22.0, 22.6, 23.9, 26.8, 29.5, 31.0, 29.2, 26.4, 23.8, 21.2, 20.4, 21.9, 25.6,
                  30.2, 34.8, 36.1, 33.0]
        let slots = ct.enumerated().map { i, v in
            WidgetPrices.Slot(start: start.addingTimeInterval(Double(i) * 3600), end: start.addingTimeInterval(Double(i + 1) * 3600), ct: v)
        }
        return WidgetState(updatedAt: .now, value: WidgetPrices(current: ct[0], slots: slots, dynamic: true))
    }()

    static let day = WidgetState(updatedAt: .now, value: WidgetDay(pv: 18.4, consumption: 14.2, gridImport: 3.1, gridExport: 6.9, autarkyPct: 78, costEur: 0.92))
}
