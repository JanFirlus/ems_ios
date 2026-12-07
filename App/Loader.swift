import EMSCore
import SwiftUI

/// Lädt Daten eines Bereichs (wie Loader in Components.kt). Überlappende Abrufe: angezeigt wird
/// immer das Ergebnis des zuletzt GESTARTETEN Abrufs, ein Fehler lässt die Daten stehen.
@MainActor
@Observable
final class Loader<T> {
    private(set) var data: T?
    private(set) var error: String?
    /// Zeitpunkt der Antwort, aus der data stammt (Client-Uhr).
    private(set) var receivedAt: Date?
    private(set) var running = 0
    var loading: Bool { running > 0 }

    @ObservationIgnored private let order = LatestWins()
    @ObservationIgnored private let load: () async throws -> T

    init(_ load: @escaping () async throws -> T) {
        self.load = load
    }

    func reload() async {
        let ticket = order.begin()
        running += 1
        defer { running -= 1 }
        do {
            let value = try await load()
            if order.accept(ticket) {
                data = value
                receivedAt = Date()
                error = nil
            }
        } catch is CancellationError {
            return
        } catch {
            if order.accept(ticket) { self.error = error.localizedDescription }
        }
    }

    /// Wert übernehmen, den eine Aktion geliefert hat (z. B. Antwort auf Speichern).
    func set(_ value: T) {
        order.override()
        data = value
        receivedAt = Date()
        error = nil
    }

    func freshness(ageS: Double? = nil, stale: Bool = false, staleSources: [String] = [], now: Date = Date()) -> Freshness {
        Freshness.of(hasData: data != nil, error: error, receivedAt: receivedAt, ageS: ageS, backendStale: stale,
                     staleSources: staleSources, now: now)
    }
}

/// Lädt beim Anzeigen und mit [interval] > 0 zyklisch, aber nur solange die App aktiv ist.
struct PollModifier<T>: ViewModifier {
    let loader: Loader<T>
    let interval: TimeInterval
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.task(id: scenePhase) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                await loader.reload()
                if interval <= 0 { break }
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            }
        }
    }
}

extension View {
    func polling<T>(_ loader: Loader<T>, every interval: TimeInterval = 0) -> some View {
        modifier(PollModifier(loader: loader, interval: interval))
    }
}

/// Uhr, die alle paar Sekunden tickt – damit "veraltet" auch ohne neuen Abruf umschlägt.
struct Ticking<Content: View>: View {
    var period: TimeInterval = 5
    @ViewBuilder let content: (Date) -> Content

    var body: some View {
        TimelineView(.periodic(from: .now, by: period)) { ctx in content(ctx.date) }
    }
}
