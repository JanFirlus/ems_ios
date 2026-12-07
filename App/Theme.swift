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
    static let surface = Color(light: 0xFFFFFF, dark: 0x112628)
    static let onBackground = Color(light: 0x0F2A2C, dark: 0xEEF0E8)
    static let muted = Color(light: 0x5B6F70, dark: 0x9DB2B0)
    static let outline = Color(light: 0xD5DAD2, dark: 0x2A5154)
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

/// Karte wie SectionCard in der Android-App.
struct SectionCard<Content: View>: View {
    let title: String?
    @ViewBuilder let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.headline).foregroundStyle(EmsColor.onBackground)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(EmsColor.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(EmsColor.outline, lineWidth: 0.5))
    }
}
