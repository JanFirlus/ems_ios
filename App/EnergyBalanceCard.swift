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

            HStack {
                Button {
                    date = EnergySankey.shift(date, period, -1)
                } label: {
                    Image(systemName: "chevron.left").frame(width: 36, height: 36)
                }
                .accessibilityLabel("Zurück")
                Spacer()
                Text(EnergySankey.title(date, period, today: today)).font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    date = next
                } label: {
                    Image(systemName: "chevron.right").frame(width: 36, height: 36)
                }
                .disabled(EnergySankey.isFuture(next, period, today: today))
                .accessibilityLabel("Weiter")
            }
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
    let summary: EnergySummary

    private func total(_ k: String) -> Double? { summary.totals[k] ?? nil }

    var body: some View {
        let s = summary
        if let c = EnergySankey.coverage(s.start, s.end, s.bucketCount, now: Date()) {
            ErrorNote("Unvollständig: \(c.percent) % des Zeitraums aufgezeichnet, "
                + "\(Fmt.hours(c.missingHours)) fehlen. Die Werte gelten nur für die aufgezeichnete Zeit.")
        }
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow {
                StatTile(label: "PV-Ertrag", value: Fmt.kwh(total("pv")), accent: EmsColor.amber)
                StatTile(label: "Verbrauch", value: Fmt.kwh(total("consumption")), accent: EmsColor.blue)
            }
            GridRow {
                StatTile(label: "Netzbezug", value: Fmt.kwh(total("grid_import")), accent: EmsColor.red)
                StatTile(label: "Einspeisung", value: Fmt.kwh(total("grid_export")), accent: EmsColor.green)
            }
        }

        Text("Energiefluss").font(.subheadline.weight(.semibold)).padding(.top, 4)
        SankeyDiagram(summary: s)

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

    var body: some View {
        let rows = EnergySankey.maxColumn(summary.flows, summary.breakdown)
        let height = Double(max(260, rows * 40 + 16))
        if let layout = EnergySankey.layout(summary.flows, height: height, pad: 8, gap: 12, labelH: 32,
                                            breakdown: summary.breakdown) {
            Canvas { ctx, size in SankeyPainter(layout: layout).draw(&ctx, size: size) }
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel(Self.describe(layout))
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
    private let nodeW = 10.0

    func draw(_ ctx: inout GraphicsContext, size: CGSize) {
        let threeColumns = !layout.devices.isEmpty
        let narrow = size.width < 420
        // Mit Endverbrauchern: links nur Quellen (kurz), rechts Gerätenamen (länger)
        let sideL: Double = threeColumns ? (narrow ? 72 : 96) : (narrow ? 84 : 112)
        let sideR: Double = threeColumns ? (narrow ? 96 : 128) : sideL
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
        var labelFont = Font.system(size: 12)
        if italic { labelFont = labelFont.italic() }
        let label = ctx.resolve(Text(fit(labelText, width: width, font: labelFont, ctx: ctx)).font(labelFont)
            .foregroundColor(labelColor))
        let value = ctx.resolve(Text(Fmt.kwh(kwh)).font(.system(size: 13, weight: .semibold)).foregroundColor(valueColor))
        let big = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        let ls = label.measure(in: big)
        let vs = value.measure(in: big)
        func left(_ w: Double) -> Double { labelLeft ? x - gap - w : x + nodeW + gap }
        if let plate {
            let pw = max(ls.width, vs.width) + 8
            let rect = CGRect(x: left(0) - 4, y: labelCy - ls.height - 2, width: pw, height: ls.height + vs.height + 4)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(plate))
        }
        ctx.draw(label, at: CGPoint(x: left(ls.width), y: labelCy - ls.height), anchor: .topLeading)
        ctx.draw(value, at: CGPoint(x: left(vs.width), y: labelCy), anchor: .topLeading)
    }

    /// Text auf [width] kürzen (mit "…"), wie TextOverflow.Ellipsis.
    private func fit(_ text: String, width: Double, font: Font, ctx: GraphicsContext) -> String {
        let big = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        func w(_ s: String) -> Double { ctx.resolve(Text(s).font(font)).measure(in: big).width }
        if w(text) <= width { return text }
        var chars = Array(text)
        while !chars.isEmpty {
            chars.removeLast()
            let candidate = String(chars).trimmingCharacters(in: .whitespaces) + "…"
            if w(candidate) <= width { return candidate }
        }
        return "…"
    }
}
