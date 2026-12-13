import SwiftUI

/// Kleuren en stijl: zonnig, retro, een beetje zwembad-op-zondag.
enum Theme {
    static let cream = Color(red: 0.953, green: 0.914, blue: 0.824)
    static let paper = Color(red: 0.992, green: 0.973, blue: 0.929)
    static let ink = Color(red: 0.122, green: 0.102, blue: 0.180)
    static let coral = Color(red: 1.0, green: 0.420, blue: 0.341)
    static let teal = Color(red: 0.122, green: 0.710, blue: 0.659)
    static let sun = Color(red: 1.0, green: 0.757, blue: 0.271)
    static let lilac = Color(red: 0.722, green: 0.631, blue: 1.0)

    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }
    static func body(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .rounded) }
    static func mono(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .monospaced) }
}

/// Paneel met dikke rand en een harde schaduw.
struct RetroPanel: ViewModifier {
    var fill: Color = Theme.paper
    var radius: CGFloat = 14
    var shadow: CGFloat = 4

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Theme.ink, lineWidth: 2.5))
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Theme.ink)
                    .offset(x: shadow, y: shadow)
            )
    }
}

extension View {
    func retroPanel(fill: Color = Theme.paper, radius: CGFloat = 14, shadow: CGFloat = 4) -> some View {
        modifier(RetroPanel(fill: fill, radius: radius, shadow: shadow))
    }
}

/// Knop die bij indrukken 'inzakt' in zijn schaduw.
struct RetroButtonStyle: ButtonStyle {
    var fill: Color = Theme.sun
    var radius: CGFloat = 12

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(Theme.ink)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Theme.ink, lineWidth: 2.5))
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Theme.ink)
                    .offset(x: pressed ? 0 : 3, y: pressed ? 0 : 3)
            )
            .offset(x: pressed ? 3 : 0, y: pressed ? 3 : 0)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

/// Gekleurde strepen, zoals op een oude badhanddoek.
struct Stripes: View {
    var colors: [Color] = [Theme.coral, Theme.sun, Theme.teal, Theme.lilac]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(colors.indices, id: \.self) { i in
                colors[i].frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}
