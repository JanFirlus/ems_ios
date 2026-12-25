import EMSCore
import SwiftUI

/// Farben der Uhr (dunkle Farben der iPhone-App, siehe App/Theme.swift, und wie auf der Android-Uhr).
enum WatchColor {
    static let gold = Color(red: 0.902, green: 0.725, blue: 0.361)
    static let green = Color(red: 0.180, green: 0.831, blue: 0.478)
    static let red = Color(red: 0.937, green: 0.325, blue: 0.314)
    static let blue = Color(red: 0.310, green: 0.639, blue: 0.969)
    static let purple = Color(red: 0.702, green: 0.549, blue: 0.961)
    static let muted = Color(red: 0.616, green: 0.698, blue: 0.690)
}

extension WatchLines.Kind {
    var color: Color {
        switch self {
        case .pv: return WatchColor.gold
        case .house: return .white
        case .grid: return WatchColor.blue
        case .battery: return WatchColor.green
        case .car: return WatchColor.purple
        }
    }

    var symbol: String {
        switch self {
        case .pv: return "sun.max.fill"
        case .house: return "house.fill"
        case .grid: return "bolt.fill"
        case .battery: return "battery.75percent"
        case .car: return "car.fill"
        }
    }
}

extension EmsApi {
    /// API-Client der Uhr mit der gespeicherten Anmeldung.
    static func watch(_ storage: WatchStorage, timeout: TimeInterval, onLoggedOut: @escaping @Sendable () -> Void = {}) -> EmsApi {
        EmsApi(store: WatchSessionStore(storage),
               transport: WatchTransport(timeout: timeout, demo: storage.login?.demo ?? false),
               onLoggedOut: onLoggedOut)
    }
}
