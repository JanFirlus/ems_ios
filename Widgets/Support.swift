import AppIntents
import EMSCore
import SwiftUI
import WidgetKit

enum Widgets {
    static let loader = WidgetLoader(storage: WatchKeychain(service: WidgetStore.service))
    /// Wunsch an iOS, den Zeitpunkt bestimmt das System (etwa 40 bis 70 Abrufe am Tag je Widget).
    static let interval: TimeInterval = 15 * 60
}

/// Knopf „Aktualisieren“: iOS lädt nach dem Intent die Zeitleiste des Widgets neu.
struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Widget aktualisieren"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult { .result() }
}

struct WidgetEntry<Value>: TimelineEntry {
    let date: Date
    let value: Value
}

/// Zeitleiste eines Widgets: Beispielwerte für die Galerie, sonst ein Abruf und Einträge für alles, was sich danach ohne
/// neuen Abruf ändert.
struct Provider<Value: Sendable>: TimelineProvider {
    let sample: Value
    let load: @Sendable () async -> Value
    /// Weitere Zeitpunkte, ab denen sich die Anzeige ändert.
    let changes: @Sendable (Value, Date) -> [Date]

    func placeholder(in context: Context) -> WidgetEntry<Value> { WidgetEntry(date: .now, value: sample) }

    func getSnapshot(in context: Context, completion: @escaping (WidgetEntry<Value>) -> Void) {
        if context.isPreview { return completion(placeholder(in: context)) }
        Task { completion(WidgetEntry(date: .now, value: await load())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetEntry<Value>>) -> Void) {
        Task {
            let value = await load()
            let now = Date()
            let dates = [now] + Set(changes(value, now)).filter { $0 > now }.sorted()
            completion(Timeline(entries: dates.map { WidgetEntry(date: $0, value: value) },
                                policy: .after(now.addingTimeInterval(Widgets.interval))))
        }
    }

    /// Ab hier gelten Werte als veraltet, falls iOS später abruft als gewünscht.
    static func outdated(_ updatedAt: Date?) -> [Date] {
        updatedAt.map { [$0.addingTimeInterval(WatchLines.staleAfter + 1)] } ?? []
    }
}

func isCurrent(_ updatedAt: Date?, _ now: Date) -> Bool {
    updatedAt.map { now.timeIntervalSince($0) <= WatchLines.staleAfter } ?? false
}

// MARK: - Bausteine

extension WatchLines.Kind {
    /// Farben wie im Energiefluss der App.
    var color: Color {
        switch self {
        case .pv: return EmsColor.amber
        case .house: return EmsColor.blue
        case .grid: return EmsColor.red
        case .battery: return EmsColor.purple
        case .car: return EmsColor.green
        }
    }

    var symbol: String {
        switch self {
        case .pv: return "sun.max.fill"
        case .house: return "house.fill"
        case .grid: return "bolt.fill"
        case .battery: return "battery.75percent"
        case .car: return "car.fill"
        }
    }
}

extension View {
    /// Rahmen aller Widgets. Auf dem Sperrbildschirm zeichnet iOS den Hintergrund selbst.
    func widgetStyle(_ link: WidgetLink) -> some View {
        // Wer Widgets im gesperrten Zustand verbirgt (Einstellungen → Face ID & Code), sieht dort keine Werte
        #if VARIANT_PLAIN
        return Text("Test 8,4 kW").containerBackground(.white, for: .widget)
        #else
        #if VARIANT_NOPRIVACY
        let base = self
        #else
        let base = privacySensitive()
        #endif
        return base
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .containerBackground(EmsColor.surface, for: .widget)
            .widgetURL(link.url)
        #endif
    }
}

/// Home-Bildschirm: Titel mit „Aktualisieren“, Inhalt, Stand.
struct WidgetFrame<Content: View>: View {
    let title: String
    let status: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(EmsColor.primary).lineLimit(1)
                Spacer(minLength: 0)
                #if !VARIANT_NOBUTTON
                Button(intent: RefreshIntent()) {
                    Image(systemName: "arrow.clockwise").font(.caption2.weight(.semibold)).foregroundStyle(EmsColor.muted)
                        .frame(width: 28, height: 20, alignment: .trailing).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Aktualisieren")
                #endif
            }
            Spacer(minLength: 4)
            content
            Spacer(minLength: 4)
            ViewThatFits(in: .horizontal) {
                Text(status)
                Text(status.removingPrefix("Stand ")).minimumScaleFactor(0.7)
            }
            .font(.caption2).foregroundStyle(EmsColor.muted).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Statt der Werte: abgemeldet oder nichts da.
struct EmptyNote: View {
    let text: String

    var body: some View {
        Text(text).font(.footnote).foregroundStyle(EmsColor.muted).lineLimit(3).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// „PV        3,2 kW“, das Symbol trägt die Farbe.
struct ValueRow: View {
    let symbol: String
    let color: Color
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.caption2).foregroundStyle(color).frame(width: 16)
            Text(label).foregroundStyle(EmsColor.muted).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(value).fontWeight(.semibold).foregroundStyle(EmsColor.onBackground).monospacedDigit().lineLimit(1)
                .minimumScaleFactor(0.7).layoutPriority(1)
        }
        .font(.caption)
        .accessibilityElement(children: .combine)
    }
}

/// Große Zahl mit Bezeichnung für das mittlere Widget.
struct ValueTile: View {
    let symbol: String
    let color: Color
    let label: String
    let value: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: symbol).font(.caption2).foregroundStyle(color)
                Text(label).font(.caption2).foregroundStyle(EmsColor.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(value).font(.headline).foregroundStyle(EmsColor.onBackground).monospacedDigit()
                if let detail { Text(detail).font(.caption2).foregroundStyle(EmsColor.muted) }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Ladestand als Balken.
struct SocBar: View {
    let soc: Double?
    let color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(EmsColor.outline.opacity(0.5))
                Capsule().fill(color).frame(width: geo.size.width * min(max(soc ?? 0, 0), 100) / 100).widgetAccentable()
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

// MARK: - Sperrbildschirm

/// Runder Prozentwert.
struct CircularPercent: View {
    let value: Double?
    let symbol: String
    let label: String

    var body: some View {
        Gauge(value: min(max(value ?? 0, 0), 100), in: 0...100) {
            Image(systemName: symbol)
        } currentValueLabel: {
            Text(value.map { Fmt.fixed($0, 0) } ?? "–")
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
        .accessibilityLabel("\(label) \(Fmt.percent(value))")
    }
}

/// Bis zu drei Zeilen, die erste hervorgehoben.
struct AccessoryLines: View {
    let title: String
    let symbol: String
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(title, systemImage: symbol).font(.headline).widgetAccentable()
            ForEach(lines.prefix(2), id: \.self) { Text($0).font(.footnote) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
