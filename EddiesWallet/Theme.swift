import CoreText
import SwiftUI
import UIKit

// Tokens from the Eddie's Wallet design system (tokens.json), light and dark themes.
enum Palette {
    static let surface = Color(light: 0xFFF8E7, dark: 0x141A2E)
    static let surfaceRaised = Color(light: 0xFFFFFF, dark: 0x1F2745)
    static let surfaceSunken = Color(light: 0xFDEEC3, dark: 0x0E1324)
    static let hairline = Color(light: 0xE6D9B5, dark: 0x34406A)
    static let ink = Color(light: 0x1F2A44, dark: 0xFFF6DF)
    static let inkMuted = Color(light: 0x4F5A75, dark: 0xB9C2DE)
    static let shadow = Color(light: 0x1F2A44, dark: 0x000000)
    static let coin = Color(light: 0xFFC933, dark: 0xFFC933)
    static let onCoin = Color(light: 0x1F2A44, dark: 0x1F2A44)
    static let primary = Color(light: 0x0E7C66, dark: 0x3FD0B0)
    static let onPrimary = Color(light: 0xFFFFFF, dark: 0x0B2A24)
    static let primaryText = Color(light: 0x0B6B57, dark: 0x4FDCBC)
    static let loan = Color(light: 0xC2410C, dark: 0xFF9A5C)
    static let onLoan = Color(light: 0xFFFFFF, dark: 0x2B1204)
    static let loanText = Color(light: 0xB23A08, dark: 0xFFAB76)
    static let chore = Color(light: 0x1D5FBF, dark: 0x7DB2FF)
    static let onChore = Color(light: 0xFFFFFF, dark: 0x0B1E3D)
    static let choreSoft = Color(light: 0xDBE9FF, dark: 0x1C2F57)
    static let choreText = Color(light: 0x1D5FBF, dark: 0x8FBCFF)
}

// Type styles from the design system: Fredoka for headings and amounts, Nunito for everything else.
enum Typography {
    static let displayXL = Font.custom("Fredoka-Bold", size: 44, relativeTo: .largeTitle)
    static let displayLG = Font.custom("Fredoka-Bold", size: 32, relativeTo: .largeTitle)
    static let title = Font.custom("Fredoka-SemiBold", size: 24, relativeTo: .title2)
    static let heading = Font.custom("Fredoka-SemiBold", size: 20, relativeTo: .headline)
    static let moneyXL = Font.custom("Fredoka-Bold", size: 56, relativeTo: .largeTitle)
    static let money = Font.custom("Fredoka-Bold", size: 24, relativeTo: .title2)
    static let bodyLarge = Font.custom("Nunito-SemiBold", size: 18, relativeTo: .body)
    static let body = Font.custom("Nunito-SemiBold", size: 16, relativeTo: .body)
    static let small = Font.custom("Nunito-SemiBold", size: 14, relativeTo: .subheadline)
    static let caption = Font.custom("Nunito-ExtraBold", size: 13, relativeTo: .caption)

    static func registerBundledFonts() {
        for name in ["Fredoka", "Nunito"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

private extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
}
private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255, blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
    }
}
