import Foundation

/// Auswahl und Anzeige der Lademodi, gleiche Logik wie cpCard()/cpEffectiveLabel() im Web.
public enum ChargeModes {
    private static let effectiveLabels = [
        "off": "gesperrt", "immediate": "lädt sofort", "min_pv": "Min + PV", "pv": "Nur PV",
        "octopus": "Stromanbieter steuert", "manual": "manuell", "cheap": "Günstig laden",
    ]

    /// Modi ohne passenden Anbieter nur, wenn der Ladepunkt sie schon nutzt.
    public static func selectable(_ modes: [ChargeModeOption], _ current: String?...) -> [ChargeModeOption] {
        modes.filter { m in m.available || current.contains(m.id) }
    }

    public static func optionLabel(_ m: ChargeModeOption) -> String {
        m.available ? m.label : "\(m.label) – nicht verfügbar"
    }

    /// Kurzbeschreibung unter der Auswahl, bei fehlendem Anbieter der Grund.
    public static func hint(_ modes: [ChargeModeOption], _ id: String) -> String? {
        guard let m = modes.first(where: { $0.id == id }) else { return nil }
        return m.available ? m.hint : (m.unavailableReason ?? m.hint)
    }

    /// Wirksamer Modus mit Anbieter als Zusatz ("Stromanbieter steuert (Octopus Intelligent)").
    public static func effectiveLabel(_ modes: [ChargeModeOption], _ mode: String) -> String {
        let base = effectiveLabels[mode] ?? mode
        if let provider = modes.first(where: { $0.id == mode })?.provider, mode == "octopus" || mode == "cheap" {
            return "\(base) (\(provider))"
        }
        return base
    }
}

/// Auswertung von GET /api/v1/features. nil heißt: unbekannt (noch nicht geladen oder älteres
/// EMS ohne Endpunkt) – dann bleibt alles sichtbar.
public enum FeatureFlags {
    public static let assistant = "assistant"
    public static let heating = "heating"
    public static let eebus = "eebus"

    public static func isOn(_ features: Features?, _ id: String?) -> Bool {
        guard let id, let features else { return true }
        return features.active.contains(id)
    }

    /// Schalter bedienbar? Admin/Installateur, freigegeben, keine Sperre im eingeschalteten Zustand.
    public static func canToggle(_ feature: Feature, role: String) -> Bool {
        if role != "admin" && role != "installer" { return false }
        if !feature.allowed && !feature.enabled { return false }
        if feature.enabled && feature.allowed && feature.lockedReason != nil { return false }
        return true
    }

    public static let groups = [("integration", "Integrationen"), ("function", "Bereiche")]
}

/// Demo-Server für Beta-Tester und die App-Store-Prüfung (ems-stack docs/demo-server.md):
/// simulierte Anlage, ein gemeinsames Konto. Adresse und Zugang kommen beim Bauen aus
/// EMS_DEMO_URL / EMS_DEMO_USER / EMS_DEMO_PASSWORD (Info.plist). Ohne Adresse kein Knopf.
public enum Demo {
    public struct Access: Equatable, Sendable {
        public let url: String
        public let username: String
        public let password: String
    }

    /// Reine Logik (testbar): nil = keine gültige Demo konfiguriert.
    public static func access(_ url: String, _ username: String, _ password: String) -> Access? {
        guard url.nonBlank != nil, let normalized = EmsApi.normalizeServerUrl(url) else { return nil }
        guard username.nonBlank != nil, !password.isEmpty else { return nil }
        return Access(url: normalized, username: username.trimmed, password: password)
    }

    /// Aus der Info.plist der App (Schlüssel EMSDemoURL, EMSDemoUser, EMSDemoPassword).
    public static func configured(bundle: Bundle = .main) -> Access? {
        func value(_ key: String, _ fallback: String) -> String {
            let v = (bundle.object(forInfoDictionaryKey: key) as? String)?.trimmed ?? ""
            return v.isEmpty ? fallback : v
        }
        return access(value("EMSDemoURL", ""), value("EMSDemoUser", "demo"), value("EMSDemoPassword", "demo"))
    }
}
