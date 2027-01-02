import EMSCore
import SwiftUI

/// Zählerstand zum Jahreswechsel für Bezug und Einspeisung, zum Vergleich mit der Rechnung des Versorgers.
struct YearEndCard: View {
    let data: YearEnd.Card

    var body: some View {
        SectionCard("Zählerstand zum Jahreswechsel") {
            Muted(data.title)
            ForEach(Array(data.rows.enumerated()), id: \.offset) { _, row in
                VStack(alignment: .leading, spacing: 2) {
                    KeyValue(row.label, row.value)
                    Text(row.detail).font(.caption).foregroundStyle(EmsColor.muted)
                }
            }
            if let note = data.note { Muted(note) }
        }
    }
}
