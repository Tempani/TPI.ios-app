import SwiftUI

/// Tempani brand tokens — luxury minimalist (WebFront + reference design).
enum TempaniTheme {
    static let bg = Color(hex: 0xFFFFFF)
    static let surface = Color(hex: 0xF6F5F2)
    static let blush = Color(hex: 0xF3E8EB)
    static let ink = Color(hex: 0x141414)
    static let muted = Color(hex: 0x6B6B6B)
    static let accent = Color(hex: 0x6B1E2A)
    static let accentHover = Color(hex: 0x571823)
    static let border = Color(hex: 0xE5E5E5)
    static let success = Color(hex: 0x2F6B4F)

    static let cornerRadius: CGFloat = 14
    static let cardRadius: CGFloat = 16
    static let pillRadius: CGFloat = 28

    enum Fonts {
        static func display(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
            .custom(displayPostScript(for: weight), size: size)
        }

        static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
            .custom(bodyPostScript(for: weight), size: size)
        }

        /// PostScript names from bundled Cormorant Garamond / Manrope TTFs.
        private static func displayPostScript(for weight: Font.Weight) -> String {
            switch weight {
            case .bold, .heavy, .black: return "CormorantGaramondLight-Bold"
            case .semibold: return "CormorantGaramondLight-SemiBold"
            case .medium: return "CormorantGaramondLight-Medium"
            default: return "CormorantGaramondLight-Regular"
            }
        }

        private static func bodyPostScript(for weight: Font.Weight) -> String {
            switch weight {
            case .heavy, .black: return "ManropeExtraLight-ExtraBold"
            case .bold: return "ManropeExtraLight-Bold"
            case .semibold: return "ManropeExtraLight-SemiBold"
            case .medium: return "ManropeExtraLight-Medium"
            default: return "ManropeExtraLight-Regular"
            }
        }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
