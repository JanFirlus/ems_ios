import EMSCore
import SwiftUI
import UIKit

/// Zwei-Faktor-Anmeldung (TOTP) einrichten und verwalten, gleiche API wie das Web-Dashboard.
/// Auf dem iPhone selbst lässt sich kein QR-Code scannen: otpauth-Link an die
/// Authenticator-App übergeben oder Schlüssel kopieren.
struct TwoFactorCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    private let api: EmsApi
    @State private var status: Loader<TwoFactorStatus>

    @State private var setup: TwoFactorSetup?
    @State private var codes: [String]?
    @State private var password = ""
    @State private var code = ""
    @State private var busy = false
    @State private var error: String?
    /// "regen" | "disable"
    @State private var panel: String?

    init(api: EmsApi) {
        self.api = api
        _status = State(initialValue: Loader { try await api.get("/api/v1/auth/me/2fa", as: TwoFactorStatus.self) })
    }

    var body: some View {
        let st = status.data
        SectionCard("Zwei-Faktor-Anmeldung", trailing: {
            Text(st?.enabled == true ? "aktiv" : (st == nil ? "–" : "aus"))
                .font(.subheadline)
                .foregroundStyle(st?.enabled == true ? EmsColor.green : EmsColor.muted)
        }) {
            if let e = status.error { ErrorNote(e) }
            if let st, st.required, !st.enabled {
                ErrorNote("Für deine Rolle Pflicht. Bis sie eingerichtet ist, sind Einstellungen und Verwaltung gesperrt.")
            }
            if let codes {
                codesView(codes)
            } else if let setup {
                setupView(setup)
            } else if let st, st.enabled {
                enabledView(st)
            } else if st != nil {
                Muted("Beim Anmelden wird zusätzlich zum Passwort ein 6-stelliger Code aus einer "
                    + "Authenticator-App abgefragt. Funktioniert ohne Internet. Angemeldete Geräte bleiben "
                    + "angemeldet, der Code wird nur bei einer neuen Anmeldung gebraucht.")
                passwordField
                if let error { ErrorNote(error) }
                Button("Einrichten") {
                    action {
                        let data = try await api.sendRaw("POST", "/api/v1/auth/me/2fa/setup", body: ["password": .string(password)])
                        setup = try EmsApi.decoder.decode(TwoFactorSetup.self, from: data)
                        password = ""
                        code = ""
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || password.isEmpty)
            }
        }
        .task { await status.reload() }
    }

    @ViewBuilder
    private func codesView(_ codes: [String]) -> some View {
        let text = "Wiederherstellungscodes EMS, je einmal nutzbar:\n\n" + codes.joined(separator: "\n")
        Text("Wiederherstellungscodes jetzt sichern").font(.subheadline.weight(.semibold))
        Muted("Jeder Code funktioniert genau einmal statt des App-Codes, z. B. wenn das Handy weg ist. "
            + "Sie werden nur jetzt angezeigt.")
        Text(codes.joined(separator: "\n"))
            .font(.system(.body, design: .monospaced))
            .textSelection(.enabled)
        HStack(spacing: 8) {
            Button("Kopieren") {
                UIPasteboard.general.string = text
                model.notify("Codes kopiert")
            }
            .buttonStyle(.bordered)
            ShareLink("Teilen", item: text)
                .buttonStyle(.bordered)
        }
        Button("Gesichert") {
            self.codes = nil
            Task { await status.reload() }
        }
        .buttonStyle(.borderedProminent)
    }

    @ViewBuilder
    private func setupView(_ pending: TwoFactorSetup) -> some View {
        Muted("1. Schlüssel in die Authenticator-App übernehmen (Passwörter-App, 2FAS, Google/Microsoft "
            + "Authenticator, Bitwarden …). 2. Den angezeigten 6-stelligen Code eintragen.")
        Button("In Authenticator-App öffnen") {
            guard let url = URL(string: pending.otpauthUri) else { return }
            openURL(url) { accepted in
                if !accepted { model.notify("Keine Authenticator-App gefunden – Schlüssel kopieren und dort von Hand eingeben") }
            }
        }
        .buttonStyle(.borderedProminent)
        Muted("Oder von Hand (zeitbasiert, \(pending.digits) Ziffern, \(pending.period) s):")
        Text(Self.chunked(pending.secret))
            .font(.system(.body, design: .monospaced))
            .textSelection(.enabled)
        Button("Schlüssel kopieren") {
            UIPasteboard.general.string = pending.secret
            model.notify("Schlüssel kopiert")
        }
        codeField("Code aus der App")
        if let error { ErrorNote(error) }
        HStack(spacing: 8) {
            Button("Aktivieren") {
                action {
                    var payload: JSONObject = ["code": .string(code.trimmingCharacters(in: .whitespaces))]
                    if let refresh = api.refreshToken { payload["refresh_token"] = .string(refresh) }
                    let data = try await api.sendRaw("POST", "/api/v1/auth/me/2fa/enable", body: payload)
                    let res = try EmsApi.decoder.decode(RecoveryCodes.self, from: data)
                    setup = nil
                    code = ""
                    codes = res.recoveryCodes
                    await status.reload()
                    model.notify("Zwei-Faktor-Anmeldung aktiv. Andere Geräte wurden abgemeldet.")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(busy || code.count < 6)
            Button("Abbrechen") {
                setup = nil
                code = ""
                error = nil
            }
        }
    }

    @ViewBuilder
    private func enabledView(_ st: TwoFactorStatus) -> some View {
        Muted("Beim Anmelden wird zusätzlich ein Code abgefragt. Noch \(st.recoveryCodesLeft) von 10 "
            + "Wiederherstellungscodes übrig.")
        HStack(spacing: 8) {
            Button("Neue Codes") {
                panel = panel == "regen" ? nil : "regen"
                error = nil
            }
            .buttonStyle(.bordered)
            if !st.required {
                Button("Abschalten") {
                    panel = panel == "disable" ? nil : "disable"
                    error = nil
                }
                .buttonStyle(.bordered)
            }
        }
        if panel == "disable" { passwordField }
        if panel != nil {
            codeField("Code aus der App oder Wiederherstellungscode", letters: true)
            if let error { ErrorNote(error) }
        }
        if panel == "regen" {
            Button("Neue Wiederherstellungscodes erzeugen") {
                action {
                    let data = try await api.sendRaw("POST", "/api/v1/auth/me/2fa/recovery-codes",
                                                     body: ["code": .string(code.trimmingCharacters(in: .whitespaces))])
                    let res = try EmsApi.decoder.decode(RecoveryCodes.self, from: data)
                    code = ""
                    panel = nil
                    codes = res.recoveryCodes
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(busy || code.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        if panel == "disable" {
            Button("Zwei-Faktor-Anmeldung abschalten", role: .destructive) {
                action {
                    _ = try await api.sendRaw("POST", "/api/v1/auth/me/2fa/disable", body: [
                        "password": .string(password),
                        "code": .string(code.trimmingCharacters(in: .whitespaces)),
                    ])
                    password = ""
                    code = ""
                    panel = nil
                    await status.reload()
                    model.notify("Zwei-Faktor-Anmeldung abgeschaltet")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(EmsColor.error)
            .disabled(busy || code.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)
        }
    }

    private var passwordField: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Passwort zur Bestätigung").font(.caption.weight(.medium)).foregroundStyle(EmsColor.muted)
            SecureField("", text: $password)
                .textContentType(.password)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }

    private func codeField(_ label: String, letters: Bool = false) -> some View {
        LabeledField(label: label,
                     text: Binding(get: { code }, set: { code = String($0.prefix(32)) }),
                     keyboard: letters ? .asciiCapable : .numberPad)
    }

    static func chunked(_ s: String) -> String {
        var out: [String] = []
        var rest = Substring(s)
        while !rest.isEmpty {
            out.append(String(rest.prefix(4)))
            rest = rest.dropFirst(4)
        }
        return out.joined(separator: " ")
    }

    private func action(_ block: @escaping () async throws -> Void) {
        if busy { return }
        busy = true
        error = nil
        Task {
            do {
                try await block()
            } catch is CancellationError {
            } catch {
                self.error = error.localizedDescription
            }
            busy = false
        }
    }
}
