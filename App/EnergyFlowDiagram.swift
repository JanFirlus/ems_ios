import EMSCore
import SwiftUI

/// Energiefluss-Diagramm (wie EnergyFlowDiagram.kt): PV oben, Netz links, Haus in der Mitte,
/// Akku rechts. Laufende Striche zeigen, wohin Energie gerade fließt.
/// Koordinaten im 480×280-Raster wie das SVG im Web-Dashboard, auf die Kartenbreite skaliert.
/// dimmed: Werte veraltet oder Verbindung weg – abgeblendet, Flüsse stehen still.
struct EnergyFlowDiagram: View {
    let flow: EnergyFlow
    let dimmed: Bool
    let description: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let viewW = 480.0
    private static let viewH = 280.0
    private static let dash = 8.0
    private static let gap = 7.0

    var body: some View {
        let animate = !dimmed && !reduceMotion && !EMSApp.still
        TimelineView(.animation(minimumInterval: nil, paused: !animate)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let phase = animate ? t.truncatingRemainder(dividingBy: 0.9) / 0.9 : nil
            Canvas { ctx, size in draw(&ctx, size: size, phase: phase) }
        }
        .aspectRatio(Self.viewW / Self.viewH, contentMode: .fit)
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
        .opacity(dimmed ? 0.45 : 1)
        .accessibilityElement()
        .accessibilityLabel(description)
    }

    /// Systemschrift größer als normal: Beschriftung im Diagramm wächst mit, soweit sie hineinpasst
    @ScaledMetric(relativeTo: .caption) private var typeScale: CGFloat = 1

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, phase: Double?) {
        let s = Double(size.width) / Self.viewW
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * s, y: y * s) }
        let links = EnergyFlows.links(flow)
        let grid = EnergyFlows.gridNetW(flow)
        let battery = flow.batteryPowerW
        let gridColor: Color
        if let grid, grid < -EnergyFlows.noiseW {
            gridColor = EmsColor.green
        } else if let grid, grid > EnergyFlows.noiseW {
            gridColor = EmsColor.red
        } else {
            gridColor = EmsColor.outline
        }

        if links.pvToHouse != nil { flowLine(&ctx, p(240, 98), p(240, 150), EmsColor.amber, s, phase) }
        if links.gridToHouse != nil { flowLine(&ctx, p(118, 200), p(186, 200), EmsColor.red, s, phase) }
        if links.houseToGrid != nil { flowLine(&ctx, p(186, 200), p(118, 200), EmsColor.green, s, phase) }
        if links.houseToBattery != nil { flowLine(&ctx, p(294, 200), p(362, 200), EmsColor.purple, s, phase) }
        if links.batteryToHouse != nil { flowLine(&ctx, p(362, 200), p(294, 200), EmsColor.purple, s, phase) }

        node(&ctx, p(240, 52), 44 * s, EmsColor.amber, "PV", Fmt.power(flow.pvProductionW), s)
        node(&ctx, p(72, 200), 44 * s, gridColor, "Netz", grid.map { Fmt.power(abs($0)) } ?? "–", s)
        node(&ctx, p(240, 200), 52 * s, EmsColor.blue, "Haus", Fmt.power(flow.houseConsumptionW), s)
        node(&ctx, p(408, 200), 44 * s, EmsColor.purple, "Akku", battery.map { Fmt.power(abs($0)) } ?? "–", s)

        if let consumer = flow.consumerW, consumer > 0 {
            centeredText(&ctx, "davon Verbraucher \(Fmt.power(consumer))", p(240, 267), 11 * s, EmsColor.muted, maxWidth: 176 * s)
        }
        if let soc = flow.batterySocPercent {
            centeredText(&ctx, "\(Fmt.roundInt(soc)) % geladen", p(408, 258), 11 * s, EmsColor.muted, maxWidth: 124 * s)
        }
    }

    private func flowLine(_ ctx: inout GraphicsContext, _ from: CGPoint, _ to: CGPoint, _ color: Color, _ s: Double,
                          _ phase: Double?) {
        let angle = Double(atan2(to.y - from.y, to.x - from.x))
        let head = 9 * s
        // Linie endet vor der Pfeilspitze, sonst ragt der runde Linienabschluss heraus
        let lineEnd = CGPoint(x: to.x - cos(angle) * head * 0.6, y: to.y - sin(angle) * head * 0.6)
        var line = Path()
        line.move(to: from)
        line.addLine(to: lineEnd)
        let style: StrokeStyle
        if let phase {
            let period = (Self.dash + Self.gap) * s
            // Phase rückwärts zählen, damit die Striche von "from" nach "to" wandern
            style = StrokeStyle(lineWidth: 4 * s, lineCap: .butt, dash: [Self.dash * s, Self.gap * s],
                                dashPhase: (1 - phase) * period)
        } else {
            style = StrokeStyle(lineWidth: 4 * s, lineCap: .round)
        }
        ctx.stroke(line, with: .color(color), style: style)

        var arrow = Path()
        arrow.move(to: to)
        arrow.addLine(to: CGPoint(x: to.x - cos(angle - 0.5) * head, y: to.y - sin(angle - 0.5) * head))
        arrow.addLine(to: CGPoint(x: to.x - cos(angle + 0.5) * head, y: to.y - sin(angle + 0.5) * head))
        arrow.closeSubpath()
        ctx.fill(arrow, with: .color(color))
    }

    private func node(_ ctx: inout GraphicsContext, _ center: CGPoint, _ radius: Double, _ stroke: Color,
                      _ label: String, _ value: String, _ s: Double) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        let circle = Path(ellipseIn: rect)
        ctx.fill(circle, with: .color(EmsColor.surfaceHigh))
        ctx.stroke(circle, with: .color(stroke), lineWidth: 3 * s)
        centeredText(&ctx, label, CGPoint(x: center.x, y: center.y - 9 * s), 12 * s, EmsColor.muted,
                     maxWidth: radius * 1.6)
        centeredText(&ctx, value, CGPoint(x: center.x, y: center.y + 11 * s), 15 * s, EmsColor.onBackground,
                     weight: .semibold, maxWidth: radius * 1.6)
    }

    private func centeredText(_ ctx: inout GraphicsContext, _ text: String, _ center: CGPoint, _ size: Double,
                              _ color: Color, weight: Font.Weight = .regular, maxWidth: Double) {
        // Auf schmalen Karten nicht unter 11 pt, bei großer Systemschrift größer, aber nie breiter als der Platz
        let wanted = min(max(size, 11) * min(max(Double(typeScale), 1), 1.4), max(size * 1.25, 11))
        func resolved(_ points: Double) -> GraphicsContext.ResolvedText {
            ctx.resolve(Text(text).font(.system(size: points, weight: weight)).foregroundColor(color))
        }
        let big = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        let width = Double(resolved(wanted).measure(in: big).width)
        ctx.draw(resolved(width > maxWidth ? wanted * maxWidth / width : wanted), at: center, anchor: .center)
    }
}
