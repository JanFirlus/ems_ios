import Foundation

/// Ladestand eines Fahrzeugs (Port von VehicleSoc.kt, wie vehicle-view.js socView im Web): Ein unbekannter oder
/// veralteter Wert sieht nie wie ein aktueller Messwert aus, ein hochgerechneter trägt ein "~".
public enum VehicleSoc {
    public enum Kind: Sendable { case current, stale, last, unknown }

    public struct View: Equatable, Sendable {
        public let kind: Kind
        public let label: String
        public var detail: String?
        public var note: String?
    }

    private static let source = ["api": "vom Hersteller", "ha": "aus Home Assistant", "octopus": "von Octopus",
                                 "manual": "von Hand eingegeben"]

    public static func age(_ seconds: TimeInterval) -> String {
        let min = Fmt.roundInt(max(seconds, 0) / 60)
        if min < 1 { return "gerade eben" }
        if min < 60 { return "vor \(min) min" }
        let h = Fmt.roundInt(Double(min) / 60)
        return h < 48 ? "vor \(h) h" : "vor \(Fmt.roundInt(Double(h) / 24)) Tagen"
    }

    public static func of(_ v: Vehicle, now: Date = Date()) -> View {
        if let pct = v.socPercent {
            let seconds = EMSTime.parse(v.socAt).map { now.timeIntervalSince($0) }
            let when = seconds.map { s -> String in
                switch v.socAtKind {
                case "changed": return "unverändert seit " + age(s).removingPrefix("vor ")
                case "entered": return age(s)
                case "fetched": return "abgerufen " + age(s)
                default: return "Stand " + age(s)
                }
            }
            if v.socEstimated {
                let from: String
                if v.socSource == "manual", let r = v.socReported {
                    from = "hochgerechnet ab \(Fmt.roundInt(r)) % (von Hand eingegeben)"
                } else {
                    from = "hochgerechnet" + (v.socReported.map { ", Auto meldete \(Fmt.roundInt($0)) %" } ?? "")
                }
                return View(kind: .current, label: "~\(Fmt.roundInt(pct)) %", detail: join(from, when))
            }
            // "changed": HA kennt nur die letzte Änderung, ein gleicher Wert ist nicht automatisch alt
            let stale = seconds.map { $0 > Double(v.socStaleAfterS) } == true && v.socAtKind != "changed"
            return View(kind: stale ? .stale : .current, label: "\(Fmt.roundInt(pct)) %",
                        detail: join(v.socSource.flatMap { source[$0] }, when),
                        note: stale ? "Veraltet, kann inzwischen anders sein." : nil)
        }
        if let last = v.socLastPercent {
            let when = EMSTime.parse(v.socLastAt).map { ", " + age(now.timeIntervalSince($0)) } ?? ""
            return View(kind: .last, label: "zuletzt \(Fmt.roundInt(last)) %", detail: "letzter bekannter Wert" + when,
                        note: "Aktuell kein Ladestand verfügbar.")
        }
        return View(kind: .unknown, label: "unbekannt")
    }

    private static func join(_ parts: String?...) -> String? {
        parts.compactMap { $0 }.joined(separator: " · ").nonBlank
    }
}

/// Zugang zum Hersteller: Zustand und Anmeldung (wie loginHtml/linkLoginHtml in vehicles.js).
/// Eingerichtet wird er im Web-Dashboard, in der App meldet man sich nur an.
public enum VehicleAccess {
    /// Anbieter in dieser EMS-Version abgeschaltet, ein Abruf oder eine Anmeldung hilft nicht.
    public static let pausedType = "provider-paused"
    /// Anmeldung im Browser mit Weiterleitung, sonst mit E-Mail und Passwort aus dem Web-Dashboard.
    private static let linkBrands = ["volvo": "Volvo", "peugeot": "Peugeot", "citroen": "Citroën", "ds": "DS", "opel": "Opel"]
    private static let brands = ["bmw": "BMW", "tesla": "Tesla"].merging(linkBrands) { a, _ in a }

    public enum Login: Equatable, Sendable {
        case start
        /// BMW: Code auf der Seite des Herstellers bestätigen.
        case code(String, URL?)
        /// Zieladresse der Anmeldung ans EMS geben. scheme: Die Seite leitet an eine App-Adresse weiter, die die App
        /// selbst abfangen kann; nil = Adresse aus dem Browser kopieren.
        case paste(URL, scheme: String?)
    }

    public static func brand(_ live: VehicleLive) -> String { brands[live.provider] ?? "Hersteller" }

    public static func paused(_ live: VehicleLive?) -> Bool { live?.errorType == pausedType }

    /// nil = keine Anmeldung nötig oder möglich.
    public static func login(_ live: VehicleLive) -> Login? {
        if paused(live) { return nil }
        if linkBrands[live.provider] != nil {
            if live.loginPaste, let url = webURL(live.loginUrl) { return .paste(url, scheme: callbackScheme(url)) }
            return live.needsLogin || live.keyWarning != nil ? .start : nil
        }
        if let code = live.loginUserCode { return .code(code, webURL(live.loginUrl)) }
        return live.needsLogin ? .start : nil
    }

    /// Nur https öffnen, die Adresse kommt vom Server.
    public static func webURL(_ text: String?) -> URL? {
        guard let text, let url = URL(string: text), url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        return url
    }

    /// Schema der Zieladresse, wenn es keine Webseite ist (z. B. "mymap" aus mymap://oauth2redirect/de).
    public static func callbackScheme(_ login: URL) -> String? {
        let items = URLComponents(url: login, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard let target = items.first(where: { $0.name == "redirect_uri" })?.value,
              let scheme = URLComponents(string: target)?.scheme?.lowercased(),
              scheme != "http", scheme != "https" else { return nil }
        return scheme
    }

    /// Abruf von Hand sinnvoll? Ohne Anmeldung und bei ruhendem Zugang lehnt ihn das EMS ab.
    public static func canRefresh(_ live: VehicleLive) -> Bool { !live.needsLogin && !paused(live) }

    /// "lädt · Reichweite 287 km · km-Stand 33016"
    public static func facts(_ v: Vehicle) -> String? {
        [
            v.live?.chargingStateLabel,
            v.rangeKm.map { "Reichweite \(Fmt.fixed($0, 0)) km" },
            v.live?.odometerKm.map { "km-Stand \(Fmt.fixed($0, 0))" },
        ].compactMap { $0 }.joined(separator: " · ").nonBlank
    }
}

/// Mindestladestand eines Fahrzeugs, darunter lädt das EMS auch ohne PV-Überschuss.
public struct MinSocDraft: Equatable, Sendable {
    public static let options: [Int?] = [nil] + Array(stride(from: 10, through: 100, by: 5)).map { $0 }

    public var minSoc: Int?
    public var boost: Bool
    /// Menge ohne bekannten Ladestand; nil = EMS kennt das Feld nicht.
    public var kwh: String?

    public init(_ v: Vehicle) {
        minSoc = v.minSoc.map(Fmt.roundInt)
        boost = v.minSocBoost
        kwh = v.minKwh.map(ChargeSession.num)
    }

    public var kwhValue: Double? { kwh.flatMap(ChargeSession.parse).flatMap { (0...100).contains($0) ? $0 : nil } }
    public var valid: Bool { kwh == nil || kwhValue != nil }

    public var body: JSONObject {
        var out: JSONObject = ["min_soc": minSoc.map { .number(Double($0)) } ?? .null, "min_soc_boost": .bool(boost)]
        if let kwhValue { out["min_kwh"] = .number(kwhValue) }
        return out
    }

    public static func label(_ minSoc: Int?) -> String { minSoc.map { "\($0) %" } ?? "aus" }

    /// Was ohne Ladestand passiert, nil = nichts zu sagen.
    public static func note(_ v: Vehicle) -> String? {
        guard v.minSoc != nil, v.socPercent == nil else { return nil }
        guard let kwh = v.minKwh, kwh > 0 else { return "Greift nicht, solange der Ladestand unbekannt ist." }
        return "Ladestand unbekannt: lädt \(ChargeSession.num(kwh)) kWh aus dem Netz, wenn 10 Minuten nach dem Anstecken keiner bekannt ist."
    }
}

public extension EmsApi {
    func refreshVehicle(_ id: String) async throws -> Vehicle {
        try await send("POST", "/api/v1/vehicles/\(EmsApi.pathEnc(id))/refresh", body: JSONObject())
    }

    func saveMinSoc(_ id: String, _ draft: MinSocDraft) async throws -> Vehicle {
        try await send("PUT", "/api/v1/vehicles/\(EmsApi.pathEnc(id))/min-soc", body: draft.body)
    }

    func startVehicleLogin(_ id: String) async throws -> VehicleLogin {
        try await send("POST", "/api/v1/vehicles/\(EmsApi.pathEnc(id))/api-login", body: JSONObject())
    }

    /// redirectUrl: eingefügte Zieladresse mit dem Anmeldecode; nil = Code beim Hersteller bestätigt (BMW).
    func finishVehicleLogin(_ id: String, redirectUrl: String? = nil) async throws -> Vehicle {
        let body: JSONObject = redirectUrl.map { ["redirect_url": .string($0.trimmed)] } ?? [:]
        return try await send("POST", "/api/v1/vehicles/\(EmsApi.pathEnc(id))/api-login/finish", body: body)
    }
}
