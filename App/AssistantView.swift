// Nur mit EMS_AI_ASSISTANT = YES (project.yml)
#if AI_ASSISTANT
import EMSCore
import SwiftUI

/// KI-Assistent (wie AssistantScreen.kt): liest nur, schaltet keine Geräte. Ohne Zustimmung des Benutzers steht
/// hier der Hinweis statt des Chats, siehe AssistantChat.access.
struct AssistantView: View {
    @Environment(AppModel.self) private var model

    private static let suggestions = [
        "Wie viel PV-Überschuss erwarte ich heute?",
        "Wann ist Strom heute am günstigsten?",
        "Wie steht das Auto und wann wird geladen?",
    ]

    private var allowed: Bool {
        if case .allowed = model.assistant.access { return true }
        return false
    }

    private enum Stage { case notice, declined, conversation, other }

    private var stage: Stage {
        switch model.assistant.access {
        case .needsConsent: .notice
        case .declined: .declined
        case .allowed: .conversation
        default: .other
        }
    }

    var body: some View {
        let chat = model.assistant
        VStack(spacing: 0) {
            providerPicker(chat)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) { content(chat) }
                        .frame(maxWidth: Adaptive.readableWidth)
                        .padding(16)
                        .frame(maxWidth: .infinity)
                }
                // Hinweis, Ablehnung und Gespräch sind verschieden lang: jede Ansicht beginnt oben, nicht an der alten Stelle
                .id(stage)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: chat.messages.count) { _, _ in scrollDown(proxy, chat) }
                .onChange(of: chat.sending) { _, _ in scrollDown(proxy, chat) }
            }
            if allowed {
                Divider()
                inputBar(chat)
            }
        }
        .background(EmsColor.background.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if allowed {
                    Button {
                        chat.reset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .disabled(chat.messages.isEmpty || chat.sending)
                    .accessibilityLabel("Neues Gespräch")
                }
            }
        }
        .task { await chat.reload() }
    }

    @ViewBuilder
    private func content(_ chat: AssistantChat) -> some View {
        switch chat.access {
        case .loading:
            ProgressView().frame(maxWidth: .infinity)
        case .failed(let message):
            ErrorNote(message)
            Button("Erneut versuchen") { Task { await chat.reload() } }.buttonStyle(.bordered)
        case .notConfigured:
            Muted("Kein KI-Anbieter eingerichtet. Ein Admin hinterlegt den API-Key im Web-Dashboard unter Einstellungen → KI-Assistent.")
        case .unavailable:
            Muted("Der KI-Assistent ist auf diesem EMS nicht verfügbar.")
        case .serverTooOld:
            NoteBox(text: "Der KI-Assistent braucht ein Update deines EMS. Diese Version kann deine Zustimmung zur Nutzung "
                + "externer KI-Dienste noch nicht speichern.", tint: EmsColor.amber)
        case .noticeIncomplete:
            NoteBox(text: "Dein EMS liefert keine vollständigen Angaben zum KI-Anbieter. Bis dahin bleibt der KI-Assistent gesperrt.",
                    tint: EmsColor.amber)
        case .needsConsent(let notice):
            ConsentCard(notice: notice)
        case .declined(let notice):
            SectionCard("KI-Assistent gesperrt") {
                Muted("Du hast der Nutzung externer KI-Dienste nicht zugestimmt. Es werden keine Daten an \(notice.providerLabel) "
                    + "übertragen. Alle anderen Funktionen kannst du weiter uneingeschränkt nutzen.")
                Button("Hinweis erneut ansehen") { chat.reconsider(notice) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("consent.reconsider")
            }
        case .allowed:
            conversation(chat)
        }
    }

    @ViewBuilder
    private func conversation(_ chat: AssistantChat) -> some View {
        Muted("Liest nur – schaltet keine Geräte")
        if chat.messages.isEmpty {
            Muted("Frag nach Verbrauch, PV, Preisen oder der Ladeplanung, zum Beispiel:")
            ForEach(Self.suggestions, id: \.self) { s in
                Button(s) { chat.send(s) }.multilineTextAlignment(.leading)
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

    private func inputBar(_ chat: AssistantChat) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Frage ans EMS …", text: Binding(get: { chat.draft }, set: { chat.draft = $0 }), axis: .vertical)
                .lineLimit(1...5)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(EmsColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityIdentifier("assistant.input")
            Button {
                chat.send(chat.draft)
            } label: {
                Image(systemName: "arrow.up.circle.fill").font(.largeTitle)
            }
            .disabled(chat.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chat.sending)
            .accessibilityLabel("Senden")
        }
        .frame(maxWidth: Adaptive.readableWidth)
        .padding(12)
        .frame(maxWidth: .infinity)
    }

    private func scrollDown(_ proxy: ScrollViewProxy, _ chat: AssistantChat) {
        withAnimation {
            if chat.sending {
                proxy.scrollTo("sending", anchor: .bottom)
            } else if let last = chat.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    /// Auch vor der Zustimmung: Sie gilt je Anbieter, der Hinweis wechselt mit. Nicht in der Navigationsleiste:
    /// Dort ließ sich das Menü in den Oberflächentests auf iPhone und iPad nicht antippen (Ursache ungeklärt).
    @ViewBuilder
    private func providerPicker(_ chat: AssistantChat) -> some View {
        let configured = chat.configuredProviders
        if configured.count >= 2, let current = chat.provider {
            PickerRow(label: "KI-Anbieter", current: current.label, options: configured,
                      optionLabel: { "\($0.label) · \($0.model)" }, enabled: !chat.sending && !chat.saving) { chat.select($0.id) }
                .font(.subheadline)
                .frame(maxWidth: Adaptive.readableWidth)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
            Divider()
        }
    }
}

/// Hinweis vor der ersten Nutzung. Beide Knöpfe sind gleich gestaltet, damit keiner bevorzugt wirkt.
private struct ConsentCard: View {
    @Environment(AppModel.self) private var model
    let notice: ConsentNotice

    var body: some View {
        let chat = model.assistant
        SectionCard {
            Text(notice.text.title).font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
            if notice.outdated {
                NoteBox(text: "Der Hinweis hat sich geändert. Bitte entscheide neu.", tint: EmsColor.amber)
            }
            ForEach(Array(notice.text.paragraphs.enumerated()), id: \.offset) { _, p in paragraph(p) }
            Divider()
            KeyValue("KI-Anbieter", notice.providerLabel)
            if let company = notice.company { KeyValue("Unternehmen", company) }
            ForEach(Array(notice.notes.enumerated()), id: \.offset) { _, note in paragraph(note) }
            link("Datenschutzbestimmungen", notice.privacyURL)
            link("Nutzungsbedingungen", notice.termsURL)
            Divider()
            Group {
                Button {
                    model.run(nil) { try await chat.accept(notice) }
                } label: {
                    label(notice.text.acceptLabel)
                }
                .accessibilityIdentifier("consent.accept")
                Button {
                    chat.decline(notice)
                } label: {
                    label(notice.text.declineLabel)
                }
                .accessibilityIdentifier("consent.decline")
            }
            .buttonStyle(.bordered)
            .disabled(chat.saving)
        }
    }

    private func paragraph(_ text: String) -> some View {
        Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
    }

    private func label(_ text: String) -> some View {
        Text(text).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 30)
    }

    private func link(_ title: String, _ url: URL) -> some View {
        Link("\(title) von \(notice.providerLabel) ↗", destination: url)
            .font(.subheadline)
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44)
    }
}

/// Konto → Datenschutz: gespeicherte Zustimmungen zeigen und widerrufen.
struct PrivacyCard: View {
    @Environment(AppModel.self) private var model
    @State private var confirm = false

    var body: some View {
        let chat = model.assistant
        let stored = chat.consent?.stored ?? []
        SectionCard("Datenschutz") {
            Text("Zustimmung zum KI-Assistenten").font(.subheadline.weight(.semibold))
            if !stored.isEmpty {
                ForEach(stored) { p in
                    KeyValue(p.label.isEmpty ? p.id : p.label, Self.describe(p))
                }
                Muted("Ohne Zustimmung ist der KI-Assistent für dich gesperrt. Alle anderen Funktionen bleiben verfügbar.")
                Button("Zustimmung widerrufen") { confirm = true }
                    .buttonStyle(.bordered)
                    .tint(EmsColor.error)
                    .disabled(chat.saving)
                    .accessibilityIdentifier("consent.revoke")
            } else {
                switch chat.access {
                case .loading: ProgressView()
                case .failed(let message): Muted(message)
                case .serverTooOld: Muted("Dein EMS kann Zustimmungen noch nicht speichern. Der KI-Assistent bleibt bis zum Update gesperrt.")
                case .notConfigured, .unavailable: Muted("Der KI-Assistent ist auf diesem EMS nicht verfügbar.")
                default: Muted("Keine Zustimmung erteilt. Der KI-Assistent ist für dich gesperrt, es werden keine Daten an einen KI-Anbieter übertragen.")
                }
            }
        }
        .alert("Zustimmung widerrufen?", isPresented: $confirm) {
            Button("Widerrufen", role: .destructive) {
                model.run("Zustimmung widerrufen") { try await chat.revoke() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der KI-Assistent wird gesperrt und dein Gesprächsverlauf im EMS gelöscht. Für bereits an den KI-Anbieter "
                + "übermittelte Daten gelten dessen Löschregelungen.")
        }
    }

    private static func describe(_ p: ConsentProvider) -> String {
        let date = EMSTime.parse(p.consentedAt)?.formatted(date: .numeric, time: .shortened)
        let given = date.map { "zugestimmt am \($0)" } ?? "zugestimmt"
        return p.consent == .outdated ? given + ", nicht mehr gültig" : given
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
#endif
