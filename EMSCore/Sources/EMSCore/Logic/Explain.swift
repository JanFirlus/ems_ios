import Foundation

/// Texte zur Zeile "PV-Überschuss" einer Ladepunkt-Karte, gleiche Logik wie cpPvHtml() im Web
/// (ems-stack static/app.js). Fehlt der Netzzähler, steht da offen "unbekannt".
public enum PvExplain {
    public enum Kind: Sendable { case good, warn, neutral }

    public struct Line: Equatable, Sendable {
        public let headline: String
        public let kind: Kind
        public let details: [String]
    }

    public static func line(_ pv: PvStatus, _ fmt: (Double) -> String) -> Line {
        if !pv.measured { return Line(headline: pv.reason, kind: .warn, details: []) }
        let head: String
        if pv.state == "start_pending", let s = pv.startInS {
            head = "Start in \(s) s"
        } else if pv.state == "bridging", let s = pv.stopInS {
            head = "Überbrückt, Stopp in \(s) s"
        } else {
            head = pv.reason
        }
        let kind: Kind = pv.state == "charging" ? .good : (pv.state == "bridging" ? .warn : .neutral)
        var details: [String] = []
        details.append("verfügbar \(pv.availableW.map(fmt) ?? "unbekannt") · Schwelle \(fmt(pv.thresholdW))" +
            (pv.sharePct < 100 ? " (\(pv.sharePct) % der Mindestleistung)" : ""))
        if pv.targetW > 0, let pvW = pv.pvW {
            let surplus = pv.sourceKnown ? "PV" : "Überschuss (Quelle unbekannt)"
            var s = "geplant: \(fmt(pvW)) \(surplus)"
            if let b = pv.batteryW, b > 0 { s += " + \(fmt(b)) Akku" }
            if let g = pv.gridW, g > 0 { s += " + \(fmt(g)) Netz" }
            details.append(s)
        }
        // gemessen: Netzzähler + Speicher, die Referenz
        if let m = pv.actual, let car = m.carW, car > 0 {
            var parts: [String] = []
            if let g = m.gridW { parts.append("\(fmt(g)) Netz") }
            if let b = m.batteryW, b > 0 { parts.append("\(fmt(b)) Akku") }
            if let p = m.pvW { parts.append("\(fmt(p)) PV") }
            if let u = m.unknownW, u > 0 { parts.append("\(fmt(u)) Quelle unbekannt") }
            details.append("gemessen: \(fmt(car)) Laden = \(parts.joined(separator: " + "))")
        }
        if !pv.sourceKnown, let note = pv.sourceNote { details.append(note) }
        return Line(headline: head, kind: kind, details: details)
    }

    /// Mindest-PV-Anteil nur für Nur PV und Automatik (-> PV).
    public static func showsShare(_ mode: String) -> Bool { mode == "pv" || mode == "auto" }

    /// Start-/Stoppverzögerung in allen Modi mit PV-Start/Stopp.
    public static func showsDelays(_ mode: String) -> Bool { ["pv", "auto", "cheap"].contains(mode) }
}

/// Bilanzbereiche (ems-stack PR #101): aus welchen Quellen ein Ladepunkt Überschuss nehmen darf.
public enum SupplyExplain {
    public static let boundaryLabels = ["storage": "Speicher regelt hier", "isolated": "Eigener Bereich"]

    /// Nur zeigen, wenn der Bereich wirklich etwas ausschließt.
    public static func restricted(_ supply: PointSupply?) -> Bool {
        guard let supply else { return false }
        return supply.scope.id != "grid" || !supply.scope.subtracted.isEmpty || !supply.excludedBatteries.isEmpty
    }

    /// Zeile unter "PV-Überschuss" bzw. eigene Zeile "Überschuss-Quelle"; nil = nichts zu sagen.
    public static func line(_ supply: PointSupply?) -> String? {
        guard let supply, restricted(supply), supply.summary.nonBlank != nil else { return nil }
        return "Quelle: \(supply.summary)"
    }

    public static func boundaryLabel(_ boundary: String) -> String? { boundaryLabels[boundary] }
}

/// Texte zur Zeile "Vorrang" einer Ladepunkt-Karte und zur Vorrang-Karte (cpPlanPriorityHtml() im Web).
public enum PlanPriorityExplain {
    public struct Line: Equatable, Sendable {
        public let headline: String
        public let kind: PvExplain.Kind
        public let details: [String]
    }

    public static let sourceLabels = [
        "immediate": "Sofort",
        "departure": "Abfahrtszeit",
        "octopus": "Ladeziel beim Stromanbieter",
        "cheap": "Günstig laden fertig bis",
        "none": "kein Ladeziel",
    ]

    public static func line(_ pp: PointPlanPriority, fmtTarget: (String) -> String) -> Line {
        let pos = "\(pp.rank) von \(pp.count)"
        let head: String
        let kind: PvExplain.Kind
        switch pp.role {
        case "lead": (head, kind) = ("Vorrang (\(pos))", .good)
        case "yield": (head, kind) = ("Weicht aus (\(pos))", .warn)
        default: (head, kind) = ("Lädt parallel (\(pos))", .neutral)
        }
        var details = [pp.reason]
        if let t = pp.targetAt {
            details.append("eigenes Ziel: \(sourceLabels[pp.targetSource] ?? pp.targetSource) \(fmtTarget(t))")
        } else {
            details.append("eigenes Ziel: keins bekannt")
        }
        if let r = pp.releaseInS { details.append("wieder genug Platz: zurück in \((r + 59) / 60) min") }
        return Line(headline: head, kind: kind, details: details.filter { $0.nonBlank != nil })
    }

    /// Zusammenfassung für die Vorrang-Karte; name = Anzeigename je Ladepunkt-ID.
    public static func summary(_ p: PlanPriority, name: (String) -> String) -> [String] {
        if !p.config.enabled { return ["Aus: Ladepunkte teilen sich das Lastmanagement nach ihrer Priorität."] }
        let st = p.status
        var out: [String] = []
        if st.order.isEmpty {
            out.append("Gerade will kein Fahrzeug aus dem Netz laden. Kein Vorrang nötig.")
        } else if st.order.count == 1 {
            out.append("Nur ein Fahrzeug will gerade aus dem Netz laden. Kein Vorrang nötig.")
        } else {
            out.append("Reihenfolge: " + st.order.map(name).joined(separator: " → "))
            out.append(st.yielding.isEmpty
                ? "Lastmanagement reicht für alle: laden parallel."
                : "Weicht aus: " + st.yielding.map(name).joined(separator: ", "))
        }
        if !st.finished.isEmpty {
            out.append("Fertig gemeldet, kein Vorrang mehr: " + st.finished.map(name).joined(separator: ", "))
        }
        return out
    }
}
