import Foundation

/// Eingaben zum laufenden Ladevorgang: Ladestand von Hand und Grenzen bis zum Abstecken
/// (ems-stack PR #223, gleiche Texte wie cpSessionHtml im Web).
public struct ChargeSessionDraft: Equatable, Sendable {
    /// Ladevorgang, für den die Eingabe gilt. Steckt ein anderes Auto, ist sie hinfällig.
    public let sessionId: String?
    private let base: ChargeSessionInfo
    public var soc = ""
    public var limitSoc: String
    public var limitKwh: String

    public init(_ p: ChargePoint) {
        sessionId = p.vehicle?.sessionId
        base = p.status.session ?? ChargeSessionInfo()
        limitSoc = base.limitSoc.map(ChargeSession.num) ?? ""
        limitKwh = base.limitKwh.map(ChargeSession.num) ?? ""
    }

    public var socInvalid: Bool { invalid(soc, 0...100) }
    public var limitSocInvalid: Bool { invalid(limitSoc, 10...100) }
    public var limitKwhInvalid: Bool { invalid(limitKwh, 0.1...200) }
    public var valid: Bool { !socInvalid && !limitSocInvalid && !limitKwhInvalid }

    /// Nur was geändert wurde: So bleibt stehen, was inzwischen jemand anderes eingetragen hat. null löscht die Grenze.
    public var body: JSONObject {
        var out: JSONObject = [:]
        if let v = ChargeSession.parse(soc) { out["soc_percent"] = .number(v) }
        let soc = ChargeSession.parse(limitSoc), kwh = ChargeSession.parse(limitKwh)
        if soc != base.limitSoc { out["limit_soc"] = soc.map { .number($0) } ?? .null }
        if kwh != base.limitKwh { out["limit_kwh"] = kwh.map { .number($0) } ?? .null }
        return out
    }

    public var canSave: Bool { valid && !body.isEmpty }

    private func invalid(_ text: String, _ range: ClosedRange<Double>) -> Bool {
        guard text.nonBlank != nil else { return false }
        return ChargeSession.parse(text).map { !range.contains($0) } ?? true
    }
}

public enum ChargeSession {
    /// Eingabe nur bei laufendem Ladevorgang, sonst lehnt das EMS sie ab.
    public static func info(_ p: ChargePoint) -> ChargeSessionInfo? {
        p.status.vehicleConnected == false ? nil : p.status.session
    }

    public static func vehicleKnown(_ p: ChargePoint) -> Bool { p.vehicle?.vehicleId != nil }

    /// Von selbst aufklappen, wenn das EMS den Ladestand braucht und damit rechnen kann.
    public static func asksForSoc(_ s: ChargeSessionInfo) -> Bool { s.needsSoc && s.batteryKnown }

    /// Kurzfassung der geltenden Eingaben, leer = keine.
    public static func summary(_ s: ChargeSessionInfo) -> String {
        [
            s.enteredSoc.map { "\(num($0)) % eingegeben" },
            s.limitSoc.map { "Stopp bei \(num($0)) %" },
            s.limitKwh.map { "höchstens \(num($0)) kWh" },
        ].compactMap { $0 }.joined(separator: " · ")
    }

    public static func hints(_ p: ChargePoint, _ s: ChargeSessionInfo) -> [String] {
        var out: [String] = []
        if !vehicleKnown(p) {
            out.append("Für Werte in Prozent zuerst das Fahrzeug zuordnen.")
        } else if !s.batteryKnown {
            out.append("Für den Ladestand zuerst im Web-Dashboard die Akkugröße beim Fahrzeug eintragen.")
        } else if s.needsSoc {
            out.append("Ladestand unbekannt. Trag ihn ein, dann rechnet das EMS ihn mit der geladenen Energie hoch.")
        }
        if (p.status.mode ?? p.config.mode) == "manual" {
            out.append("Im Modus Manuell regelt das EMS nicht, die Ladegrenze greift dort nicht.")
        } else if s.limitKwh != nil, s.energyKwh == nil {
            out.append("Die Wallbox meldet noch keine Energie, die Grenze in kWh greift erst danach.")
        }
        return out
    }

    /// "80", "7,5"
    public static func num(_ v: Double) -> String { Fmt.plain(v).replacingOccurrences(of: ".", with: ",") }

    public static func parse(_ text: String) -> Double? {
        Double(text.trimmed.replacingOccurrences(of: ",", with: ".")).flatMap { $0.isFinite ? $0 : nil }
    }
}

public extension EmsApi {
    /// Darf jeder angemeldete Nutzer, gilt bis zum Abstecken.
    func saveChargeSession(_ wallboxId: String, _ body: JSONObject) async throws -> ChargingOverview {
        try await send("PUT", "/api/v1/charging/points/\(EmsApi.pathEnc(wallboxId))/session", body: body)
    }
}
