import Foundation

/// Kopf einer Ladepunkt-Karte: wer steht dran, warum lädt es (nicht), woher kommt der Strom und
/// gibt es ein Problem. Ein Satz je Frage. Nur aus Telemetrie und dem Zustand der Regelung,
/// fehlende Messwerte werden nicht erfunden.
public enum ChargeSummary {
    public struct Summary: Equatable, Sendable {
        /// "Elroq · 4,4 kWh geladen", nil = nichts zu sagen.
        public let vehicle: String?
        public let vehicleKind: ChargeView.VehicleKind?
        /// Warum der Ladepunkt gerade so lädt (oder nicht), nil = nichts Sinnvolles bekannt.
        public let why: String?
        public let whyKind: PvExplain.Kind
        /// Gemessene Herkunft der Ladeleistung, nil = nicht gemessen.
        public let source: String?
        /// Wallbox setzt die Vorgabe des EMS nicht um (Server-Erkennung, ems-stack PR #97).
        public let warning: String?
    }

    /// Text des EMS, wenn die Box länger mehr lädt als erlaubt (charging.py _check_enforced).
    private static let notEnforcedMark = "setzt die Vorgabe des EMS nicht um"

    public static func notEnforced(_ st: ChargePointStatus) -> String? {
        guard let note = st.note, note.contains(notEnforcedMark) else { return nil }
        return note
    }

    public static func of(
        _ p: ChargePoint,
        live: ChargeState,
        plan: ChargeView.Plan?,
        modes: [ChargeModeOption],
        fmtPower: (Double) -> String,
        fmtWhen: (String) -> String = { Departures.fmt($0) }
    ) -> Summary {
        let st = p.status
        let who = ChargeView.identity(p)
        var vehicle: String?
        if let w = who {
            switch w.kind {
            case .noVehicle: vehicle = nil
            case .detected:
                var parts = [w.label]
                if p.vehicle?.sessionId != nil, let k = p.vehicle?.energyKwh { parts.append(Fmt.fixed(k, 1) + " kWh geladen") }
                vehicle = parts.joined(separator: " · ")
            default:
                vehicle = [w.label, w.detail].compactMap { $0 }.joined(separator: " · ")
            }
        }
        let (why, kind) = whyText(p, live, plan, modes, fmtPower, fmtWhen)
        return Summary(vehicle: vehicle, vehicleKind: who?.kind, why: why, whyKind: kind,
                       source: source(st, live, fmtPower), warning: notEnforced(st))
    }

    private static func whyText(
        _ p: ChargePoint, _ live: ChargeState, _ plan: ChargeView.Plan?, _ modes: [ChargeModeOption],
        _ fmtPower: (Double) -> String, _ fmtWhen: (String) -> String
    ) -> (String?, PvExplain.Kind) {
        let st = p.status
        if st.online == false || live.kind == .offline { return (nil, .neutral) }
        if let pause = st.paused {
            let until = pause.untilLabel ?? (pause.until == "manual" ? "bis Fortsetzen" : "bis zum Abstecken")
            return ("Von Hand pausiert, \(until). Modus und Abfahrt bleiben eingestellt.", .warn)
        }
        let applied = st.mode ?? p.config.mode
        if applied == "manual" { return ("Manuell: das EMS regelt diesen Ladepunkt nicht.", .neutral) }
        if applied == "off" { return ("Modus Aus: Laden gesperrt.", .neutral) }
        // Reihenfolge wie charge_explain.py: Beides geht vor Abfahrt und Modus
        if let limit = st.sessionLimit, limit.reason.nonBlank != nil { return (limit.reason + ".", .good) }
        if let m = st.minCharge, m.reason.nonBlank != nil { return (m.reason + (m.boost ? " · Boost aktiv" : ""), .warn) }
        if let d = st.departure { return departure(d, fmtWhen) }
        if let pp = st.planPriority, pp.role == "yield" {
            let lead = pp.leadName.map { "\($0) hat Vorrang" } ?? "Anderes Fahrzeug hat Vorrang"
            return ("\(lead) (früheres Ladeziel), hier nur Mindeststrom bei PV-Überschuss.", .warn)
        }
        let eff = st.effectiveMode.map { ChargeModes.effectiveLabel(modes, $0) }
        if let pv = st.pv {
            let line = PvExplain.line(pv, fmtPower)
            let text = [eff, line.headline.nonBlank != nil ? line.headline : nil].compactMap { $0 }.joined(separator: ": ")
            return (text.nonBlank != nil ? text : nil, line.kind)
        }
        if let plan, plan.kind != .noneAssigned {
            let text: String
            switch plan.kind {
            case .active:
                text = "Ladefenster des Stromanbieters läuft" +
                    (plan.next.map { " bis " + (fmtWhen($0.end).components(separatedBy: " ").last ?? "") } ?? "")
            case .planned:
                text = "Stromanbieter plant das nächste Ladefenster" + (plan.next.map { " ab \(fmtWhen($0.start))" } ?? "")
            case .noWindow:
                text = "Stromanbieter plant gerade kein Ladefenster"
            default:
                text = plan.label
            }
            let k: PvExplain.Kind = plan.kind == .active ? .good : (plan.kind == .unknown ? .warn : .neutral)
            return (text + ".", k)
        }
        if let reason = st.decision?.reason, reason.nonBlank != nil { return (reason, .neutral) }
        if let eff { return ("Modus \(eff).", .neutral) }
        if applied == "auto" { return ("Automatik wartet auf Prognose.", .neutral) }
        return (nil, .neutral)
    }

    private static func departure(_ d: DeparturePlan, _ fmtWhen: (String) -> String) -> (String, PvExplain.Kind) {
        let goal = "\(Fmt.roundInt(d.targetSoc)) % bis \(fmtWhen(d.departureAt))"
        let provider: String
        switch d.via {
        case "octopus": provider = "plant der Stromanbieter"
        case "tariff": provider = "lädt das EMS in günstigen Zeiten"
        default: provider = "lädt das EMS"
        }
        if d.phase == "done" { return ("Abfahrtsziel erreicht (\(goal)).", .good) }
        if d.early {
            return ("Abfahrt \(goal): keine PV bis zum Spätstart erwartet, deshalb wird schon jetzt geladen" +
                (d.pvUntilSoc < d.targetSoc ? " (vorerst bis \(Fmt.roundInt(d.pvUntilSoc)) %)." : "."), .good)
        }
        if d.phase == "charge" {
            return ("Lädt für die Abfahrt: \(goal)" + (d.via == "octopus" ? ", geplant vom Stromanbieter." : "."), .good)
        }
        if d.gridNow { return ("Günstiger Zeitraum für die Abfahrt: \(goal).", .good) }
        let pvPart = (d.pvCapReached || d.pvUntilSoc < d.targetSoc)
            ? "PV-Überschuss bis \(Fmt.roundInt(d.pvUntilSoc)) %" : "PV-Überschuss"
        return ("Abfahrt \(goal): bis \(fmtWhen(d.latestStart)) nur \(pvPart), danach \(provider).", .neutral)
    }

    /// Woher kommt der Strom? Nur aus der Messung (Netzzähler + Speicher), sonst nil.
    private static func source(_ st: ChargePointStatus, _ live: ChargeState, _ fmtPower: (Double) -> String) -> String? {
        guard live.kind == .charging, let m = st.pv?.actual, (m.carW ?? 0) > 0 else { return nil }
        var parts: [String] = []
        if let v = m.pvW, v > 0 { parts.append("\(fmtPower(v)) PV") }
        if let v = m.batteryW, v > 0 { parts.append("\(fmtPower(v)) Hausakku") }
        if let v = m.gridW, v > 0 { parts.append("\(fmtPower(v)) Netz") }
        if let v = m.unknownW, v > 0 { parts.append("\(fmtPower(v)) unbekannt") }
        return parts.isEmpty ? nil : "Strom aus " + parts.joined(separator: " + ")
    }
}
