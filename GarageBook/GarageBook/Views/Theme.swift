//
//  Theme.swift
//  GarageBook
//
//  The app's look in one place: colors (light + dark), fonts and the card style.
//  Change a color here and every screen follows.
//

import SwiftUI
import UIKit

// MARK: - Colors

extension Color {
    /// Color from a hex number, e.g. Color(hex: 0xFF7A1A).
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    /// A color that switches automatically between light and dark mode.
    init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }

    // "Night Run" look: near-black surfaces with a teal accent. The app is always dark.
    static let gbBackground = Color(hex: 0x070B10)
    static let gbCard = Color(hex: 0x0E161D)
    static let gbCardBorder = Color(hex: 0x1B2B35)
    static let gbAccent = Color(hex: 0x2DD4BF)
    /// Text and icons that sit on top of the accent gradient.
    static let gbOnAccent = Color(hex: 0x05080F)
    static let gbSecondaryText = Color(hex: 0x8FA9B3)
}

enum GBStyle {
    /// Teal gradient used for icons, placeholders, buttons and progress bars.
    static let accentGradient = LinearGradient(
        colors: [Color(hex: 0x2DD4BF), Color(hex: 0x0891B2)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// One color per service category, reused by lists and charts.
extension ServiceCategory {
    var color: Color {
        switch self {
        case .oil: return Color(hex: 0xFBBF24)
        case .tires: return Color(hex: 0x64748B)
        case .brakes: return Color(hex: 0xEF4444)
        case .fuel: return Color(hex: 0x14B8A6)
        case .mod: return Color(hex: 0x8B5CF6)
        case .other: return Color(hex: 0x9CA3AF)
        }
    }
}

// MARK: - Fonts

extension Font {
    static let gbTitle = Font.system(.title2, design: .rounded, weight: .bold)
    static let gbHeadline = Font.system(.headline, design: .rounded, weight: .semibold)
    /// Monospaced numbers for the odometer look.
    static let gbOdometer = Font.system(.headline, design: .monospaced, weight: .bold)
}

// MARK: - Card style

struct GBCardStyle: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.gbCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.gbCardBorder, lineWidth: 1)
            )
    }
}

extension View {
    /// Rounded card with a soft border. Use on rows and tiles.
    func gbCard(padding: CGFloat = 16) -> some View {
        modifier(GBCardStyle(padding: padding))
    }
}
