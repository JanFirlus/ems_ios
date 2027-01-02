import EMSCore
import SwiftUI
import UIKit

// Eingabe-Bausteine der Einstellungs-Karten (wie Picker/AmpSlider/SwitchRow/ExpandRow in der Android-App).

/// Zeile zum Auf- und Zuklappen mit Titel und kurzer Zusammenfassung.
struct ExpandRow: View {
    let title: String
    var summary: String? = nil
    @Binding var expanded: Bool

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).fontWeight(.medium).foregroundStyle(EmsColor.onBackground)
                    if let summary, !summary.isEmpty {
                        Text(summary).font(.caption).foregroundStyle(EmsColor.muted).multilineTextAlignment(.leading)
                    }
                }
                Spacer()
                Image(systemName: expanded ? "chevron.up" : "chevron.down").foregroundStyle(EmsColor.muted)
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .accessibilityHint(expanded ? "Einklappen" : "Ausklappen")
    }
}

/// Knopf mit Ausklappmenü (Aktionszeile einer Ladepunkt-Karte).
struct MenuButton: View {
    let label: String
    var enabled = true
    let items: [(String, () -> Void)]

    var body: some View {
        Menu {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Button(item.0, action: item.1)
            }
        } label: {
            HStack(spacing: 4) {
                Text(label).multilineTextAlignment(.leading)
                Image(systemName: "chevron.down").font(.caption)
            }
        }
        .menuStyle(.button)
        .buttonStyle(.bordered)
        .disabled(!enabled || items.isEmpty)
    }
}

/// Auswahl als Zeile: Bezeichnung links, aktueller Wert als Menü rechts.
struct PickerRow<T>: View {
    let label: String
    let current: String
    let options: [T]
    let optionLabel: (T) -> String
    var enabled = true
    let onPick: (T) -> Void

    var body: some View {
        // Passt beides nicht in eine Zeile, steht die Auswahl darunter statt abgeschnitten daneben
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(label).lineLimit(1)
                Spacer()
                menu
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                menu.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var menu: some View {
        Menu {
            ForEach(Array(options.enumerated()), id: \.offset) { _, o in
                Button(optionLabel(o)) { onPick(o) }
            }
        } label: {
            HStack(spacing: 4) {
                Text(current).multilineTextAlignment(.trailing)
                Image(systemName: "chevron.up.chevron.down").font(.caption2)
            }
        }
        .disabled(!enabled)
    }
}

struct SwitchRow: View {
    let label: String
    let isOn: Bool
    var enabled = true
    let onChange: (Bool) -> Void

    var body: some View {
        Toggle(label, isOn: Binding(get: { isOn }, set: onChange))
            .tint(EmsColor.green)
            .disabled(!enabled)
    }
}

/// Schieberegler mit Bezeichnung und Wert darüber. step 0 = stufenlos.
struct ValueSlider: View {
    let label: String
    let valueText: String
    let value: Double
    let range: ClosedRange<Double>
    var step: Double = 0
    var enabled = true
    let onChange: (Double) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                Spacer()
                Text(valueText).fontWeight(.semibold)
            }
            let binding = Binding(get: { min(max(value, range.lowerBound), range.upperBound) }, set: onChange)
            Group {
                if step > 0 {
                    Slider(value: binding, in: range, step: step)
                } else {
                    Slider(value: binding, in: range)
                }
            }
            .disabled(!enabled)
        }
    }
}

/// Textfeld mit kleiner Bezeichnung darüber, rot umrandet bei ungültiger Eingabe.
struct LabeledField: View {
    let label: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var invalid = false
    var enabled = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption.weight(.medium)).foregroundStyle(EmsColor.muted)
            TextField("", text: $text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .disabled(!enabled)
                .accessibilityLabel(label)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(invalid ? EmsColor.error : Color.clear, lineWidth: 1))
        }
    }
}

/// Hinweisfeld in Bernstein (z. B. "Gespeichert, wird wirksam …").
struct AmberBox<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 2) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(EmsColor.amber.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

extension PvExplain.Kind {
    var color: Color {
        switch self {
        case .good: return EmsColor.green
        case .warn: return EmsColor.amber
        case .neutral: return EmsColor.onBackground
        }
    }
}

extension AppModel {
    /// Aktion ausführen: Erfolg und Fehler als Kurzmeldung, danach [after] (wie runAction).
    func run(_ success: String?, after: @escaping () -> Void = {}, _ block: @escaping () async throws -> Void) {
        Task {
            do {
                try await block()
                if let success { notify(success) }
            } catch is CancellationError {
            } catch {
                notify(error.localizedDescription)
            }
            after()
        }
    }
}
