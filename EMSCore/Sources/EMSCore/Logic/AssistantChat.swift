import Foundation
import Observation

public struct ChatMessage: Identifiable, Equatable, Sendable {
    public let id = UUID()
    public let fromUser: Bool
    public let text: String
    public var meta: String?
    public var isError = false
}

/// Alles, was der Benutzer vor der Zustimmung sieht. Beim Zustimmen geht genau diese Version ans EMS.
public struct ConsentNotice: Equatable, Sendable {
    public let text: ConsentText
    public let providerId: String
    public let providerLabel: String
    public let company: String?
    public let notes: [String]
    public let privacyURL: URL
    public let termsURL: URL
    /// Es gab schon eine Zustimmung, sie gilt aber nicht mehr.
    public let outdated: Bool
}

public enum AssistantAccess: Equatable, Sendable {
    case loading
    case failed(String)
    case notConfigured
    /// In der Demo oder vom Betreiber abgeschaltet.
    case unavailable
    /// Das EMS kennt die Zustimmung noch nicht. Ohne sie wird nichts gesendet.
    case serverTooOld
    /// Hinweistext, Anbietername oder Links fehlen: So darf niemand zustimmen.
    case noticeIncomplete
    case needsConsent(ConsentNotice)
    case declined(ConsentNotice)
    case allowed(providerId: String)
}

/// KI-Assistent samt Zustimmung des Benutzers. Einziger Weg der App zu /assistant/chat: [send] schickt nur bei
/// [access] == .allowed etwas ab, und immer mit dem Anbieter, für den die Zustimmung gilt. Verbindlich prüft das
/// EMS bei jeder Anfrage. Lebt im AppModel, übersteht Tab-Wechsel und endet mit dem Abmelden.
@MainActor
@Observable
public final class AssistantChat {
    public private(set) var messages: [ChatMessage] = []
    public private(set) var sending = false
    public private(set) var status: AssistantStatus?
    public private(set) var consent: ConsentState?
    /// Zustimmung oder Widerruf wird gerade gespeichert.
    public private(set) var saving = false
    public var draft = ""

    private var serverTooOld = false
    private var error: String?
    private var selected: String?
    private var declined: Set<String> = []
    private var conversationId: String?
    private var conversationProvider: String?

    @ObservationIgnored private let api: EmsApi
    @ObservationIgnored private let consentApi: AssistantConsentApi
    @ObservationIgnored private let order = LatestWins()
    @ObservationIgnored private var sendTask: Task<Void, Never>?
    /// Zählt verworfene Gespräche: Eine Antwort, die danach noch eintrifft, gehört zu keinem mehr.
    @ObservationIgnored private var generation = 0

    public init(api: EmsApi) {
        self.api = api
        consentApi = AssistantConsentApi(api: api)
    }

    // MARK: Zustand

    public var configuredProviders: [AssistantProvider] { status?.providers.filter(\.configured) ?? [] }

    /// Gewählter Anbieter, sonst der Standard des EMS.
    public var provider: AssistantProvider? {
        let list = configuredProviders
        return list.first { $0.id == selected } ?? list.first { $0.id == status?.defaultProvider } ?? list.first
    }

    public var access: AssistantAccess {
        guard let status else { return error.map(AssistantAccess.failed) ?? .loading }
        guard status.configured, let provider else { return .notConfigured }
        if serverTooOld { return .serverTooOld }
        guard let consent else { return error.map(AssistantAccess.failed) ?? .loading }
        if let reason = consent.unavailable { return reason == .notConfigured ? .notConfigured : .unavailable }
        guard let entry = consent.providers.first(where: { $0.id == provider.id }), let text = consent.text,
              let label = entry.label.nonBlank, let privacy = entry.privacyURL, let terms = entry.termsURL
        else { return .noticeIncomplete }
        if entry.consent == .granted { return .allowed(providerId: entry.id) }
        let notice = ConsentNotice(text: text, providerId: entry.id, providerLabel: label, company: entry.company,
                                   notes: entry.notes, privacyURL: privacy, termsURL: terms, outdated: entry.consent == .outdated)
        return declined.contains(entry.id) ? .declined(notice) : .needsConsent(notice)
    }

    public func reload() async {
        let ticket = order.begin()
        do {
            async let s = api.get("/api/v1/assistant/status", as: AssistantStatus.self)
            async let c = consentApi.load()
            let (newStatus, newConsent) = try await (s, c)
            guard order.accept(ticket) else { return }
            status = newStatus
            consent = newConsent
            serverTooOld = newConsent == nil
            error = nil
        } catch is CancellationError {
            return
        } catch {
            guard order.accept(ticket) else { return }
            self.error = error.localizedDescription
            // Kurz offline: letzten bestätigten Stand behalten, das EMS prüft ohnehin jede Anfrage.
            let code = (error as? ApiException)?.code ?? -1
            if code != 0 && code < 500 { consent = nil }
        }
    }

    // MARK: Zustimmung

    public func accept(_ notice: ConsentNotice) async throws {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        do {
            try await consentApi.grant(provider: notice.providerId, textVersion: notice.text.version)
        } catch {
            // z. B. Text inzwischen geändert: neuen Stand zeigen
            await reload()
            throw error
        }
        declined.remove(notice.providerId)
        // Freigeschaltet wird erst, wenn das EMS die Zustimmung selbst meldet
        await reload()
    }

    public func decline(_ notice: ConsentNotice) { declined.insert(notice.providerId) }

    /// Hinweis nach einer Ablehnung noch einmal zeigen.
    public func reconsider(_ notice: ConsentNotice) { declined.remove(notice.providerId) }

    public func revoke() async throws {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        sendTask?.cancel()
        try await consentApi.revoke()
        order.override() // ältere Abrufe kennen den Widerruf noch nicht
        consent = nil
        discardConversation()
        await reload()
    }

    // MARK: Gespräch

    public func select(_ id: String) {
        guard !sending, id != provider?.id else { return }
        selected = id
    }

    public func send(_ text: String) {
        let message = text.trimmed
        guard !message.isEmpty, !sending, !saving, case .allowed(let providerId) = access else { return }
        // Gesprächsverlauf ist pro Anbieter, beim Wechsel neu beginnen
        if conversationProvider != providerId { conversationId = nil }
        conversationProvider = providerId
        let entry = ChatMessage(fromUser: true, text: message)
        messages.append(entry)
        draft = ""
        sending = true
        let current = generation
        let request = ChatRequest(message: message, conversationId: conversationId, provider: providerId)
        sendTask = Task {
            do {
                let reply: ChatReply = try await api.send("POST", "/api/v1/assistant/chat", body: request)
                guard current == generation else { return }
                conversationId = reply.conversationId
                let meta = [
                    reply.providerLabel.nonBlank,
                    reply.toolsUsed.isEmpty ? nil : "\(reply.toolsUsed.count) Abfragen",
                    reply.newConversation ? "neues Gespräch" : nil,
                ].compactMap { $0 }.joined(separator: " · ")
                messages.append(ChatMessage(fromUser: false, text: reply.reply, meta: meta.nonBlank))
            } catch {
                guard current == generation else { return }
                if AssistantConsentApi.isConsentRequired(error) {
                    // Woanders widerrufen oder Text geändert: Frage zurück ins Eingabefeld, Hinweis zeigen
                    messages.removeAll { $0.id == entry.id }
                    draft = message
                    order.override()
                    consent = nil
                    await reload()
                } else if !(error is CancellationError) {
                    messages.append(ChatMessage(fromUser: false, text: error.localizedDescription, isError: true))
                }
            }
            if current == generation { sending = false }
        }
    }

    /// Neues Gespräch: das alte auch im EMS verwerfen.
    public func reset() {
        let id = conversationId
        discardConversation()
        if let id { Task { _ = try? await api.sendRaw("DELETE", "/api/v1/assistant/chat/" + EmsApi.pathEnc(id)) } }
    }

    /// Beim Abmelden: Eine laufende Anfrage endet, nichts bleibt im Speicher.
    public func discardConversation() {
        generation += 1
        sendTask?.cancel()
        sendTask = nil
        sending = false
        messages.removeAll()
        draft = ""
        conversationId = nil
        conversationProvider = nil
    }

    /// Nur für Tests: wartet auf die laufende Anfrage.
    func finishSending() async { await sendTask?.value }
}
