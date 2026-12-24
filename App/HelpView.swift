import EMSCore
import SwiftUI

/// "?" in der Navigationsleiste: öffnet die Hilfe zum Bereich.
struct HelpButton: View {
    @Environment(AppModel.self) private var model
    let context: String?

    var body: some View {
        Button {
            model.openHelp(context)
        } label: {
            Image(systemName: "questionmark.circle")
        }
        .accessibilityLabel("Hilfe")
    }
}

/// Benutzer-Hilfe aus dem EMS (GET /api/v1/help, wie HelpScreen.kt). Zeigt nur Seiten zu
/// eingeschalteten Funktionen und zur eigenen Rolle, das filtert das EMS.
struct HelpView: View {
    @Environment(\.dismiss) private var dismiss
    private let api: EmsApi
    private let context: String?
    @State private var index: Loader<HelpIndex>
    /// Verlauf: nil = Inhaltsverzeichnis, sonst Seiten-ID
    @State private var history: [String?] = []
    @State private var current: String?
    @State private var resolvedContext = false
    @State private var query = ""

    init(api: EmsApi, context: String?) {
        self.api = api
        self.context = context
        _index = State(initialValue: Loader { try await api.get("/api/v1/help", as: HelpIndex.self) })
    }

    var body: some View {
        NavigationStack {
            ScreenList(onRefresh: { await index.reload() }) {
                content
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hilfe durchsuchen …")
            .navigationTitle("Hilfe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !history.isEmpty {
                        Button {
                            back()
                        } label: {
                            Image(systemName: "chevron.left")
                        }
                        .accessibilityLabel("Zurück")
                    }
                }
                ToolbarItemGroup(placement: .confirmationAction) {
                    if current != nil {
                        Button {
                            open(nil)
                        } label: {
                            Image(systemName: "list.bullet")
                        }
                        .accessibilityLabel("Inhaltsverzeichnis")
                    }
                    Button("Fertig") { dismiss() }
                }
            }
            .environment(\.openURL, OpenURLAction { url in
                if url.scheme == HelpText.scheme, let id = HelpText.pageId(url) {
                    open(id)
                    return .handled
                }
                return .systemAction
            })
        }
        .task {
            await index.reload()
            if !resolvedContext, let data = index.data {
                resolvedContext = true
                current = context.flatMap { data.contexts[$0] }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        let q = query.trimmingCharacters(in: .whitespaces)
        if let all = index.data {
            // Funktionen, die diese App nicht enthält, auch in der Hilfe weglassen
            let data = all.hiding(context: AppModel.excludedFeature)
            let hidden = AppModel.excludedFeature.flatMap { all.contexts[$0] }.map { [$0] } ?? []
            if !q.isEmpty {
                HelpSearchResults(api: api, query: q, hidden: hidden, onOpen: open).fullRow()
            } else if let current {
                HelpPageView(api: api, id: current, hidden: hidden, onOpen: open).id(current).fullRow()
            } else {
                HelpToc(index: data, onOpen: open)
            }
        } else if let error = index.error {
            ErrorNote("Hilfe konnte nicht geladen werden: \(error). Ältere EMS-Versionen haben noch keine Hilfe.").fullRow(maxWidth: nil)
        } else {
            Muted("Wird geladen …").fullRow()
        }
    }

    private func open(_ id: String?) {
        query = ""
        if id == current { return }
        history.append(current)
        current = id
    }

    private func back() {
        if let last = history.popLast() { current = last }
    }
}

private struct HelpToc: View {
    let index: HelpIndex
    let onOpen: (String) -> Void

    var body: some View {
        if index.sections.isEmpty { Muted("Keine Hilfeseiten vorhanden.").fullRow() }
        ForEach(Array(index.sections.enumerated()), id: \.offset) { _, section in
            SectionCard(section.title) {
                ForEach(section.pages, id: \.id) { page in
                    Button {
                        onOpen(page.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(page.title).foregroundStyle(EmsColor.primary)
                            if !page.summary.isEmpty {
                                Text(page.summary).font(.caption).foregroundStyle(EmsColor.muted)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .card(weight: Double(section.pages.count) + 1)
        }
    }
}

private struct HelpSearchResults: View {
    let api: EmsApi
    let query: String
    let hidden: [String]
    let onOpen: (String) -> Void
    @State private var result: HelpSearch?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let error { ErrorNote(error) }
            if let hits = result?.results.filter({ !hidden.contains($0.id) }) {
                if hits.isEmpty {
                    Muted("Nichts gefunden. Andere Begriffe versuchen oder im Inhaltsverzeichnis schauen.")
                }
                ForEach(hits, id: \.id) { hit in
                    Button {
                        onOpen(hit.id)
                    } label: {
                        SectionCard {
                            Text(hit.title).font(.headline).foregroundStyle(EmsColor.primary)
                            Muted(hit.section)
                            Text(hit.snippet).font(.subheadline).multilineTextAlignment(.leading)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Muted("Suche …")
            }
        }
        .task(id: query) {
            // erst nach dem Tippen suchen
            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }
            do {
                let q = query.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? query
                result = try await api.get("/api/v1/help/search?q=" + q, as: HelpSearch.self)
                error = nil
            } catch is CancellationError {
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

private struct HelpPageView: View {
    let api: EmsApi
    let id: String
    let hidden: [String]
    let onOpen: (String) -> Void
    @State private var page: HelpPage?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let error {
                ErrorNote(error)
            } else if let p = page {
                Muted(p.section)
                Text(p.title).font(.title2.weight(.semibold))
                MarkdownBlocks(blocks: HelpMarkdown.parse(p.markdown), hidden: p.hiddenLinks + hidden)
                let related = p.related.filter { !hidden.contains($0.id) }
                if !related.isEmpty {
                    Divider()
                    Text("Siehe auch").font(.headline)
                    ForEach(related, id: \.id) { r in
                        Button(r.title) { onOpen(r.id) }
                            .foregroundStyle(EmsColor.primary)
                    }
                }
            } else {
                Muted("Wird geladen …")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task {
            do {
                page = try await api.get("/api/v1/help/" + EmsApi.pathEnc(id), as: HelpPage.self)
            } catch let e as ApiException where e.code == 404 {
                error = "Diese Hilfeseite gibt es für dein EMS nicht (Funktion abgeschaltet oder nicht freigegeben)."
            } catch is CancellationError {
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

/// Auch für die Rechtstexte (LegalView).
struct MarkdownBlocks: View {
    let blocks: [HelpMarkdown.Block]
    let hidden: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                blockView(block)
            }
        }
    }

    private func inline(_ text: String) -> Text { Text(HelpText.attributed(text, hidden: hidden)) }

    private func blockView(_ block: HelpMarkdown.Block) -> AnyView {
        switch block {
        case .heading(let level, let text):
            return AnyView(inline(text).font(level <= 2 ? .title3.weight(.semibold) : .headline).padding(.top, 8))
        case .paragraph(let text):
            return AnyView(inline(text).font(.subheadline))
        case .list(let ordered, let items):
            return AnyView(VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(ordered ? "\(i + 1)." : "•").font(.subheadline).frame(minWidth: 22, alignment: .leading)
                        inline(item).font(.subheadline)
                    }
                }
            })
        case .table(let header, let rows):
            let all = [header] + rows
            return AnyView(ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(all.enumerated()), id: \.offset) { r, cells in
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(Array(cells.enumerated()), id: \.offset) { c, cell in
                                inline(cell)
                                    .font(r == 0 ? .subheadline.weight(.semibold) : .subheadline)
                                    .foregroundStyle(r == 0 ? EmsColor.muted : EmsColor.onBackground)
                                    .frame(minWidth: 90, maxWidth: c == 0 ? 160 : 240, alignment: .leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.vertical, 4)
                        if r < all.count - 1 { Divider() }
                    }
                }
            })
        case .note(let inner):
            return AnyView(MarkdownBlocks(blocks: inner, hidden: hidden)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 12, style: .continuous)))
        case .code(let text):
            return AnyView(ScrollView(.horizontal, showsIndicators: false) {
                Text(text).font(.system(.caption, design: .monospaced)).padding(12)
            }
            .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 8, style: .continuous)))
        }
    }
}

/// Inline-Markdown der Hilfe als AttributedString; Hilfe-Links zeigen auf emshelp://<id>.
enum HelpText {
    static let scheme = "emshelp"

    static func pageURL(_ id: String) -> URL? {
        var c = URLComponents()
        c.scheme = scheme
        c.host = "page"
        c.queryItems = [URLQueryItem(name: "id", value: id)]
        return c.url
    }

    static func pageId(_ url: URL) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "id" }?.value
    }

    static func attributed(_ text: String, hidden: [String]) -> AttributedString {
        var out = AttributedString()
        for span in HelpMarkdown.spans(text, hidden: hidden) {
            switch span {
            case .plain(let t):
                out += AttributedString(t)
            case .bold(let t):
                var a = AttributedString(t)
                a.inlinePresentationIntent = .stronglyEmphasized
                out += a
            case .italic(let t):
                var a = AttributedString(t)
                a.inlinePresentationIntent = .emphasized
                out += a
            case .inlineCode(let t):
                var a = AttributedString(t)
                a.inlinePresentationIntent = .code
                out += a
            case .link(let t, let target):
                let helpId = span.helpId
                var a = AttributedString(helpId != nil ? t : t + " ↗")
                a.link = helpId.flatMap { pageURL($0) } ?? URL(string: target)
                a.foregroundColor = EmsColor.primary
                a.underlineStyle = Text.LineStyle.single
                out += a
            }
        }
        return out
    }
}
