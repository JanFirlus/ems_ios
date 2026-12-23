import EMSCore
import SwiftUI

/// Zustand der Ladefreigabe, solange eine Rückfrage offen ist (wie ReleaseUi in der Android-App).
enum ReleaseUi: Equatable {
    case working
    case unknownTag(tagUid: String, vehicles: [Vehicle], canLearn: Bool)
    case chooseWallbox(AuthorizeRequest, [VehicleRelease.WallboxOption])
    /// Tag einer Person: welches Auto lädt? (Optionen = Fahrzeuge)
    case chooseVehicle(AuthorizeRequest, driverName: String?, options: [VehicleRelease.WallboxOption])
    /// Fahrzeug steckt laut EMS an einer anderen Wallbox: verschieben? (movable false: nur Hinweis)
    case conflict(AuthorizeRequest, message: String, movable: Bool)
}

extension AppModel {
    /// NFC-Tag gelesen (Phase 6) – doppelt gelesen, während eine Freigabe läuft, wird ignoriert.
    func onTag(_ uid: String) {
        if release == .working { return }
        startRelease(AuthorizeRequest(tagUid: uid))
    }

    func releaseVehicle(_ vehicleId: String, wallboxId: String? = nil) {
        startRelease(AuthorizeRequest(vehicleId: vehicleId, wallboxId: wallboxId))
    }

    func chooseWallbox(_ request: AuthorizeRequest, _ wallboxId: String) {
        var r = request
        r.wallboxId = wallboxId
        startRelease(r)
    }

    func chooseVehicle(_ request: AuthorizeRequest, _ vehicleId: String) {
        var r = request
        r.vehicleId = vehicleId
        startRelease(r)
    }

    func moveVehicle(_ request: AuthorizeRequest) {
        var r = request
        r.move = true
        startRelease(r)
    }

    /// Unbekannter Tag: ggf. erst fest zuordnen (Admin), dann für das gewählte Fahrzeug freigeben.
    func releaseUnknownTag(_ uid: String, vehicleId: String, learn: Bool) {
        release = .working
        Task {
            do {
                if learn {
                    _ = try await api.sendRaw("POST", "/api/v1/vehicles/\(EmsApi.pathEnc(vehicleId))/tags",
                                          body: ["tag_uid": .string(uid)])
                    let req = AuthorizeRequest(tagUid: uid)
                    await handle(req, try await api.releaseVehicle(req))
                } else {
                    let req = AuthorizeRequest(vehicleId: vehicleId)
                    await handle(req, try await api.releaseVehicle(req))
                }
            } catch {
                release = nil
                notify(error.localizedDescription)
            }
        }
    }

    func dismissRelease() { release = nil }

    private func startRelease(_ request: AuthorizeRequest) {
        release = .working
        Task {
            do {
                await handle(request, try await api.releaseVehicle(request))
            } catch {
                release = nil
                notify(error.localizedDescription)
            }
        }
    }

    private func handle(_ request: AuthorizeRequest, _ outcome: VehicleRelease.Outcome) async {
        switch outcome {
        case .done(let result):
            release = nil
            releaseTick += 1
            notify(VehicleRelease.message(result))
        case .unknownTag(let uid):
            let vehicles = (try? await api.loadVehicles()) ?? []
            release = .unknownTag(tagUid: uid, vehicles: vehicles.filter(\.enabled), canLearn: api.isAdmin)
        case .chooseWallbox(let options):
            release = .chooseWallbox(request, options)
        case .chooseVehicle(let driver, let options):
            release = .chooseVehicle(request, driverName: driver, options: options)
        case .conflict(let message, let movable):
            release = .conflict(request, message: message, movable: movable)
        case .failed(let message):
            release = nil
            notify(message)
        }
    }
}

/// Rückfragen der Ladefreigabe als Blatt von unten.
struct ReleaseSheet: View {
    @Environment(AppModel.self) private var model
    let ui: ReleaseUi
    @State private var picked: String?
    @State private var learn = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) { content }
                    .padding(20)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(ui == .working ? "Ausblenden" : "Abbrechen") { model.dismissRelease() }
                }
                if case .unknownTag(let uid, _, let canLearn) = ui {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Freigeben") {
                            if let picked { model.releaseUnknownTag(uid, vehicleId: picked, learn: learn && canLearn) }
                        }
                        .disabled(picked == nil)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task(id: ui) {
            if case .unknownTag(_, let vehicles, let canLearn) = ui {
                picked = vehicles.count == 1 ? vehicles[0].id : nil
                learn = canLearn
            }
        }
    }

    private var title: String {
        switch ui {
        case .working: return "Ladefreigabe"
        case .unknownTag: return "Unbekannter Tag"
        case .chooseWallbox: return "Welche Wallbox?"
        case .chooseVehicle(_, let driver, _): return driver.map { "\($0) – welches Auto?" } ?? "Welches Auto?"
        case .conflict(_, _, let movable): return movable ? "Fahrzeug verschieben?" : "Schon an anderer Wallbox"
        }
    }

    @ViewBuilder
    private var content: some View {
        switch ui {
        case .working:
            HStack(spacing: 12) {
                ProgressView()
                Text("Wallbox wird freigegeben …")
            }
        case .unknownTag(let uid, let vehicles, let canLearn):
            Text("Der Tag \(uid) ist noch keinem Fahrzeug zugeordnet.")
            if vehicles.isEmpty {
                Muted("Im EMS ist noch kein Fahrzeug angelegt (Web-Dashboard → Laden → Fahrzeuge & Ladekarten).")
            } else {
                Text("Freigeben für:").fontWeight(.medium)
                ForEach(vehicles, id: \.id) { v in
                    Button {
                        picked = v.id
                    } label: {
                        HStack {
                            Image(systemName: picked == v.id ? "largecircle.fill.circle" : "circle")
                            Text(v.name)
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if canLearn {
                    Toggle("Tag diesem Fahrzeug fest zuordnen", isOn: $learn)
                } else {
                    Muted("Fest zuordnen kann nur ein Admin.")
                }
            }
        case .chooseWallbox(let request, let options):
            if options.contains(where: { $0.state != nil }) { Muted("Das EMS kann die Wallbox nicht sicher zuordnen.") }
            ForEach(options) { o in
                optionButton(o.name + (o.suggested ? " (zuletzt angesteckt)" : ""), VehicleRelease.wallboxLine(o)) {
                    model.chooseWallbox(request, o.id)
                }
            }
        case .chooseVehicle(let request, _, let options):
            Muted("Der Tag gehört einer Person. Wähle das Fahrzeug, das jetzt lädt.")
            ForEach(options) { o in
                optionButton(o.name, nil) { model.chooseVehicle(request, o.id) }
            }
        case .conflict(let request, let message, let movable):
            Text(message)
            if movable {
                Button("Verschieben") { model.moveVehicle(request) }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    private func optionButton(_ title: String, _ sub: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                if let sub { Text(sub).font(.caption).foregroundStyle(EmsColor.muted) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
