import EMSCore
import SwiftUI

struct Note: View {
    private let text: String
    private let color: Color

    init(_ text: String, color: Color = WatchColor.muted) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
    }
}

/// Startseite: Momentanwerte, Fahrzeuge, Stand und Verbindungstest.
struct HomeView: View {
    static let demoNotice = "Demo – nur Ansicht, keine Steuerung oder Konfigurationsänderung"
    @Environment(WatchModel.self) private var model

    var body: some View {
        let snapshot = model.snapshot
        List {
            if snapshot.loggedIn {
                if snapshot.demo { Note(Self.demoNotice) }
                if let energy = snapshot.energy {
                    // Eine Zeile für alle Werte, damit sie ohne Scrollen auf den Bildschirm passen
                    VStack(spacing: 4) {
                        ForEach(WatchLines.energy(energy)) { EnergyRow(line: $0) }
                    }
                    .padding(.vertical, 6)
                }
                if let vehicles = snapshot.vehicles, !vehicles.isEmpty {
                    Section {
                        ForEach(vehicles) { v in
                            NavigationLink(value: Page.vehicle(v.id)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(v.title)
                                    if let detail = v.detail {
                                        Text(detail).font(.footnote).foregroundStyle(WatchColor.muted)
                                    }
                                }
                            }
                            .accessibilityIdentifier("vehicle.\(v.id)")
                        }
                    }
                }
                Section {
                    TimelineView(.periodic(from: .now, by: 30)) { Note(WatchLines.status(model.snapshot, now: $0.date)) }
                    NavigationLink("Verbindung testen", value: Page.connection)
                }
            } else {
                Note("Lass diese App offen und tippe am iPhone in der App unter Konto → Apple Watch auf „Verbinden“.")
            }
        }
        .navigationTitle("EMS")
        .navigationDestination(for: Page.self) { page in
            switch page {
            case .vehicle(let id): VehicleView(id: id)
            case .connection: ConnectionView()
            }
        }
    }

    enum Page: Hashable {
        case vehicle(String)
        case connection
    }
}

/// Bezeichnung links, Wert rechts; passt das nicht nebeneinander, untereinander.
private struct EnergyRow: View {
    let line: WatchLines.Line

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                label
                Spacer(minLength: 6)
                value.lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 0) {
                label
                value
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private var label: some View {
        Text(line.label)
            .foregroundStyle(WatchColor.muted)
    }

    private var value: some View {
        Text(line.value).fontWeight(.semibold).foregroundStyle(line.kind.color)
    }
}
