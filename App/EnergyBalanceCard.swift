import EMSCore
import SwiftUI

/// Abfrage der Bilanz; die Antwort trägt ihren Schlüssel mit, damit beim Umschalten nie die
/// Bilanz eines anderen Zeitraums erscheint.
final class BalanceQuery: @unchecked Sendable {
    private let lock = NSLock()
    private var _key = ""
    var key: String {
        get { lock.lock(); defer { lock.unlock() }; return _key }
        set { lock.lock(); _key = newValue; lock.unlock() }
    }
}

struct BalanceResult {
    let key: String
    let summary: EnergySummary
}

/// Farben der Sankey-Knoten: Quellen wie im Live-Diagramm, Senken je Verbraucher (wie im Web).
enum SankeyColors {
    static let sink: [String: Color] = [
        "home": EmsColor.blue,
        "heatpump": Color(hex: 0xE5684B),
        "water_heater": Color(hex: 0xE06C9F),
        "loadpoint": Color(hex: 0x26A69A),
        "battery": EmsColor.purple,
        "grid": EmsColor.green,
    ]
    static let source: [String: Color] = ["pv": EmsColor.amber, "grid": EmsColor.red, "battery": EmsColor.purple]
}

/// Bilanz mit Energiefluss (Sankey) für Tag/Monat/Jahr (wie EnergyBalanceCard.kt),
/// dieselbe Auswertung wie die Energie-Ansicht im Web (GET /api/v1/energy/summary).
struct EnergyBalanceCard: View {
    let refreshTick: Int

    @State private var period = EnergyPeriod.day
    @State private var date = LocalDate.today(in: .current)
    @State private var query: BalanceQuery
    @State private var loader: Loader<BalanceResult>
    @Environment(\.scenePhase) private var scenePhase

    init(api: EmsApi, refreshTick: Int) {
        self.refreshTick = refreshTick
        let q = BalanceQuery()
        _query = State(initialValue: q)
        _loader = State(initialValue: Loader {
            let key = q.key
            let summary = try await api.get("/api/v1/energy/summary?\(key)", as: EnergySummary.self)
            return BalanceResult(key: key, summary: summary)
        })
    }

    private var key: String { "period=\(period.api)&date=\(date)" }

    var body: some View {
        let today = LocalDate.today(in: .current)
        let next = EnergySankey.shift(date, period, 1)
        let result = loader.data.flatMap { $0.key == key ? $0.summary : nil }

        SectionCard("Bilanz") {
            Picker("Zeitraum", selection: $period) {
                ForEach(EnergyPeriod.allCases, id: \.self) { p in Text(p.label).tag(p) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 480)

            HStack(spacing: 4) {
                Button {
                    date = EnergySankey.shift(date, period, -1)
                } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Zurück")
                Spacer()
                Text(EnergySankey.title(date, period, today: today)).font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    date = next
                } label: {
                    Image(systemName: "chevron.right").frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .disabled(EnergySankey.isFuture(next, period, today: today))
                .accessibilityLabel("Weiter")
            }
            .frame(maxWidth: 480)
            if EnergySankey.title(date, period, today: today) != EnergySankey.title(today, period, today: today) {
                Button("Zurück zu heute") { date = today }.font(.subheadline)
            }

            FreshnessNote(freshness: loader.freshness(), error: loader.error)
            if let s = result {
                if s.hasData {
                    BalanceContent(summary: s)
                } else {
                    Muted("Für diesen Zeitraum gibt es keine Aufzeichnung.")
                }
            } else if loader.error == nil {
                Muted("Lade …")
            }
        }
        .task(id: "\(key)|\(refreshTick)|\(scenePhase == .active)") {
            guard scenePhase == .active else { return }
            query.key = key
            while !Task.isCancelled {
                await loader.reload()
                try? await Task.sleep(nanoseconds: 120_000_000_000)
            }
        }
    }
}

private struct BalanceContent: View {
    @Environment(\.dynamicTypeSize) private var type
    let summary: EnergySummary

    private func total(_ k: String) -> Double? { summary.totals[k] ?? nil }

    var body: some View {
        let s = summary
        if let c = EnergySankey.coverage(s.start, s.end, s.bucketCount, now: Date()) {
            ErrorNote("Unvollständig: \(c.percent) % des Zeitraums aufgezeichnet, "
                + "\(Fmt.hours(c.missingHours)) fehlen. Die Werte gelten nur für die aufgezeichnete Zeit.")
        }
        TileRow {
            StatTile(label: "PV-Ertrag", value: Fmt.kwh(total("pv")), accent: EmsColor.amber)
            StatTile(label: "Verbrauch", value: Fmt.kwh(total("consumption")), accent: EmsColor.blue)
            StatTile(label: "Netzbezug", value: Fmt.kwh(total("grid_import")), accent: EmsColor.red)
            StatTile(label: "Einspeisung", value: Fmt.kwh(total("grid_export")), accent: EmsColor.green)
        }

        // Breite Karte: Kennzahlen neben dem Diagramm, sonst darunter
        PairLayout(minWidth: 680 * Adaptive.typeFactor(type), leading: 0.62) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Energiefluss").font(.subheadline.weight(.semibold)).padding(.top, 4)
                SankeyDiagram(summary: s)
            }
            VStack(alignment: .leading, spacing: 8) { figures(s) }
        }
    }

    @ViewBuilder
    private func figures(_ s: EnergySummary) -> some View {
        let cons = total("consumption") ?? 0
        if cons > 0 {
            let by = EnergySankey.consumptionBySource(s.flows)
            let parts = EnergySankey.sources.compactMap { src -> String? in
                let v = by[src] ?? 0
                return v <= 0 ? nil : "\(EnergySankey.sourceLabels[src] ?? src) \(Fmt.percent(v / cons * 100))"
            }
            if !parts.isEmpty { KeyValue("Verbrauch gedeckt aus", parts.joined(separator: " · ")) }
        }
        if let v = s.kpi["autarky_pct"]?.doubleValue { KeyValue("Autarkie", Fmt.percent(v)) }
        if let v = s.kpi["self_consumption_pct"]?.doubleValue { KeyValue("Eigenverbrauch PV", Fmt.percent(v)) }
        if let v = s.kpi["grid_cost_eur"]?.doubleValue { KeyValue("Netzkosten", Fmt.eur(v)) }
        if let v = s.kpi["avg_import_price_ct_kwh"]?.doubleValue { KeyValue("Ø Bezugspreis", Fmt.ct(v)) }
        if let v = s.kpi["savings_eur"]?.doubleValue { KeyValue("Ersparnis", Fmt.eur(v), color: EmsColor.green) }
    }
}

/// Sankey als Canvas: Quellen links, Senken rechts, Bänder in der Farbe der Quelle. Mit
/// Endverbrauchern (breakdown) kommt eine dritte Spalte dazu, Rest grau "nicht zugeordnet".
private struct SankeyDiagram: View {
    let summary: EnergySummary
    /// Beschriftung wächst mit der Systemschrift, begrenzt, damit das Diagramm lesbar bleibt
    @ScaledMetric(relativeTo: .caption) private var typeScale: CGFloat = 1

    /// labelH: Platz je Beschriftung, 32 für Name und Wert, 42 wenn ein Name zwei Zeilen braucht
    private func layout(_ height: Double, _ scale: Double, labelH: Double = 32) -> EnergySankey.Layout? {
        EnergySankey.layout(summary.flows, height: height, pad: 8, gap: 12, labelH: labelH * scale,
                            breakdown: summary.breakdown)
    }

    var body: some View {
        let rows = EnergySankey.maxColumn(summary.flows, summary.breakdown)
        let scale = Double(min(max(typeScale, 1), 1.5))
        let minHeight = max(260, Double(rows) * 42 * scale + 36)
        if let layout = layout(minHeight, scale) {
            // Proportional: breitere Karte, höheres Diagramm
            ProportionalHeight(ratio: 0.55, minHeight: minHeight, maxHeight: max(minHeight, 420)) {
                Canvas { ctx, size in
                    // Luft für zweizeilige Namen und größere Schrift am Rand
                    let inset = 10 + 14 * (scale - 1)
                    let height = Double(size.height) - 2 * inset
                    guard var fitted = self.layout(height, scale) else { return }
                    if SankeyPainter(layout: fitted, scale: scale).wrapsNames(ctx, width: Double(size.width)) {
                        fitted = self.layout(height, scale, labelH: 42) ?? fitted
                    }
                    ctx.translateBy(x: 0, y: inset)
                    SankeyPainter(layout: fitted, scale: scale).draw(&ctx, size: size)
                }
                .accessibilityElement()
                .accessibilityLabel(Self.describe(layout))
            }
            Muted("\(Fmt.kwh(layout.totalKwh)) bewegt")
            if layout.devices.contains(where: \.unassigned) {
                Muted("Grau „nicht zugeordnet“: keinem einzelnen Gerät zuzuordnen, weil die Messung je Gerät fehlt.")
            }
        } else {
            Muted("Keine Energieflüsse im Zeitraum.")
        }
    }

    static func describe(_ layout: EnergySankey.Layout) -> String {
        var out = "Energiefluss, \(Fmt.kwh(layout.totalKwh)) bewegt. "
        for l in layout.links {
            out += "\(EnergySankey.sourceLabels[l.source] ?? l.source) zu \(EnergySankey.targetLabels[l.target] ?? l.target) \(Fmt.kwh(l.kwh)). "
        }
        for d in layout.devices where !d.pass {
            out += "\(EnergySankey.targetLabels[d.parent] ?? d.parent): \(d.label) \(Fmt.kwh(d.kwh)). "
        }
        return out
    }
}

private struct SankeyPainter {
    let layout: EnergySankey.Layout
    let scale: Double
    private let nodeW = 10.0

    func draw(_ ctx: inout GraphicsContext, size: CGSize) {
        let threeColumns = !layout.devices.isEmpty
        // Platz für die Beschriftung: so breit wie der längste Name, höchstens ein Teil der Breite
        let width = Double(size.width)
        let sideL = min(labelWidth(layout.left.map { ($0.label, $0.kwh) }, ctx) + 10, width * 0.28)
        let sideR = min(labelWidth(rightNodes, ctx) + 10, width * Self.rightShare)
        let xLeft = sideL
        let xRight = Double(size.width) - sideR - nodeW
        // Mitte weiter links, damit ihre Beschriftung vor der rechten Spalte Platz hat
        let xMid = threeColumns ? xLeft + (xRight - xLeft) * 0.3 : xRight
        let outline = EmsColor.outline

        for l in layout.links {
            band(&ctx, xLeft + nodeW, xMid, l.y0, l.y1, l.h, (SankeyColors.source[l.source] ?? outline).opacity(0.42))
        }
        for l in layout.deviceLinks {
            let unassigned = layout.devices.first { $0.key == l.device }?.unassigned ?? false
            let c = unassigned ? outline : (SankeyColors.sink[l.parent] ?? outline)
            band(&ctx, xMid + nodeW, xRight, l.y0, l.y1, l.h, c.opacity(l.pass ? 0.18 : 0.32))
        }
        for n in layout.left {
            node(&ctx, n.label, n.kwh, n.y, n.h, n.labelCy, xLeft, SankeyColors.source[n.key] ?? outline, labelLeft: true,
                 maxWidth: sideL - 8)
        }
        if !threeColumns {
            for n in layout.right {
                node(&ctx, n.label, n.kwh, n.y, n.h, n.labelCy, xRight, SankeyColors.sink[n.key] ?? outline,
                     labelLeft: false, maxWidth: sideR - 8)
            }
            return
        }
        // Mitte: nur aufgeteilte Senken beschriften (auf einem Schild über den Bändern),
        // durchlaufende stehen rechts
        for n in layout.right {
            let color = SankeyColors.sink[n.key] ?? outline
            if !layout.split.contains(n.key) {
                ctx.fill(Path(CGRect(x: xMid, y: n.y, width: nodeW, height: n.h)), with: .color(color))
                continue
            }
            node(&ctx, n.label, n.kwh, n.y, n.h, n.y + n.h / 2, xMid, color, labelLeft: false,
                 maxWidth: xRight - xMid - nodeW - 12, plate: EmsColor.surface.opacity(0.8))
        }
        for d in layout.devices {
            let color = d.unassigned ? outline : (SankeyColors.sink[d.parent] ?? outline)
            node(&ctx, d.label, d.kwh, d.y, d.h, d.labelCy, xRight, color, labelLeft: false, maxWidth: sideR - 8,
                 labelColor: d.unassigned ? outline : EmsColor.muted,
                 valueColor: d.unassigned ? EmsColor.muted : EmsColor.onBackground,
                 italic: d.unassigned)
        }
    }

    private static let rightShare = 0.4
    private var rightNodes: [(String, Double)] {
        layout.devices.isEmpty ? layout.right.map { ($0.label, $0.kwh) } : layout.devices.map { ($0.label, $0.kwh) }
    }

    /// Passt rechts ein Name auch verkleinert nicht in eine Zeile?
    func wrapsNames(_ ctx: GraphicsContext, width: Double) -> Bool {
        let big = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        let longest = rightNodes.map { name, _ in
            Double(ctx.resolve(Text(name).font(.system(size: 10 * scale))).measure(in: big).width)
        }.max() ?? 0
        return longest > width * Self.rightShare - 8
    }

    private var labelFont: Font { .system(size: 12 * scale) }
    private var valueFont: Font { .system(size: 13 * scale, weight: .semibold) }

    private func labelWidth(_ nodes: [(String, Double)], _ ctx: GraphicsContext) -> Double {
        let big = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        return nodes.map { name, kwh in
            max(Double(ctx.resolve(Text(name).font(labelFont)).measure(in: big).width),
                Double(ctx.resolve(Text(Fmt.kwh(kwh)).font(valueFont)).measure(in: big).width))
        }.max() ?? 0
    }

    private func band(_ ctx: inout GraphicsContext, _ x0: Double, _ x1: Double, _ y0: Double, _ y1: Double,
                      _ h: Double, _ color: Color) {
        let xm = (x0 + x1) / 2
        var path = Path()
        path.move(to: CGPoint(x: x0, y: y0))
        path.addCurve(to: CGPoint(x: x1, y: y1), control1: CGPoint(x: xm, y: y0), control2: CGPoint(x: xm, y: y1))
        path.addLine(to: CGPoint(x: x1, y: y1 + h))
        path.addCurve(to: CGPoint(x: x0, y: y0 + h), control1: CGPoint(x: xm, y: y1 + h), control2: CGPoint(x: xm, y: y0 + h))
        path.closeSubpath()
        ctx.fill(path, with: .color(color))
    }

    private func node(
        _ ctx: inout GraphicsContext,
        _ labelText: String, _ kwh: Double, _ y: Double, _ h: Double, _ labelCy: Double, _ x: Double,
        _ color: Color,
        labelLeft: Bool,
        maxWidth: Double,
        labelColor: Color = EmsColor.muted,
        valueColor: Color = EmsColor.onBackground,
        italic: Bool = false,
        plate: Color? = nil
    ) {
        ctx.fill(Path(CGRect(x: x, y: y, width: nodeW, height: h)), with: .color(color))
        let gap = 6.0
        let width = max(maxWidth, 1)
        let value = ctx.resolve(Text(Fmt.kwh(kwh)).font(valueFont).foregroundColor(valueColor))
        let big = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        func resolved(_ points: Double) -> GraphicsContext.ResolvedText {
            let font = Font.system(size: points * scale)
            return ctx.resolve(Text(labelText).font(italic ? font.italic() : font).foregroundColor(labelColor))
        }
        // Lange Namen: erst etwas kleiner, dann in zwei Zeilen, statt sie abzuschneiden
        var label = resolved(12)
        var ls = label.measure(in: big)
        if ls.width > width {
            label = resolved(10)
            ls = label.measure(in: big)
            if ls.width > width { ls = label.measure(in: CGSize(width: width, height: 26 * scale)) }
        }
        let vs = value.measure(in: big)
        func left(_ w: Double) -> Double { labelLeft ? x - gap - w : x + nodeW + gap }
        if let plate {
            let pw = max(ls.width, vs.width) + 8
            let rect = CGRect(x: left(0) - 4, y: labelCy - ls.height - 2, width: pw, height: ls.height + vs.height + 4)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(plate))
        }
        ctx.draw(label, in: CGRect(x: left(ls.width), y: labelCy - ls.height, width: ls.width + 0.5, height: ls.height + 0.5))
        ctx.draw(value, at: CGPoint(x: left(vs.width), y: labelCy), anchor: .topLeading)
    }
}
