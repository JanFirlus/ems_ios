import EMSCore
import Foundation
import WidgetKit

/// App-Seite der Widgets: Anmeldung bereitstellen und nach Änderungen neu zeichnen lassen.
enum PhoneWidgets {
    /// Enthält dieser Build die Widgets? Setzt project.widgets.yml.
    static let included = Bundle.main.object(forInfoDictionaryKey: "EMSWidgets") as? Bool ?? false

    /// Widgets nutzen die Sitzung der App (der Refresh-Token wechselt nicht). Abmelden entfernt sie samt der letzten Werte.
    static func sync(_ store: SessionStore, demo: Bool) {
        guard included else { return }
        var login: WatchLogin?
        if let server = store.serverUrl, let token = store.refreshToken {
            login = WatchLogin(server: server, username: store.username ?? "", role: store.role ?? "user", refreshToken: token, demo: demo)
        }
        mirror(login)
    }

    /// Beim Abmelden sofort: Die Abmeldung am EMS wartet ohne Verbindung bis zu zwei Minuten.
    static func clear() {
        if included { mirror(nil) }
    }

    private static func mirror(_ login: WatchLogin?) {
        if WatchKeychain(service: WidgetStore.service).mirror(login) { reload() }
    }

    static func reload() {
        if included { WidgetCenter.shared.reloadAllTimelines() }
    }
}
