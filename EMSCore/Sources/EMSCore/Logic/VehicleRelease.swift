import Foundation

/// Ladefreigabe für ein Fahrzeug: per NFC-Tag (UID) oder Fahrzeugauswahl. Das EMS setzt an der
/// go-e die Transaktion auf die Ladekarte des Fahrzeugs (wie ein Kartentap), siehe ems-stack
/// app/core/vehicles.py.
public enum VehicleRelease {
    /// Hardware-UID eines Tags als Hex ("04A22B1A"), so wie das EMS sie normalisiert.
    public static func tagUidHex(_ id: [UInt8]) -> String {
        id.map { String(format: "%02X", $0) }.joined()
    }

    public static func tagUidHex(_ id: Data) -> String { tagUidHex([UInt8](id)) }

    /// Auswahl (Wallbox oder Fahrzeug). Für Wallboxen ab ems-stack PR #94 zusätzlich der Zustand:
    /// state free | unknown | assigned, seit wann ein Auto steckt, welches, und ein Vorschlag.
    public struct WallboxOption: Equatable, Sendable, Identifiable {
        public let id: String
        public let name: String
        public var state: String? = nil
        public var pluggedForS: Int? = nil
        public var vehicleName: String? = nil
        public var pendingVehicleName: String? = nil
        public var suggested: Bool = false

        public init(id: String, name: String, state: String? = nil, pluggedForS: Int? = nil,
                    vehicleName: String? = nil, pendingVehicleName: String? = nil, suggested: Bool = false) {
            self.id = id
            self.name = name
            self.state = state
            self.pluggedForS = pluggedForS
            self.vehicleName = vehicleName
            self.pendingVehicleName = pendingVehicleName
            self.suggested = suggested
        }
    }

    /// Zustand einer Wallbox in der Auswahl, in Worten (nil = ältere EMS ohne Zustand).
    public static func wallboxLine(_ o: WallboxOption) -> String? {
        let since = o.pluggedForS.map { " seit \(duration($0))" } ?? ""
        let base: String
        switch o.state {
        case "free": base = "frei, kein Auto angesteckt"
        case "unknown": base = "Auto steckt\(since), Fahrzeug unbekannt"
        case "assigned": base = "\(o.vehicleName ?? "Fahrzeug") steckt\(since)"
        default: return nil
        }
        return base + (o.pendingVehicleName.map { " · Freigabe für \($0) wartet" } ?? "")
    }

    public static func duration(_ s: Int) -> String {
        if s < 60 { return "unter 1 min" }
        if s < 3600 { return "\(s / 60) min" }
        return "\(s / 3600) h \((s % 3600) / 60) min"
    }

    public enum Outcome: Equatable, Sendable {
        case done(AuthorizeResult)
        /// Tag ist keinem Fahrzeug zugeordnet – App bietet Anlernen an.
        case unknownTag(String)
        /// Mehrere Wallboxen möglich – Nutzer wählt, dann erneut mit wallboxId.
        case chooseWallbox([WallboxOption])
        /// Tag gehört einer Person (Fahrer), nicht einem Auto – Nutzer wählt das Fahrzeug.
        case chooseVehicle(driverName: String?, options: [WallboxOption])
        /// Fahrzeug steckt laut EMS an einer anderen Wallbox; movable = nach Bestätigung mit move=true verschieben.
        case conflict(message: String, movable: Bool)
        case failed(String)
    }

    /// Strukturierte Fehler von POST /api/v1/vehicles/authorize auswerten (404 Tag unbekannt, 409 Wallbox wählen).
    public static func fromError(_ code: Int, _ body: String?, fallback: String, requestedUid: String? = nil) -> Outcome {
        let detail = body.flatMap { JSONValue.parse($0) }?["detail"]
        let obj = detail?.objectValue
        if code == 404, let obj, obj["tag_uid"] != nil {
            guard let uid = obj["tag_uid"]?.stringValue ?? requestedUid else { return .failed(fallback) }
            return .unknownTag(uid)
        }
        if code == 409, let list = obj?["wallboxes"]?.arrayValue {
            let options = list.compactMap { el -> WallboxOption? in
                guard let o = el.objectValue, let id = o["id"]?.stringValue else { return nil }
                return WallboxOption(
                    id: id, name: o.str("name") ?? id,
                    state: o.str("state"),
                    pluggedForS: o.str("plugged_for_s").flatMap { Double($0) }.map { Int($0) },
                    vehicleName: o.str("vehicle_name"),
                    pendingVehicleName: o.str("pending_vehicle_name"),
                    suggested: o.str("suggested") == "true")
            }
            // Vorschlag zuerst (stabil sortiert)
            if !options.isEmpty { return .chooseWallbox(options.filter(\.suggested) + options.filter { !$0.suggested }) }
        }
        if code == 409, let obj, let conflict = obj["conflict"]?.objectValue {
            let movable = conflict.str("movable") == "true"
            return .conflict(message: obj.str("message") ?? fallback, movable: movable)
        }
        if code == 409, let obj, let list = obj["vehicles"]?.arrayValue {
            let options = list.compactMap { el -> WallboxOption? in
                guard let o = el.objectValue, let id = o["id"]?.stringValue else { return nil }
                return WallboxOption(id: id, name: o.str("name") ?? id)
            }
            if !options.isEmpty { return .chooseVehicle(driverName: obj.str("driver_name"), options: options) }
        }
        if code == 404 && (detail == nil || detail?.stringValue == "Not Found") {
            return .failed("Dieses EMS kennt noch keine Fahrzeugfreigabe. Bitte ems-stack aktualisieren.")
        }
        let primitive: String? = (detail?.objectValue == nil && detail?.arrayValue == nil) ? detail?.stringValue : nil
        return .failed(primitive ?? obj?.str("message") ?? fallback)
    }

    public enum CancelOutcome: Equatable, Sendable {
        case done(String)
        case failed(String)

        public var message: String {
            switch self {
            case .done(let m), .failed(let m): return m
            }
        }
    }

    /// Fehler beim Zurücknehmen verständlich machen; der Status am Ladepunkt bleibt stehen.
    public static func cancelFailed(_ code: Int, _ message: String?) -> CancelOutcome {
        if code == 404 && message == "Keine wartende Freigabe" {
            return .failed("Keine wartende Freigabe mehr – sie wurde schon gesetzt oder ist verfallen. Bitte aktualisieren.")
        }
        if code == 404 && message == "Not Found" {
            return .failed("Dieses EMS kann Freigaben noch nicht zurücknehmen. Bitte ems-stack aktualisieren.")
        }
        return .failed(message ?? "Fehler \(code)")
    }

    public static func message(_ r: AuthorizeResult) -> String {
        let who = r.vehicleName + (r.driverName.map { " (\($0))" } ?? "")
        let at = r.wallboxName.map { " an \($0)" } ?? ""
        if let note = r.note { return "\(who): \(note)" }
        if r.result == "started" { return "Laden für \(who)\(at) freigegeben." }
        return "Freigabe für \(who)\(at) gespeichert – greift, sobald das Auto angesteckt ist."
    }

    public static let sourceLabels = [
        "wallbox_card": "Karte an der Wallbox",
        "ocpp_tag": "RFID an der Wallbox",
        "app_tag": "NFC-Tag (App)",
        "app_select": "Auswahl in App/Web",
        "single_vehicle": "einziges Fahrzeug",
        "soc_rise": "SoC-Anstieg (Octopus)",
        "manual": "nachträglich zugeordnet",
    ]

    /// Hinweis zu einer offenen Freigabe am Ladepunkt.
    public static func pendingLine(_ p: PendingRelease) -> String {
        p.connected
            ? "Freigabe für \(p.vehicleName ?? "?") wird an der Wallbox gesetzt …"
            : "Freigabe für \(p.vehicleName ?? "?") wartet aufs Anstecken (noch \((p.expiresInS + 59) / 60) min)"
    }
}

public extension EmsApi {
    /// Wartende Freigabe zurücknehmen (DELETE /api/v1/vehicles/authorize/{wallbox}, wie im Web).
    func cancelRelease(wallboxId: String) async -> VehicleRelease.CancelOutcome {
        do {
            _ = try await request("DELETE", "/api/v1/vehicles/authorize/" + Billing.enc(wallboxId))
            return .done("Wartende Freigabe zurückgenommen.")
        } catch let e as ApiException {
            return VehicleRelease.cancelFailed(e.code, e.message)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// Freigabe beim EMS anfragen und Fehler in [VehicleRelease.Outcome] übersetzen.
    func releaseVehicle(_ request: AuthorizeRequest) async throws -> VehicleRelease.Outcome {
        do {
            let r: AuthorizeResult = try await send("POST", "/api/v1/vehicles/authorize", body: request)
            return .done(r)
        } catch let e as ApiException {
            return VehicleRelease.fromError(e.code, e.body, fallback: e.message, requestedUid: request.tagUid)
        }
    }
}
