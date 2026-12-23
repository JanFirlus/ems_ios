import EMSCore
import SwiftUI
import UIKit

/// Webservice Firlus: Petrol, Gold, Off-White. Grün/Orange/Rot bleiben Statusfarben (wie Theme.kt).
enum Brand {
    static let petrol = Color(hex: 0x123E40)
    static let gold = Color(hex: 0xE6B95C)
    static let white = Color(hex: 0xF6F7EF)
}

enum EmsColor {
    static let green = Color(hex: 0x2ED47A)
    static let amber = Color(hex: 0xF5923E)
    static let red = Color(hex: 0xEF5350)
    static let blue = Color(hex: 0x4FA3F7)
    static let purple = Color(hex: 0xB38CF5)

    /// Primärfarbe: Petrol hell, Gold dunkel.
    static let primary = Color(light: 0x123E40, dark: 0xE6B95C)
    static let background = Color(light: 0xF6F7EF, dark: 0x0A1819)
    static let surface = Color(light: 0xFFFFFF, dark: 0x0F2325)
    static let surfaceHigh = Color(light: 0xEEF0E8, dark: 0x143033)
    static let onBackground = Color(light: 0x0F2A2C, dark: 0xEEF0E8)
    static let muted = Color(light: 0x5B6F70, dark: 0x9DB2B0)
    static let outline = Color(light: 0xC9D0C8, dark: 0x2A5154)
    static let error = Color(light: 0xC62828, dark: 0xEF5350)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }
}

// MARK: - Bausteine (wie Components.kt)

/// Karte mit Titel und optionalem Element rechts.
struct SectionCard<Content: View, Trailing: View>: View {
    let title: String?
    let trailing: Trailing
    let content: Content

    init(_ title: String? = nil, @ViewBuilder trailing: () -> Trailing, @ViewBuilder content: () -> Content) {
        self.title = title
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                HStack {
                    Text(title).font(.headline).foregroundStyle(EmsColor.onBackground)
                    Spacer()
                    trailing
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(EmsColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension SectionCard where Trailing == EmptyView {
    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.init(title, trailing: { EmptyView() }, content: content)
    }
}

struct StatTile: View {
    let label: String
    let value: String
    var sub: String? = nil
    var accent: Color = EmsColor.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle().fill(accent).frame(width: 8, height: 8)
                Text(label).font(.caption).foregroundStyle(EmsColor.muted).lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(value).font(.title3.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            if let sub {
                Text(sub).font(.caption).foregroundStyle(EmsColor.muted).lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(14)
        .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct KeyValue: View {
    @Environment(\.dynamicTypeSize) private var type
    let label: String
    let value: String
    var valueColor: Color? = nil

    init(_ label: String, _ value: String, color: Color? = nil) {
        self.label = label
        self.value = value
        valueColor = color
    }

    var body: some View {
        // Sehr große Schrift: Wert unter die Bezeichnung statt beides schmal nebeneinander
        let stacked = type.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
            Text(label).foregroundStyle(EmsColor.muted)
            if !stacked { Spacer(minLength: 8) }
            Text(value).fontWeight(.medium).foregroundStyle(valueColor ?? EmsColor.onBackground)
                .multilineTextAlignment(stacked ? .leading : .trailing)
        }
        .font(.subheadline)
    }
}

struct Muted: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.subheadline).foregroundStyle(EmsColor.muted).fixedSize(horizontal: false, vertical: true)
    }
}

struct NoteBox: View {
    let text: String
    var detail: String? = nil
    var tint: Color = EmsColor.error

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle").foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(text).font(.subheadline.weight(.medium))
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(EmsColor.muted).lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// Fehler-/Warnhinweis (wie ErrorNote).
func ErrorNote(_ text: String) -> NoteBox { NoteBox(text: text) }

/// Hinweis am Bereich: Verbindung unterbrochen, veraltete Messwerte oder (showFresh) der Stand.
struct FreshnessNote: View {
    let freshness: Freshness
    let error: String?
    var showFresh = false
    var now: Date = Date()

    var body: some View {
        if let text = freshness.label(zone: .current, now: now, showFresh: showFresh) {
            switch freshness.phase {
            case .failed, .connectionLost: NoteBox(text: text, detail: error, tint: EmsColor.error)
            case .stale: NoteBox(text: text, tint: EmsColor.amber)
            default: Text(text).font(.caption).foregroundStyle(EmsColor.muted)
            }
        }
    }
}

struct StatusDot: View {
    let ok: Bool?
    var body: some View {
        Circle().fill(ok == true ? EmsColor.green : (ok == false ? EmsColor.red : EmsColor.muted)).frame(width: 10, height: 10)
    }
}

/// Seitenhintergrund mit Karten in Spalten (siehe Adaptive.swift) und Ziehen zum Aktualisieren.
struct ScreenList<Content: View>: View {
    let onRefresh: () async -> Void
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            CardGrid { content }
                .frame(maxWidth: Adaptive.maxContentWidth)
                .padding(Adaptive.padding)
                .frame(maxWidth: .infinity)
        }
        .background(EmsColor.background.ignoresSafeArea())
        .refreshable { await onRefresh() }
    }
}

extension ChargeKind {
    var color: Color? {
        switch self {
        case .charging: return EmsColor.green
        case .offline: return EmsColor.red
        case .unknown, .limited, .paused: return EmsColor.amber
        default: return nil
        }
    }
}
