import EMSCore
import SwiftUI

struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let fromUser: Bool
    let text: String
    var meta: String? = nil
    var isError = false
}

/// Gesprächszustand, lebt im AppModel und übersteht Tab-Wechsel.
@MainActor
@Observable
final class ChatState {
    var messages: [ChatMessage] = []
    var conversationId: String?
    var provider: String?
    var sending = false
    var draft = ""
}

/// KI-Assistent (wie AssistantScreen.kt): liest nur, schaltet keine Geräte.
struct AssistantView: View {
    @Environment(AppModel.self) private var model
    private let api: EmsApi
    @State private var status: Loader<AssistantStatus>
    @FocusState private var inputFocused: Bool

    private static let suggestions = [
        "Wie viel PV-Überschuss erwarte ich heute?",
        "Wann ist Strom heute am günstigsten?",
        "Wie steht das Auto und wann wird geladen?",
    ]

    init(api: EmsApi) {
        self.api = api
        _status = State(initialValue: Loader { try await api.get("/api/v1/assistant/status", as: AssistantStatus.self) })
    }

    var body: some View {
        let chat = model.chat
        let st = status.data
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        Muted("Liest nur – schaltet keine Geräte")
                        if st == nil, let e = status.error {
                            ErrorNote(e)
                        } else if let st, !st.configured {
                            Muted("Kein KI-Anbieter eingerichtet. Ein Admin hinterlegt den API-Key im Web-Dashboard unter Einstellungen → KI-Assistent.")
                        } else if chat.messages.isEmpty {
                            Muted("Frag nach Verbrauch, PV, Preisen oder der Ladeplanung, zum Beispiel:")
                            ForEach(Self.suggestions, id: \.self) { s in
                                Button(s) { send(s) }.multilineTextAlignment(.leading)
                            }
                        } else {
                            ForEach(chat.messages) { msg in Bubble(msg: msg).id(msg.id) }
                            if chat.sending {
                                HStack(spacing: 8) {
                                    ProgressView()
                                    Muted("denkt nach …")
                                }
                                .id("sending")
                            }
                        }
                    }
                    .frame(maxWidth: Adaptive.readableWidth)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: chat.messages.count) { _, _ in scrollDown(proxy, chat) }
                .onChange(of: chat.sending) { _, _ in scrollDown(proxy, chat) }
            }
            Divider()
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Frage ans EMS …", text: Binding(get: { chat.draft }, set: { chat.draft = $0 }), axis: .vertical)
                    .lineLimit(1...5)
                    .focused($inputFocused)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(EmsColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .disabled(st?.configured == false)
                Button {
                    send(chat.draft)
                } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.largeTitle)
                }
                .disabled(chat.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chat.sending
                          || st?.configured == false)
                .accessibilityLabel("Senden")
            }
            .frame(maxWidth: Adaptive.readableWidth)
            .padding(12)
            .frame(maxWidth: .infinity)
        }
        .background(EmsColor.background.ignoresSafeArea())
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                if let st { providerPicker(st, chat) }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    reset()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .disabled(chat.messages.isEmpty || chat.sending)
                .accessibilityLabel("Neues Gespräch")
            }
        }
        .task { await status.reload() }
    }

    private func scrollDown(_ proxy: ScrollViewProxy, _ chat: ChatState) {
        withAnimation {
            if chat.sending {
                proxy.scrollTo("sending", anchor: .bottom)
            } else if let last = chat.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    @ViewBuilder
    private func providerPicker(_ st: AssistantStatus, _ chat: ChatState) -> some View {
        let configured = st.providers.filter(\.configured)
        if configured.count >= 2 {
            let current = configured.first { $0.id == (chat.provider ?? st.defaultProvider) } ?? configured[0]
            Menu(current.label) {
                ForEach(configured, id: \.id) { p in
                    Button("\(p.label) · \(p.model)") {
                        if p.id != current.id {
                            chat.provider = p.id
                            // Gesprächsverlauf ist pro Anbieter – neu beginnen.
                            chat.conversationId = nil
                        }
                    }
                }
            }
        }
    }

    private func send(_ text: String) {
        let chat = model.chat
        let message = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if message.isEmpty || chat.sending { return }
        chat.messages.append(ChatMessage(fromUser: true, text: message))
        chat.draft = ""
        chat.sending = true
        let request = ChatRequest(message: message, conversationId: chat.conversationId, provider: chat.provider)
        Task {
            do {
                let reply: ChatReply = try await api.send("POST", "/api/v1/assistant/chat", body: request)
                chat.conversationId = reply.conversationId
                let meta = [
                    reply.providerLabel.isEmpty ? nil : reply.providerLabel,
                    reply.toolsUsed.isEmpty ? nil : "\(reply.toolsUsed.count) Abfragen",
                    reply.newConversation ? "neues Gespräch" : nil,
                ].compactMap { $0 }.joined(separator: " · ")
                chat.messages.append(ChatMessage(fromUser: false, text: reply.reply, meta: meta.isEmpty ? nil : meta))
            } catch {
                chat.messages.append(ChatMessage(fromUser: false, text: error.localizedDescription, isError: true))
            }
            chat.sending = false
        }
    }

    private func reset() {
        let chat = model.chat
        let id = chat.conversationId
        chat.messages.removeAll()
        chat.conversationId = nil
        if let id {
            Task { _ = try? await api.sendRaw("DELETE", "/api/v1/assistant/chat/" + EmsApi.pathEnc(id)) }
        }
    }
}

private struct Bubble: View {
    let msg: ChatMessage

    var body: some View {
        let color: Color = msg.isError ? EmsColor.error.opacity(0.15)
            : (msg.fromUser ? EmsColor.primary.opacity(0.18) : EmsColor.surfaceHigh)
        HStack {
            if msg.fromUser { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 4) {
                Text(msg.text).font(.subheadline).textSelection(.enabled)
                if let meta = msg.meta {
                    Text(meta).font(.caption2).foregroundStyle(EmsColor.muted)
                }
            }
            .padding(12)
            .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if !msg.fromUser { Spacer(minLength: 40) }
        }
    }
}
