import Foundation

/// Hinweistext vor der Zustimmung. Er kommt vom EMS, damit die gespeicherte Version immer genau den Text
/// bezeichnet, den der Benutzer gesehen hat.
public struct ConsentText: Equatable, Sendable {
    public let version: String
    public let title: String
    public let paragraphs: [String]
    public let acceptLabel: String
    public let declineLabel: String
}

/// KI-Anbieter mit den Angaben, die vor der Zustimmung zu sehen sein müssen.
public struct ConsentProvider: Equatable, Sendable, Identifiable {
    public let id: String
    public let label: String
    /// Unternehmen hinter dem Anbieter.
    public let company: String?
    /// Zusatzhinweise zu diesem Anbieter, gehören zum Hinweis und müssen mit angezeigt werden.
    public let notes: [String]
    /// Nur https-Adressen, sonst nil.
    public let privacyURL: URL?
    public let termsURL: URL?
    public let consent: Consent
    /// Zeitpunkt der gespeicherten Zustimmung, auch einer inzwischen veralteten.
    public let consentedAt: String?

    public enum Consent: String, Sendable {
        case granted, outdated, missing
    }
}

/// Stand der Zustimmungen des angemeldeten Benutzers.
public struct ConsentState: Equatable, Sendable {
    public enum Unavailable: Equatable, Sendable {
        case demo, disabled, notConfigured, other
    }

    /// nil = der Assistent lässt sich nach Zustimmung nutzen.
    public let unavailable: Unavailable?
    public let text: ConsentText?
    public let providers: [ConsentProvider]

    /// Gespeicherte Zustimmungen, gültig oder veraltet. Alle lassen sich widerrufen.
    public var stored: [ConsentProvider] { providers.filter { $0.consent != .missing } }
}

/// Zustimmung zum KI-Assistenten im EMS. Einzige Stelle, die Pfade, Feldnamen und Fehlercode dieser
/// Schnittstelle kennt: Ändert EMS Core den Vertrag, ändert sich nur diese Datei.
public struct AssistantConsentApi: Sendable {
    static let path = "/api/v1/assistant/consent"
    static let requiredCode = "ai_consent_required"

    private let api: EmsApi

    public init(api: EmsApi) { self.api = api }

    /// nil = das EMS kennt die Zustimmung noch nicht (404).
    public func load() async throws -> ConsentState? {
        do {
            return try await api.get(Self.path, as: StateDTO.self).state
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }

    public func grant(provider: String, textVersion: String) async throws {
        try await api.sendRaw("POST", Self.path, body: ["provider": .string(provider), "text_version": .string(textVersion)])
    }

    /// Widerruft für alle Anbieter, das EMS löscht dabei die Gespräche des Benutzers.
    public func revoke() async throws {
        try await api.sendRaw("DELETE", Self.path)
    }

    /// Hat das EMS eine KI-Anfrage wegen fehlender Zustimmung abgelehnt?
    static func isConsentRequired(_ error: Error) -> Bool {
        guard let body = (error as? ApiException)?.body else { return false }
        return JSONValue.parse(body)?["code"]?.stringValue == requiredCode
    }

    private struct StateDTO: Decodable {
        struct Provider: Decodable {
            let id: String
            let label: String?
            let company: String?
            let privacy_url: String?
            let terms_url: String?
            let notes: [String]?
            let state: String?
            let consented_at: String?
        }

        let available: Bool
        let unavailable_reason: String?
        let text_version: String?
        let title: String?
        let paragraphs: [String]?
        let accept_label: String?
        let decline_label: String?
        let providers: [Provider]?

        var state: ConsentState {
            ConsentState(unavailable: unavailable, text: text, providers: (providers ?? []).map {
                ConsentProvider(id: $0.id, label: $0.label ?? "", company: $0.company?.nonBlank,
                                notes: ($0.notes ?? []).compactMap(\.nonBlank),
                                privacyURL: Self.https($0.privacy_url), termsURL: Self.https($0.terms_url),
                                // Unbekannter Stand zählt nie als Zustimmung
                                consent: $0.state.flatMap(ConsentProvider.Consent.init) ?? .missing,
                                consentedAt: $0.consented_at)
            })
        }

        private var unavailable: ConsentState.Unavailable? {
            if available { return nil }
            switch unavailable_reason {
            case "demo": return .demo
            case "disabled": return .disabled
            case "not_configured": return .notConfigured
            default: return .other
            }
        }

        private var text: ConsentText? {
            let paragraphs = (paragraphs ?? []).compactMap(\.nonBlank)
            guard let version = text_version?.nonBlank, let title = title?.nonBlank, !paragraphs.isEmpty else { return nil }
            return ConsentText(version: version, title: title, paragraphs: paragraphs,
                               acceptLabel: accept_label?.nonBlank ?? "Zustimmen und KI-Assistent nutzen",
                               declineLabel: decline_label?.nonBlank ?? "Ablehnen")
        }

        private static func https(_ text: String?) -> URL? {
            guard let text, let url = URL(string: text), url.scheme?.lowercased() == "https", url.host != nil else { return nil }
            return url
        }
    }
}
