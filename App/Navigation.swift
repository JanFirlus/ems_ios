import EMSCore
import SwiftUI

extension AppTab {
    var title: String {
        switch self {
        case .overview: return "Übersicht"
        case .charging: return "Laden"
        case .heating: return "Heizung"
        case .devices: return "Geräte"
        #if AI_ASSISTANT
        case .assistant: return "KI"
        #endif
        case .account: return "Konto"
        }
    }

    var icon: String {
        switch self {
        case .overview: return "house"
        case .charging: return "ev.charger"
        case .heating: return "thermometer.medium"
        case .devices: return "square.grid.2x2"
        #if AI_ASSISTANT
        case .assistant: return "bubble.left.and.bubble.right"
        #endif
        case .account: return "person.crop.circle"
        }
    }
}

/// Seitliche Navigation für breite Fenster: ausgeklappt mit Beschriftung daneben, eingeklappt als
/// schmale Leiste mit Symbolen. So bleibt jeder Bereich mit einem Tipp erreichbar.
struct Sidebar: View {
    let tabs: [AppTab]
    @Binding var selection: AppTab
    @Binding var expanded: Bool
    @ScaledMetric(relativeTo: .body) private var expandedWidth: CGFloat = 220
    @ScaledMetric(relativeTo: .caption2) private var railWidth: CGFloat = 80

    var body: some View {
        ScrollView {
            VStack(alignment: expanded ? .leading : .center, spacing: 6) {
                header.padding(.bottom, 10)
                ForEach(tabs, id: \.self) { tab in item(tab) }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: expanded ? min(expandedWidth, 300) : min(railWidth, 112))
        .background(EmsColor.surface.ignoresSafeArea())
        .overlay(alignment: .trailing) {
            Rectangle().fill(EmsColor.outline.opacity(0.6)).frame(width: 1).ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var header: some View {
        let toggle = Button {
            withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
        } label: {
            Image(systemName: "sidebar.leading").font(.title3).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(EmsColor.primary)
        .accessibilityLabel(expanded ? "Navigation einklappen" : "Navigation ausklappen")
        .accessibilityIdentifier("sidebar.toggle")

        if expanded {
            HStack(spacing: 10) {
                mark
                Text("Webservice Firlus").font(.subheadline.weight(.semibold)).foregroundStyle(EmsColor.onBackground)
                Spacer(minLength: 0)
                toggle
            }
            .padding(.leading, 6)
        } else {
            VStack(spacing: 6) {
                mark
                toggle
            }
        }
    }

    private var mark: some View {
        Image("BrandMark")
            .resizable()
            .frame(width: 36, height: 36)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityHidden(true)
    }

    private func item(_ tab: AppTab) -> some View {
        let selected = tab == selection
        // Gleiche View in beiden Zuständen, nur anders angeordnet
        let layout = expanded ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 4))
        return Button {
            selection = tab
        } label: {
            layout {
                Image(systemName: tab.icon).font(.title3).frame(minWidth: 28)
                Text(tab.title)
                    .font(expanded ? .body : .caption2)
                    .fontWeight(selected ? .semibold : .regular)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if expanded { Spacer(minLength: 0) }
            }
            .foregroundStyle(selected ? EmsColor.primary : EmsColor.onBackground)
            .padding(.horizontal, expanded ? 12 : 2)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? EmsColor.primary.opacity(0.14) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("nav.\(tab.title)")
    }
}
