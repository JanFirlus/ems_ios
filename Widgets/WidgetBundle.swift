import SwiftUI
import WidgetKit

@main
struct EMSWidgets: WidgetBundle {
    var body: some Widget {
        EnergyWidget()
        VehiclesWidget()
        PriceWidget()
        DayWidget()
    }
}
