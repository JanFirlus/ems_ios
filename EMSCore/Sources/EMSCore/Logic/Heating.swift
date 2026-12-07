import Foundation

public struct PowerTerm: Hashable, Sendable {
    public let deviceId: String
    public let key: String

    public init(_ deviceId: String, _ key: String = "") {
        self.deviceId = deviceId
        self.key = key
    }
}

/// Leistungsquelle: main minus subtract (z. B. Shelly 3EM UV Heizung minus 1PM Brauchwasser).
public struct PowerSource: Equatable, Sendable {
    public let main: PowerTerm
    public let subtract: [PowerTerm]

    public init(_ main: PowerTerm, _ subtract: [PowerTerm] = []) {
        self.main = main
        self.subtract = subtract
    }
}

/// Auswahl im Picker: Gesamtleistung eines Geräts oder eines seiner Leistungsfelder.
public struct PowerOption: Equatable, Sendable {
    public let term: PowerTerm
    public let label: String
}

public enum HeatPower {
    public static let maxSubtract = 6
    private static let powerField = try! NSRegularExpression(pattern: "power|leistung|watt|^value$|^state$",
                                                             options: [.caseInsensitive])

    private static func isPowerField(_ k: String) -> Bool {
        powerField.firstMatch(in: k, range: NSRange(location: 0, length: (k as NSString).length)) != nil
    }

    private static func term(_ v: JSONValue?) -> PowerTerm? {
        guard let o = v?.objectValue, let id = o.str("device_id"), !id.isEmpty else { return nil }
        return PowerTerm(id, o.str("key") ?? "")
    }

    /// Gespeicherte Leistungsquelle aus heat_sources, nil = automatisch (Gerät selbst).
    public static func parse(_ heatSources: JSONObject?) -> PowerSource? {
        guard let power = heatSources?["power"]?.objectValue, power.str("type") == "device",
              let main = term(.object(power)) else { return nil }
        let subtract = (power["subtract"]?.arrayValue ?? []).compactMap { term($0) }
        return PowerSource(main, subtract)
    }

    /// heat_sources mit neuer Leistungsquelle; Temperatur-Quellen und Hysterese bleiben erhalten.
    public static func withPower(_ heatSources: JSONObject?, _ source: PowerSource?) -> JSONObject {
        var out = (heatSources ?? [:]).filter { $0.key != "power" }
        if let source {
            var seen = Set<PowerTerm>()
            let sub = source.subtract.filter { $0 != source.main && seen.insert($0).inserted }
            out["power"] = .object([
                "type": "device",
                "device_id": .string(source.main.deviceId),
                "key": .string(source.main.key),
                "subtract": .array(sub.map { .object(["device_id": .string($0.deviceId), "key": .string($0.key)]) }),
            ])
        }
        return out
    }

    /// Wählbare Messwerte: je Gerät die Gesamtleistung plus Leistungsfelder (Phasen), ohne das Gerät selbst.
    public static func options(_ devices: [SourceDevice], ownId: String) -> [PowerOption] {
        devices.filter { $0.deviceId != ownId }.flatMap { d -> [PowerOption] in
            [PowerOption(term: PowerTerm(d.deviceId), label: "\(d.name) · Gesamtleistung")] +
                d.fields.keys.sorted().filter(isPowerField).map { k in
                    PowerOption(term: PowerTerm(d.deviceId, k), label: "\(d.name) · \(k) (\(Int64(d.fields[k]!)))")
                }
        }
    }

    public static func termLabel(_ term: PowerTerm, _ names: [String: String]) -> String {
        (names[term.deviceId] ?? "gelöschtes Gerät") + (term.key.isEmpty ? "" : " · \(term.key)")
    }

    /// "3EM − 1PM" wie im Web.
    public static func label(_ source: PowerSource, _ names: [String: String]) -> String {
        ([termLabel(source.main, names)] + source.subtract.map { "− " + termLabel($0, names) }).joined(separator: " ")
    }

    /// Body für PATCH /api/v1/devices/{id}.
    public static func patchBody(_ heatSources: JSONObject?, _ source: PowerSource?) -> JSONObject {
        ["heat_sources": .object(withPower(heatSources, source))]
    }
}
