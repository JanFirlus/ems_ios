import SwiftUI

// Gemeinsames Layout-Konzept für iPhone, iPad und Multitasking-Fenster.
//
// Entschieden wird nach der tatsächlich angebotenen Breite, nie nach dem Gerätetyp. Die Anordnung
// macht ein Layout (statt "if breit … else …"), deshalb bleibt jede Karte beim Drehen und beim Ändern der
// Fenstergröße dieselbe View: Eingaben, Entwürfe und aufgeklappte Bereiche bleiben erhalten.

enum Adaptive {
    static let spacing: CGFloat = 12
    static let padding: CGFloat = 16
    /// Darüber wird der Inhalt zentriert statt weiter gestreckt.
    static let maxContentWidth: CGFloat = 1720
    /// Lesbare Zeilenlänge für Fließtext, Chat und Hilfeseiten.
    static let readableWidth: CGFloat = 720
    /// Ab dieser Fensterbreite seitliche Navigation, ab [sidebarExpandedWidth] mit Beschriftung daneben.
    static let sidebarWidth: CGFloat = 700
    static let sidebarExpandedWidth: CGFloat = 1000

    /// Kartenspalten für eine Inhaltsbreite. Große Schrift braucht breitere Spalten.
    static func columns(_ width: CGFloat, type: DynamicTypeSize) -> Int {
        let w = width / typeFactor(type)
        if w >= 1400 { return 4 }
        if w >= 1000 { return 3 }
        return w >= 580 ? 2 : 1
    }

    static func typeFactor(_ type: DynamicTypeSize) -> CGFloat {
        if type.isAccessibilitySize { return 1.7 }
        return type >= .xxLarge ? 1.2 : 1
    }
}

// MARK: - Karten in Spalten

/// Platzbedarf einer Karte in [CardColumns].
struct CardPlacement: Equatable {
    /// Spalten, .max = ganze Breite
    var span = 1
    /// Geschätzte Höhe relativ zu anderen Karten. Die Verteilung hängt nur daran, nicht an der echten Höhe,
    /// damit keine Karte die Spalte wechselt, wenn man sie aufklappt oder neue Messwerte kommen.
    var weight: Double = 1
    /// Reihenfolge bei genau zwei Spalten, wenn eine breite Karte sonst eine Lücke reißt.
    var twoColumnOrder: Int?
}

private struct CardPlacementKey: LayoutValueKey {
    static let defaultValue = CardPlacement()
}

extension View {
    func card(span: Int = 1, weight: Double = 1, twoColumnOrder: Int? = nil) -> some View {
        layoutValue(key: CardPlacementKey.self,
                    value: CardPlacement(span: span, weight: weight, twoColumnOrder: twoColumnOrder))
    }

    /// Über alle Spalten (Hinweise, Überschriften), Text in lesbarer Zeilenlänge.
    func fullRow(maxWidth: CGFloat? = Adaptive.readableWidth) -> some View {
        frame(maxWidth: maxWidth ?? .infinity, alignment: .leading).card(span: .max)
    }
}

/// Karten in so vielen Spalten, wie in die Breite passen; auf dem iPhone hochkant ein einfacher Stapel.
struct CardColumns: Layout {
    var type: DynamicTypeSize
    var spacing: CGFloat = Adaptive.spacing

    private struct Slot {
        let index: Int
        let frame: CGRect
    }

    private func slots(_ width: CGFloat, _ subviews: Subviews) -> (slots: [Slot], height: CGFloat) {
        let count = Adaptive.columns(width, type: type)
        let column = max((width - spacing * CGFloat(count - 1)) / CGFloat(count), 0)
        var bottom = [CGFloat](repeating: 0, count: count)
        var load = [Double](repeating: 0, count: count)
        var out: [Slot] = []

        var order = Array(subviews.indices)
        if count == 2 {
            order = order.enumerated().sorted { a, b in
                let ka = subviews[a.element][CardPlacementKey.self].twoColumnOrder ?? a.offset
                let kb = subviews[b.element][CardPlacementKey.self].twoColumnOrder ?? b.offset
                return ka == kb ? a.offset < b.offset : ka < kb
            }.map(\.element)
        }

        for i in order {
            let placement = subviews[i][CardPlacementKey.self]
            let span = min(max(placement.span, 1), count)
            // Spalte mit der geringsten Last, bei Gleichstand die linke
            var start = 0
            var best = Double.infinity
            for s in 0...(count - span) {
                let l = load[s..<(s + span)].max() ?? 0
                if l < best - 0.001 { best = l; start = s }
            }
            let w = column * CGFloat(span) + spacing * CGFloat(span - 1)
            let h = subviews[i].sizeThatFits(ProposedViewSize(width: w, height: nil)).height
            let top = bottom[start..<(start + span)].max() ?? 0
            // Leere Views (z. B. noch nicht geladene Karten) bekommen keinen Abstand
            let y = h > 0 && top > 0 ? top + spacing : top
            out.append(Slot(index: i, frame: CGRect(x: CGFloat(start) * (column + spacing), y: y, width: w, height: h)))
            guard h > 0 else { continue }
            for c in start..<(start + span) {
                bottom[c] = y + h
                load[c] = best + placement.weight
            }
        }
        return (out, bottom.max() ?? 0)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 0)).width
        guard width.isFinite else { return CGSize(width: width, height: 0) }
        return CGSize(width: width, height: slots(width, subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for slot in slots(bounds.width, subviews).slots {
            subviews[slot.index].place(at: CGPoint(x: bounds.minX + slot.frame.minX, y: bounds.minY + slot.frame.minY),
                                       anchor: .topLeading,
                                       proposal: ProposedViewSize(width: slot.frame.width, height: slot.frame.height))
        }
    }
}

/// [CardColumns] mit der eingestellten Schriftgröße.
struct CardGrid<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    @ViewBuilder let content: Content

    var body: some View {
        CardColumns(type: type) { content }
    }
}

// MARK: - Kacheln, Paare, Umbruch

/// Gleich hohe Kacheln je Zeile: 4, 2 oder 1 nebeneinander, je nach Breite der Karte.
struct TileRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    @ViewBuilder let content: Content

    var body: some View {
        TileLayout(minTile: 128 * Adaptive.typeFactor(type)) { content }
    }
}

private struct TileLayout: Layout {
    let minTile: CGFloat
    private let spacing: CGFloat = 10

    private func rows(_ width: CGFloat, _ subviews: Subviews) -> (count: Int, tile: CGFloat, heights: [CGFloat]) {
        let fit = Int((width + spacing) / (minTile + spacing))
        // 3 + 1 vermeiden: nur 4, 2 oder 1
        let count = min(fit >= 4 ? 4 : (fit >= 2 ? 2 : 1), max(subviews.count, 1))
        let tile = max((width - spacing * CGFloat(count - 1)) / CGFloat(count), 0)
        let heights = stride(from: 0, to: subviews.count, by: count).map { start in
            (start..<min(start + count, subviews.count))
                .map { subviews[$0].sizeThatFits(ProposedViewSize(width: tile, height: nil)).height }.max() ?? 0
        }
        return (count, tile, heights)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 0)).width
        guard width.isFinite else { return CGSize(width: width, height: 0) }
        let h = rows(width, subviews).heights
        return CGSize(width: width, height: h.reduce(0, +) + spacing * CGFloat(max(h.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = rows(bounds.width, subviews)
        var y = bounds.minY
        for (row, height) in r.heights.enumerated() {
            for c in 0..<r.count where row * r.count + c < subviews.count {
                subviews[row * r.count + c].place(at: CGPoint(x: bounds.minX + CGFloat(c) * (r.tile + spacing), y: y),
                                                  anchor: .topLeading, proposal: ProposedViewSize(width: r.tile, height: height))
            }
            y += height + spacing
        }
    }
}

/// Zwei zusammengehörige Teile: nebeneinander, wenn die Breite reicht, sonst untereinander.
struct PairLayout: Layout {
    var minWidth: CGFloat
    /// Anteil des linken Teils an der Breite
    var leading: CGFloat = 0.5
    var spacing: CGFloat = 20
    var stackedSpacing: CGFloat = 8

    private func frames(_ width: CGFloat, _ subviews: Subviews) -> [CGRect] {
        let sideBySide = width >= minWidth && subviews.count == 2
        var out: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        for (i, view) in subviews.enumerated() {
            let w = sideBySide ? (width - spacing) * (i == 0 ? leading : 1 - leading) : width
            let h = view.sizeThatFits(ProposedViewSize(width: w, height: nil)).height
            out.append(CGRect(x: x, y: y, width: w, height: h))
            if sideBySide { x += w + spacing } else if h > 0 { y += h + stackedSpacing }
        }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 0)).width
        guard width.isFinite else { return CGSize(width: width, height: 0) }
        return CGSize(width: width, height: frames(width, subviews).map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, f) in zip(subviews, frames(bounds.width, subviews)) {
            view.place(at: CGPoint(x: bounds.minX + f.minX, y: bounds.minY + f.minY), anchor: .topLeading,
                       proposal: ProposedViewSize(width: f.width, height: f.height))
        }
    }
}

/// Knöpfe nebeneinander mit Zeilenumbruch, statt sie seitlich aus dem Bild zu schieben.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    private func frames(_ width: CGFloat, _ subviews: Subviews) -> [CGRect] {
        var out: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for view in subviews {
            var size = view.sizeThatFits(.unspecified)
            if size.width > width { size = view.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            out.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let f = frames(proposal.width ?? .infinity, subviews)
        return CGSize(width: f.map(\.maxX).max() ?? 0, height: f.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, f) in zip(subviews, frames(bounds.width, subviews)) {
            view.place(at: CGPoint(x: bounds.minX + f.minX, y: bounds.minY + f.minY), anchor: .topLeading,
                       proposal: ProposedViewSize(f.size))
        }
    }
}

/// Höhe folgt der Breite (Seitenverhältnis), aber nie unter [minHeight] und nie über [maxHeight].
struct ProportionalHeight: Layout {
    var ratio: CGFloat
    var minHeight: CGFloat
    var maxHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 0)).width
        return CGSize(width: width, height: max(minHeight, min(width * ratio, maxHeight)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for view in subviews { view.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size)) }
    }
}
