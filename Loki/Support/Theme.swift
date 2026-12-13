import SwiftUI

enum Theme {
    static let accent = Color(red: 0.24, green: 0.83, blue: 0.78)       // teal
    static let accentDeep = Color(red: 0.36, green: 0.42, blue: 0.98)   // indigo
    static let danger = Color(red: 1.0, green: 0.36, blue: 0.40)
    static let warning = Color(red: 1.0, green: 0.76, blue: 0.30)
    static let surface = Color(white: 0.08)
    static let stroke = Color.white.opacity(0.08)

    static let accentGradient = LinearGradient(colors: [accent, accentDeep],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
    static let dangerGradient = LinearGradient(colors: [danger, Color(red: 0.85, green: 0.2, blue: 0.45)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)

    static let cornerRadius: CGFloat = 22
    static let spring = Animation.spring(response: 0.42, dampingFraction: 0.82)
}

/// Frosted, hairline-bordered card used for every floating panel.
struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = Theme.cornerRadius

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 24, y: 10)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = Theme.cornerRadius) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }
}

/// Large pill button with a gradient fill.
struct PrimaryButtonStyle: ButtonStyle {
    var gradient: LinearGradient = Theme.accentGradient

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Subtle translucent button for secondary actions.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.white.opacity(configuration.isPressed ? 0.16 : 0.09),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Round icon button used for floating map controls.
struct CircleIconButtonStyle: ButtonStyle {
    var size: CGFloat = 46

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.primary)
            .frame(width: size, height: size)
            .background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().strokeBorder(Theme.stroke, lineWidth: 1))
            .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
