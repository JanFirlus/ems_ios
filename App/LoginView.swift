import EMSCore
import SwiftUI
import UIKit

/// Anmeldung am EMS (wie LoginScreen.kt): Server, Benutzer, Passwort, bei aktiver 2FA ein
/// Bestätigungs- oder Wiederherstellungscode, optional die Demo-Anlage.
struct LoginView: View {
    @Environment(AppModel.self) private var model

    @State private var server = ""
    @State private var username = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var busy = false
    @State private var error: String?
    /// Zwei-Faktor-Anmeldung: Feld erscheint, sobald der Server einen Code verlangt.
    @State private var otpNeeded = false
    @State private var otp = ""
    @State private var recoveryMode = false
    @State private var prefilled = false

    private enum Field: Hashable { case server, user, password, otp }
    @FocusState private var focus: Field?

    private var normalized: String? { EmsApi.normalizeServerUrl(server) }
    private var insecure: Bool { normalized.map(EmsApi.isInsecurePublic) ?? false }
    private var canSubmit: Bool {
        !busy && normalized != nil && !username.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
            && (!otpNeeded || !otp.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Image("BrandMark")
                    .resizable()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                Text("Webservice Firlus").font(.title.weight(.semibold))
                Muted("Mit deinem EMS verbinden – im Heimnetz über die IP des Pi, unterwegs über deinen Reverse-Proxy.")

                if let notice = model.logoutReason { ErrorNote(notice) }

                field("Server-Adresse") {
                    TextField("192.168.1.20:8090 oder https://ems.example.de", text: $server)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focus, equals: .server)
                        .submitLabel(.next)
                        .onSubmit { focus = .user }
                } hint: {
                    if !server.trimmingCharacters(in: .whitespaces).isEmpty && normalized == nil {
                        hintText("Adresse ungültig", error: true)
                    } else if insecure {
                        hintText("Achtung: unverschlüsselt (http) über das Internet. Für den Reverse-Proxy https verwenden.", error: true)
                    } else if let n = normalized, n != server.trimmingCharacters(in: .whitespaces) {
                        hintText(n, error: false)
                    }
                }

                field("Benutzername") {
                    TextField("", text: $username)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focus, equals: .user)
                        .submitLabel(.next)
                        .onSubmit { focus = .password }
                } hint: { EmptyView() }

                field("Passwort") {
                    HStack {
                        Group {
                            if showPassword {
                                TextField("", text: $password)
                            } else {
                                SecureField("", text: $password)
                            }
                        }
                        .textContentType(.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focus, equals: .password)
                        .submitLabel(otpNeeded ? .next : .go)
                        .onSubmit { if otpNeeded { focus = .otp } else { submit() } }
                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye").foregroundStyle(EmsColor.muted)
                        }
                        .accessibilityLabel(showPassword ? "Passwort verbergen" : "Passwort anzeigen")
                    }
                } hint: { EmptyView() }

                if otpNeeded {
                    field(recoveryMode ? "Wiederherstellungscode" : "Bestätigungscode") {
                        TextField(recoveryMode ? "abcde-12345" : "123456", text: $otp)
                            .keyboardType(recoveryMode ? .asciiCapable : .numberPad)
                            .textContentType(recoveryMode ? nil : UITextContentType.oneTimeCode)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focus, equals: .otp)
                            .submitLabel(.go)
                            .onSubmit { submit() }
                            .onChange(of: otp) { _, v in if v.count > 32 { otp = String(v.prefix(32)) } }
                    } hint: {
                        hintText(recoveryMode ? "Jeder Wiederherstellungscode funktioniert nur einmal"
                                 : "6 Ziffern aus der Authenticator-App", error: false)
                    }
                    Button(recoveryMode ? "Code aus der App verwenden" : "Handy weg? Wiederherstellungscode verwenden") {
                        recoveryMode.toggle()
                        otp = ""
                    }
                    .font(.subheadline)
                }

                if let error { ErrorNote(error) }

                Button {
                    submit()
                } label: {
                    Group {
                        if busy { ProgressView().tint(.white) } else { Text("Anmelden").fontWeight(.semibold) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSubmit)

                if let demo = model.demo {
                    Button {
                        submit(demo: demo)
                    } label: {
                        Text("Demo ausprobieren").frame(maxWidth: .infinity, minHeight: 34)
                    }
                    .buttonStyle(.bordered)
                    .disabled(busy)
                    Muted("Kein eigenes EMS? Die Demo-Anlage mit simulierter PV, Akku, Wallboxen und "
                        + "Wärmepumpe zeigt alle Funktionen. Sie wird mit anderen Testern geteilt und regelmäßig zurückgesetzt.")
                }
                Muted("Das Passwort wird nicht gespeichert. Die App merkt sich nur eine widerrufbare Anmeldung "
                    + "(EMS → Mein Konto → Angemeldete Apps).")
            }
            .frame(maxWidth: 420)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(EmsColor.background.ignoresSafeArea())
        .onAppear {
            guard !prefilled else { return }
            prefilled = true
            server = model.store.serverUrl ?? ""
            username = model.store.username ?? ""
        }
    }

    private func field<Input: View, Hint: View>(
        _ label: String,
        @ViewBuilder input: () -> Input,
        @ViewBuilder hint: () -> Hint
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption.weight(.medium)).foregroundStyle(EmsColor.muted)
            input()
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(EmsColor.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(EmsColor.outline, lineWidth: 1))
            hint()
        }
    }

    private func hintText(_ text: String, error: Bool) -> some View {
        Text(text).font(.caption).foregroundStyle(error ? EmsColor.error : EmsColor.muted)
    }

    private func submit(demo: Demo.Access? = nil) {
        if busy || (demo == nil && !canSubmit) { return }
        busy = true
        error = nil
        if let demo {
            // Demo: Felder sichtbar vorbelegen, damit klar ist, wohin die App sich verbindet
            server = demo.url
            username = demo.username
            otpNeeded = false
            otp = ""
        }
        let api = model.api
        let serverText = self.server, userText = self.username, passwordText = self.password
        let otpText: String? = otpNeeded ? self.otp : nil
        Task {
            defer { busy = false }
            do {
                let token: AppToken
                if let demo {
                    token = try await api.login(server: demo.url, username: demo.username, password: demo.password,
                                                deviceName: Self.deviceName())
                } else {
                    token = try await api.login(server: serverText, username: userText, password: passwordText,
                                                deviceName: Self.deviceName(), otp: otpText)
                }
                self.password = ""
                self.otp = ""
                otpNeeded = false
                model.onLoggedIn()
                if token.totpSetupRequired {
                    model.notify("Zwei-Faktor-Anmeldung ist Pflicht: unter Konto einrichten")
                } else if let left = token.recoveryCodesLeft, left <= 3 {
                    model.notify("Nur noch \(left) Wiederherstellungscodes – unter Konto neue erzeugen")
                }
            } catch let e as OtpRequiredError {
                // Erster Schritt: nur Feld zeigen. Danach: Code war falsch.
                error = otpNeeded ? e.message : nil
                otpNeeded = true
                self.otp = ""
                focus = .otp
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    /// Gerätename für "Angemeldete Apps" im EMS, z. B. "iPhone (iPhone16,1)".
    static func deviceName() -> String {
        var info = utsname()
        uname(&info)
        let machine = withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
        let base = UIDevice.current.model
        let name = machine.isEmpty || machine.hasPrefix("x86") || machine.hasPrefix("arm64") ? base : "\(base) (\(machine))"
        return String(name.prefix(80))
    }
}
