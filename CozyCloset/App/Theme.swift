import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }

    /// "#RRGGBB" from content JSON. Falls back to gray on a bad value.
    init(hexString: String) {
        let clean = hexString.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        self.init(hex: UInt32(clean, radix: 16) ?? 0x999999)
    }
}

/// Colors and type from the approved Cozy Closet mockup (v2).
enum Theme {
    static let linen = Color(hex: 0xF6F1EA)
    static let paper = Color(hex: 0xFBF8F3)
    static let card = Color.white
    static let cardShadow = Color(hex: 0xE6DCCF)
    static let chip = Color(hex: 0xEFE9E1)
    static let ink = Color(hex: 0x2E3440)
    static let inkSoft = Color(hex: 0x3F4552)
    static let muted = Color(hex: 0x5E6470)
    static let teal = Color(hex: 0x2C6E68)
    static let tealDark = Color(hex: 0x1F504C)
    static let terracotta = Color(hex: 0xB8592F)
    static let terracottaInk = Color(hex: 0x7A3A1E)
    static let terracottaSoft = Color(hex: 0xF8E3D8)
    static let terracottaShadow = Color(hex: 0xE8C5B2)
    static let warning = Color(hex: 0x9E3B2E)
    static let wrongRing = Color(hex: 0xD27A6B)
    static let wood = Color(hex: 0xC9AE8F)
    static let woodDark = Color(hex: 0xA9876A)
    static let woodInk = Color(hex: 0x3E2E20)
    static let gold = Color(hex: 0xA0711C)
    static let heart = Color(hex: 0xD2566A)
}

extension Font {
    /// Headings. The mockup uses Outfit; SF Rounded is the built-in stand-in until the font is bundled.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func ui(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// Big teal call-to-action with the "pressable" bottom lip from the mockup.
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.teal
    var shadow: Color = Theme.tealDark
    var height: CGFloat = 58

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.display(20, .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(color)
                    .shadow(color: shadow, radius: 0, y: configuration.isPressed ? 1 : 5)
            )
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// Terracotta button for anything that plays an ad or grants a reward.
struct RewardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ui(16, .heavy))
            .foregroundStyle(Theme.terracottaInk)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.terracottaSoft)
                    .shadow(color: Theme.terracottaShadow, radius: 0, y: configuration.isPressed ? 1 : 4)
            )
            .offset(y: configuration.isPressed ? 3 : 0)
    }
}

/// Small white pill button (tools row, header buttons).
struct SoftButtonStyle: ButtonStyle {
    var background: Color = Theme.card
    var shadow: Color = Theme.cardShadow

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(background)
                    .shadow(color: shadow, radius: 0, y: configuration.isPressed ? 1 : 3)
            )
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}

struct CardBackground: ViewModifier {
    var radius: CGFloat = 22
    var fill: Color = Theme.card

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(fill)
                .shadow(color: Theme.cardShadow, radius: 0, y: 3)
        )
    }
}

extension View {
    func card(radius: CGFloat = 22, fill: Color = Theme.card) -> some View {
        modifier(CardBackground(radius: radius, fill: fill))
    }
}
