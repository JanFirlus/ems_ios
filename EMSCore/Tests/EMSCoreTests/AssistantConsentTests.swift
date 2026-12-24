import Foundation
import XCTest
@testable import EMSCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// EMS mit Zustimmung im Kleinen: Der Chat antwortet nur mit gültiger Zustimmung, wie es der Server erzwingen muss.
private final class ConsentServer: @unchecked Sendable {
    let transport = FakeTransport()
    private let lock = NSLock()
    private var _version = "1"
    private var _defaultProvider = "a"
    private var _granted: [String: String] = [:]
    private var _supported = true
    private var _linksPresent = true
    private var _statusCode: Int?
    private var _unavailable: String?
    private var _unconfirmed: Set<String> = []

    var version: String { get { lock.withLock { _version } } set { lock.withLock { _version = newValue } } }
    var defaultProvider: String { get { lock.withLock { _defaultProvider } } set { lock.withLock { _defaultProvider = newValue } } }
    var granted: [String: String] { get { lock.withLock { _granted } } set { lock.withLock { _granted = newValue } } }
    var supported: Bool { get { lock.withLock { _supported } } set { lock.withLock { _supported = newValue } } }
    var linksPresent: Bool { get { lock.withLock { _linksPresent } } set { lock.withLock { _linksPresent = newValue } } }
    var unavailableReason: String? { get { lock.withLock { _unavailable } } set { lock.withLock { _unavailable = newValue } } }
    /// Anbieter, deren Bedingungen der Admin nicht bestätigt hat: Das EMS behandelt sie als nicht eingerichtet.
    var unconfirmed: Set<String> { get { lock.withLock { _unconfirmed } } set { lock.withLock { _unconfirmed = newValue } } }
    /// Fehler für alle Abrufe der Zustimmung.
    var failure: Int? { get { lock.withLock { _statusCode } } set { lock.withLock { _statusCode = newValue } } }

    static let chat = "/api/v1/assistant/chat"
    static let consent = "/api/v1/assistant/consent"

    init() {
        transport.on { [unowned self] r in self.reply(r) }
    }

    /// Fragen, die das EMS erreicht haben.
    var chats: [JSONObject] {
        transport.requests.filter { $0.httpMethod == "POST" && $0.url!.path == Self.chat }.map(Self.body)
    }

    static func body(_ r: URLRequest) -> JSONObject { r.httpBody.flatMap { JSONValue.parse($0)?.objectValue } ?? [:] }

    private func reply(_ r: URLRequest) -> FakeTransport.Reply? {
        let body = Self.body(r)
        let provider = body["provider"]?.stringValue ?? ""
        switch (r.httpMethod!, r.url!.path) {
        case ("POST", "/api/v1/auth/refresh"):
            return .init(status: 200, body: #"{"access_token":"t","expires_in":1800,"username":"jan","role":"admin"}"#)
        case ("GET", "/api/v1/assistant/status"):
            return .init(status: 200, body: """
            {"configured":\(unconfirmed.count < 2),"model":"m","default_provider":"\(defaultProvider)","providers":[
            {"id":"a","label":"Anbieter A","configured":\(!unconfirmed.contains("a")),"terms_pending":\(unconfirmed.contains("a")),"model":"m"},
            {"id":"b","label":"Anbieter B","configured":\(!unconfirmed.contains("b")),"terms_pending":\(unconfirmed.contains("b")),"model":"m"}]}
            """)
        case (let method, Self.consent):
            if let failure { return .init(status: failure, body: #"{"detail":"Störung"}"#) }
            guard supported else { return nil }
            if method == "DELETE" { granted = [:]; return .init(status: 204, body: "") }
            if method == "POST" {
                if unconfirmed.contains(provider) { return Self.termsPending }
                guard body["text_version"]?.stringValue == version else { return .init(status: 409, body: #"{"detail":"Text geändert","code":"ai_consent_text_outdated"}"#) }
                granted[provider] = version
                return .init(status: 200, body: "{}")
            }
            return .init(status: 200, body: state)
        case ("POST", Self.chat):
            if unconfirmed.contains(provider) { return Self.termsPending }
            guard !supported || granted[provider] == version else {
                return .init(status: 403, body: #"{"detail":"Zustimmung fehlt","code":"ai_consent_required","provider":"\#(provider)","text_version":"1"}"#)
            }
            return .init(status: 200, body: #"{"conversation_id":"c-\#(provider)","reply":"Antwort","provider":"\#(provider)"}"#)
        default: return nil
        }
    }

    /// 409 wie bei geändertem Text, aber ohne `code`.
    private static let termsPending = FakeTransport.Reply(status: 409, body: #"{"detail":"Ein Admin muss die Bedingungen bestätigen"}"#)

    private var state: String {
        if let unavailableReason {
            return #"{"available":false,"unavailable_reason":"\#(unavailableReason)","providers":[]}"#
        }
        let providers = ["a", "b"].filter { !unconfirmed.contains($0) || granted[$0] != nil }.map { id in
            let state = granted[id].map { $0 == version ? "granted" : "outdated" } ?? "missing"
            let links = linksPresent ? #""privacy_url":"https://\#(id).example/privacy","terms_url":"https://\#(id).example/terms","# : ""
            return #"{"id":"\#(id)","label":"Anbieter \#(id.uppercased())","company":"Firma \#(id)","configured":\#(!unconfirmed.contains(id)),"notes":["Hinweis \#(id)"],\#(links)"state":"\#(state)","consented_at":null}"#
        }
        let available = unconfirmed.count < 2 ? #""available":true"# : #""available":false,"unavailable_reason":"not_configured""#
        return #"{\#(available),"text_version":"\#(version)","title":"Nutzung externer KI-Dienste","paragraphs":["Text \#(version)"],"providers":[\#(providers.joined(separator: ","))]}"#
    }
}

@MainActor
final class AssistantConsentTests: XCTestCase {
    private func start(_ server: ConsentServer) async -> AssistantChat {
        let api = EmsApi(store: InMemorySessionStore(serverUrl: "http://ems.local", refreshToken: "r1"), transport: server.transport)
        let chat = AssistantChat(api: api)
        await chat.reload()
        return chat
    }

    private func notice(_ chat: AssistantChat, file: StaticString = #filePath, line: UInt = #line) throws -> ConsentNotice {
        guard case .needsConsent(let n) = chat.access else {
            XCTFail("Hinweis erwartet: \(chat.access)", file: file, line: line)
            throw CancellationError()
        }
        return n
    }

    func testNothingIsSentBeforeConsent() async throws {
        let server = ConsentServer()
        let api = EmsApi(store: InMemorySessionStore(serverUrl: "http://ems.local", refreshToken: "r1"), transport: server.transport)
        let chat = AssistantChat(api: api)
        XCTAssertEqual(.loading, chat.access)
        chat.send("Schon vor dem Laden")
        await chat.reload()
        let n = try notice(chat)
        XCTAssertEqual("Anbieter A", n.providerLabel)
        XCTAssertEqual("https://a.example/privacy", n.privacyURL.absoluteString)
        XCTAssertEqual("https://a.example/terms", n.termsURL.absoluteString)
        XCTAssertEqual(["Text 1"], n.text.paragraphs)
        XCTAssertEqual(["Hinweis a"], n.notes)
        XCTAssertEqual("Firma a", n.company)
        XCTAssertEqual("Zustimmen und KI-Assistent nutzen", n.text.acceptLabel)
        XCTAssertFalse(n.outdated)
        chat.send("Hallo")
        await chat.finishSending()
        XCTAssertTrue(server.chats.isEmpty)
        XCTAssertTrue(chat.messages.isEmpty)
    }

    func testAcceptStoresShownVersionAndUnlocks() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        XCTAssertEqual(["a": "1"], server.granted)
        XCTAssertEqual(.allowed(providerId: "a"), chat.access)
        chat.send(" Hallo ")
        await chat.finishSending()
        XCTAssertEqual(["Hallo", "Antwort"], chat.messages.map(\.text))
        XCTAssertEqual("a", server.chats.first?["provider"]) // Anbieter immer ausdrücklich
        chat.send("Noch eine")
        await chat.finishSending()
        XCTAssertEqual("c-a", server.chats.last?["conversation_id"])
    }

    func testDeclineKeepsAssistantLocked() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        let n = try notice(chat)
        chat.decline(n)
        XCTAssertEqual(.declined(n), chat.access)
        chat.send("Hallo")
        await chat.finishSending()
        await chat.reload()
        XCTAssertEqual(.declined(n), chat.access)
        XCTAssertTrue(server.chats.isEmpty)
        XCTAssertTrue(server.granted.isEmpty)
        chat.reconsider(n)
        XCTAssertEqual(.needsConsent(n), chat.access)
    }

    func testRevokeLocksAndClearsConversation() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        chat.send("Hallo")
        await chat.finishSending()
        chat.draft = "angefangen"
        try await chat.revoke()
        XCTAssertTrue(server.granted.isEmpty)
        XCTAssertTrue(chat.messages.isEmpty)
        XCTAssertEqual("", chat.draft)
        XCTAssertTrue(chat.consent?.stored.isEmpty == true)
        chat.send("Danach")
        await chat.finishSending()
        XCTAssertEqual(1, server.chats.count)
        // Nach neuer Zustimmung beginnt ein neues Gespräch
        try await chat.accept(notice(chat))
        chat.send("Wieder da")
        await chat.finishSending()
        XCTAssertNil(server.chats.last?["conversation_id"])
    }

    func testReplyAfterRevokeIsDropped() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        server.transport.delay = 30_000_000
        chat.send("Hallo")
        XCTAssertTrue(chat.sending)
        try await chat.revoke()
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(chat.messages.isEmpty)
        XCTAssertFalse(chat.sending)
    }

    func testFailedRevokeIsReported() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        server.failure = 503
        do {
            try await chat.revoke()
            XCTFail("Fehler erwartet")
        } catch let e as ApiException {
            XCTAssertEqual(503, e.code)
        }
        XCTAssertEqual(["a": "1"], server.granted)
        XCTAssertFalse(chat.saving)
    }

    func testProviderChangeNeedsNewConsent() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        chat.send("Hallo")
        await chat.finishSending()
        // Benutzer wählt einen anderen Anbieter
        chat.select("b")
        XCTAssertEqual("Anbieter B", try notice(chat).providerLabel)
        chat.send("An B")
        await chat.finishSending()
        XCTAssertEqual(1, server.chats.count)
        chat.select("a")
        XCTAssertEqual(.allowed(providerId: "a"), chat.access)
        chat.select("b")
        try await chat.accept(notice(chat))
        chat.send("An B")
        await chat.finishSending()
        XCTAssertEqual("b", server.chats.last?["provider"])
        XCTAssertNil(server.chats.last?["conversation_id"]) // Verlauf von A geht nicht an B
    }

    func testOperatorChangingDefaultProviderNeedsNewConsent() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        server.defaultProvider = "b"
        await chat.reload()
        XCTAssertEqual("b", try notice(chat).providerId)
    }

    func testChangedTextNeedsNewConsent() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        let old = try notice(chat)
        try await chat.accept(old)
        server.version = "2"
        await chat.reload()
        XCTAssertEqual("2", try notice(chat).text.version)
        XCTAssertTrue(try notice(chat).outdated)
        XCTAssertEqual(["a"], chat.consent?.stored.map(\.id)) // bleibt widerrufbar
        // Zustimmung zu einem Text, der nicht mehr gilt, schaltet nichts frei
        do {
            try await chat.accept(old)
            XCTFail("Fehler erwartet")
        } catch let e as ApiException {
            XCTAssertEqual(409, e.code)
        }
        XCTAssertEqual("2", try notice(chat).text.version)
    }

    /// Im Web widerrufen, während die App noch offen ist: Das EMS lehnt ab, die App zeigt wieder den Hinweis.
    func testServerRejectionShowsNoticeAndKeepsQuestion() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        try await chat.accept(notice(chat))
        server.granted = [:]
        chat.send("Hallo")
        await chat.finishSending()
        _ = try notice(chat)
        XCTAssertEqual("Hallo", chat.draft)
        XCTAssertTrue(chat.messages.isEmpty)
        XCTAssertFalse(chat.sending)
    }

    /// Admin zieht die Bestätigung zurück, während die App offen ist: 409 ohne `code`, der Text des EMS erscheint.
    func testUnconfirmedProviderShowsServerMessage() async throws {
        let server = ConsentServer()
        let chat = await start(server)
        let n = try notice(chat)
        server.unconfirmed = ["a", "b"]
        do {
            try await chat.accept(n)
            XCTFail("409 erwartet")
        } catch {
            XCTAssertEqual("Ein Admin muss die Bedingungen bestätigen", error.localizedDescription)
        }
        XCTAssertTrue(server.granted.isEmpty)
        XCTAssertEqual(.notConfigured, chat.access)

        server.unconfirmed = []
        await chat.reload()
        try await chat.accept(notice(chat))
        server.unconfirmed = ["a", "b"]
        chat.send("Hallo")
        await chat.finishSending()
        XCTAssertEqual(["Hallo", "Ein Admin muss die Bedingungen bestätigen"], chat.messages.map(\.text))
        XCTAssertEqual(true, chat.messages.last?.isError)

        // Gesperrt, aber die gespeicherte Zustimmung bleibt widerrufbar
        await chat.reload()
        XCTAssertEqual(.notConfigured, chat.access)
        XCTAssertEqual(["a"], chat.consent?.stored.map(\.id))
        try await chat.revoke()
        XCTAssertEqual([], chat.consent?.stored.map(\.id))
    }

    func testOldServerStaysLocked() async {
        let server = ConsentServer()
        server.supported = false
        let chat = await start(server)
        XCTAssertEqual(.serverTooOld, chat.access)
        chat.send("Hallo")
        await chat.finishSending()
        XCTAssertTrue(server.chats.isEmpty)
    }

    func testUnavailableAssistantStaysLocked() async {
        let server = ConsentServer()
        server.granted = ["a": "1"]
        for (reason, access) in [("demo", AssistantAccess.unavailable), ("disabled", .unavailable), ("neu", .unavailable),
                                 ("not_configured", .notConfigured)] {
            server.unavailableReason = reason
            let chat = await start(server)
            XCTAssertEqual(access, chat.access, reason)
            chat.send("Hallo")
            await chat.finishSending()
        }
        XCTAssertTrue(server.chats.isEmpty)
    }

    func testIncompleteNoticeStaysLocked() async {
        let server = ConsentServer()
        server.granted = ["a": "1"]
        server.linksPresent = false
        let chat = await start(server)
        XCTAssertEqual(.noticeIncomplete, chat.access)
        chat.send("Hallo")
        await chat.finishSending()
        XCTAssertTrue(server.chats.isEmpty)
    }

    func testErrorLocksButShortOutageKeepsConfirmedState() async throws {
        let server = ConsentServer()
        server.failure = 503
        let chat = await start(server)
        XCTAssertEqual(.failed("Störung"), chat.access)
        server.failure = nil
        await chat.reload()
        try await chat.accept(notice(chat))
        server.failure = 503
        await chat.reload()
        XCTAssertEqual(.allowed(providerId: "a"), chat.access)
        server.failure = 403
        await chat.reload()
        XCTAssertEqual(.failed("Störung"), chat.access)
    }
}

/// App ohne KI (EMS_AI_ASSISTANT = NO): Die Hilfeseite des Assistenten verschwindet, alles andere bleibt.
final class HelpHidingTests: XCTestCase {
    private let index = HelpIndex(
        sections: [HelpSection(title: "Laden", pages: [HelpPageRef(id: "laden", title: "Laden")]),
                   HelpSection(title: "Einstellungen", pages: [HelpPageRef(id: "assistent", title: "KI-Assistent")])],
        contexts: ["charging": "laden", "assistant": "assistent", "settings/assistant": "assistent"])

    func testHidesPageAndEmptySection() {
        let shown = index.hiding(context: HelpContext.assistant)
        XCTAssertEqual(["Laden"], shown.sections.map(\.title))
        XCTAssertEqual(["charging": "laden"], shown.contexts)
    }

    func testKeepsEverythingOtherwise() {
        XCTAssertEqual(index, index.hiding(context: nil))
        XCTAssertEqual(index, index.hiding(context: "gibt-es-nicht"))
    }
}
