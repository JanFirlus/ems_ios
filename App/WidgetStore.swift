import Foundation

/// Gemeinsam für App und Widgets.
enum WidgetStore {
    static let service = "de.firlus.ems.widgets"
}

/// Bereich, den ein Tipp auf ein Widget öffnet.
enum WidgetLink: String {
    case overview, charging

    var url: URL { URL(string: "ems-widget://\(rawValue)")! }

    init?(_ url: URL) {
        guard url.scheme == "ems-widget", let host = url.host() else { return nil }
        self.init(rawValue: host)
    }
}
