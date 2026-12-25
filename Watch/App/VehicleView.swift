import EMSCore
import SwiftUI
import WatchKit

/// Fahrzeug: Laden freigeben, starten, stoppen und fortsetzen (wie VehicleScreen auf der Android-Uhr).
struct VehicleView: View {
    let id: String
    @Environment(WatchModel.self) private var model
    @State private var busy = false
    @State private var message: String?
    @State private var failed = false
    @State private var wallboxes: [VehicleRelease.WallboxOption] = []
    /// Auto steckt laut EMS woanders: gemerkte Freigabe für „Trotzdem freigeben“.
    @State private var move: AuthorizeRequest?

    var body: some View {
        List {
            if let vehicle = model.snapshot.vehicles?.first(where: { $0.id == id }) {
                content(vehicle)
            } else {
                Note("Fahrzeug nicht gefunden")
            }
        }
        .navigationTitle("Fahrzeug")
    }

    @ViewBuilder
    private func content(_ vehicle: WatchVehicle) -> some View {
        Section {
            VStack(spacing: 2) {
                Text(vehicle.title).font(.headline).multilineTextAlignment(.center)
                if let detail = vehicle.detail {
                    Text(detail).font(.footnote).foregroundStyle(WatchColor.muted).multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            if let message {
                Note(message, color: failed ? WatchColor.red : .white).accessibilityIdentifier("vehicle.message")
            }
        }
        if model.snapshot.demo {
            Note(HomeView.demoNotice)
        } else {
            Section {
                if let move {
                    Button("Trotzdem freigeben") { release(move) }
                }
                ForEach(wallboxes) { box in
                    Button {
                        release(AuthorizeRequest(vehicleId: vehicle.id, wallboxId: box.id))
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(box.name)
                            if let line = VehicleRelease.wallboxLine(box) {
                                Text(line).font(.footnote).foregroundStyle(WatchColor.muted)
                            }
                        }
                    }
                }
                if let action = vehicle.action, let point = vehicle.chargePointId {
                    Button(Self.label(action)) { perform(action, vehicle: vehicle.id, point: point) }
                }
                Button(busy ? "Moment …" : "Laden freigeben") { release(AuthorizeRequest(vehicleId: vehicle.id)) }
            }
            .disabled(busy)
        }
    }

    private static func label(_ action: WatchVehicle.Action) -> String {
        switch action {
        case .resume: return "Fortsetzen"
        case .start: return "Laden starten"
        case .pause: return "Laden stoppen"
        }
    }

    private func perform(_ action: WatchVehicle.Action, vehicle: String, point: String) {
        let api = model.api
        run {
            switch action {
            case .resume:
                _ = try await api.pauseCharging(point, action: "resume", until: "unplug")
                return "Laden wird fortgesetzt"
            case .start:
                try await api.startVehicle(vehicle)
                return "An Auto gesendet, Rückmeldung dauert etwas"
            case .pause:
                _ = try await api.pauseCharging(point, action: "pause", until: "unplug")
                return "Gestoppt bis zum Abstecken"
            }
        }
    }

    private func release(_ request: AuthorizeRequest) {
        let api = model.api
        run {
            switch try await api.releaseVehicle(request) {
            case .done(let result):
                return VehicleRelease.message(result)
            case .chooseWallbox(let options):
                wallboxes = options
                return "An welcher Wallbox?"
            case .conflict(let message, let movable):
                guard movable else { throw ApiException(409, message) }
                var again = request
                again.move = true
                move = again
                return message
            case .failed(let message):
                throw ApiException(0, message)
            case .unknownTag, .chooseVehicle:
                // Kommen nur bei NFC-Tags vor, die Uhr schickt immer ein Fahrzeug
                throw ApiException(0, "Bitte am iPhone freigeben")
            }
        }
    }

    private func run(_ action: @escaping @MainActor () async throws -> String) {
        guard !busy else { return }
        busy = true
        message = nil
        failed = false
        wallboxes = []
        move = nil
        Task { @MainActor in
            do {
                message = try await action()
            } catch {
                failed = true
                message = error.localizedDescription
            }
            WKInterfaceDevice.current().play(failed ? .failure : .success)
            await model.refresh()
            busy = false
        }
    }
}
