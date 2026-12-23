import EMSCore
import SwiftUI
import UIKit

/// Rechtstexte aus Legal/*.md (wie LegalScreen.kt). Sie liegen in der App, damit sie ohne Anmeldung und ohne
/// Internet erreichbar sind und zur installierten Version passen.
enum LegalDoc: String, CaseIterable, Identifiable {
    case imprint = "impressum"
    case privacy = "datenschutz"
    case terms = "nutzungsbedingungen"
    case safety = "sicherheit"
    case licenses = "lizenzen"
    case support = "support"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .imprint: return "Impressum"
        case .privacy: return "Datenschutzerklärung"
        case .terms: return "Nutzungs- und Lizenzbedingungen"
        case .safety: return "Sicherheits- und Betriebshinweise"
        case .licenses: return "Open-Source-Lizenzen"
        case .support: return "Support und Kontakt"
        }
    }

    /// Für die Linkzeile unter der Anmeldung.
    var shortTitle: String {
        switch self {
        case .imprint: return "Impressum"
        case .privacy: return "Datenschutz"
        case .terms: return "Nutzung und Lizenz"
        case .safety: return "Sicherheit"
        case .licenses: return "Open Source"
        case .support: return "Support"
        }
    }

    /// Öffentliche Fassung, nur wenn die Seite wirklich online ist.
    var webURL: URL? {
        self == .imprint ? URL(string: "https://\(Provider.website)/impressum.html") : nil
    }

    var icon: String {
        switch self {
        case .imprint: return "building.2"
        case .privacy: return "hand.raised"
        case .terms: return "doc.text"
        case .safety: return "exclamationmark.triangle"
        case .licenses: return "chevron.left.forwardslash.chevron.right"
        case .support: return "envelope"
        }
    }

    var markdown: String? {
        Bundle.main.url(forResource: rawValue, withExtension: "md").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }
}

enum AppInfo {
    static var version: String { value("CFBundleShortVersionString") }
    static var build: String { value("CFBundleVersion") }

    private static func value(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "?"
    }
}

/// Konto → Rechtliches: alle Dokumente, darunter Version und Buildnummer.
struct LegalCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SectionCard("Rechtliches") {
            ForEach(LegalDoc.allCases) { doc in
                Button {
                    model.legal = doc
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: doc.icon).foregroundStyle(EmsColor.primary).frame(width: 28)
                            .accessibilityHidden(true)
                        Text(doc.title).foregroundStyle(EmsColor.onBackground).multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(EmsColor.muted)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("legal.\(doc.rawValue)")
                Divider()
            }
            KeyValue("App-Version", AppInfo.version)
            KeyValue("Buildnummer", AppInfo.build)
        }
    }
}

/// Alle Rechtstexte unter der Anmeldung, damit sie ohne Konto lesbar sind.
struct LegalLinks: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        FlowLayout(spacing: 20) {
            ForEach(LegalDoc.allCases) { doc in
                Button(doc.shortTitle) { model.legal = doc }
                    .font(.subheadline)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("login.\(doc.rawValue)")
            }
        }
    }
}

struct LegalView: View {
    @Environment(\.dismiss) private var dismiss
    let doc: LegalDoc

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Lange Titel passen auf dem iPhone nicht in die Leiste
                    Text(doc.title).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                    if doc == .support { SupportContacts() }
                    if let text = doc.markdown {
                        MarkdownBlocks(blocks: HelpMarkdown.parse(text), hidden: []).textSelection(.enabled)
                        if let url = doc.webURL { Link("Im Web ansehen ↗", destination: url).font(.subheadline) }
                    } else {
                        ErrorNote("Der Text konnte nicht geladen werden. Du bekommst ihn unter \(Provider.email).")
                    }
                }
                .frame(maxWidth: Adaptive.readableWidth, alignment: .leading)
                .padding(Adaptive.padding)
                .frame(maxWidth: .infinity)
            }
            .background(EmsColor.background.ignoresSafeArea())
            .navigationTitle("Rechtliches")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } }
            }
        }
        .tint(EmsColor.primary)
    }
}

/// Kontakt des Anbieters, gleiche Angaben wie in Legal/impressum.md.
enum Provider {
    static let email = "info@webservice-firlus.de"
    static let phone = "+49 1523 1383872"
    static let website = "webservice-firlus.de"

    /// Entwurf mit den Angaben, nach denen der Support sonst fragen müsste. Der Nutzer sieht sie vor dem Senden.
    @MainActor static var mailURL: URL? {
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = email
        c.queryItems = [
            URLQueryItem(name: "subject", value: "EMS-App: Support"),
            URLQueryItem(name: "body", value: "\n\n---\nApp \(AppInfo.version) (\(AppInfo.build))\n"
                + "iOS \(UIDevice.current.systemVersion)\n\(LoginView.deviceName())"),
        ]
        return c.url
    }
}

private struct SupportContacts: View {
    @Environment(\.openURL) private var openURL
    @State private var note: String?

    var body: some View {
        SectionCard {
            row("E-Mail schreiben", Provider.email, icon: "envelope", url: Provider.mailURL)
            Divider()
            row("Anrufen", Provider.phone, icon: "phone",
                url: URL(string: "tel:" + Provider.phone.replacingOccurrences(of: " ", with: "")))
            Divider()
            row("Website öffnen", Provider.website, icon: "globe", url: URL(string: "https://\(Provider.website)/"))
            if let note { Muted(note) }
        }
    }

    private func row(_ title: String, _ value: String, icon: String, url: URL?) -> some View {
        Button {
            guard let url else { return }
            openURL(url) { opened in
                // z. B. iPad ohne Telefon oder keine Mail-App eingerichtet
                guard !opened else { return }
                UIPasteboard.general.string = value
                note = "\(value) wurde kopiert, auf diesem Gerät gibt es dafür keine passende App."
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(EmsColor.primary).frame(width: 28).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(EmsColor.primary)
                    Text(value).font(.subheadline).foregroundStyle(EmsColor.muted)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
