import SwiftUI

enum GlassTheme {
    // Core dark obsidian & violet palette matching the design reference
    static let background = Color(hex: 0x090910)
    static let violetGlow = Color(hex: 0x6D5BFF)
    static let lavenderGlow = Color(hex: 0xA292FF)
    static let warmChampagne = Color(hex: 0xE7B89C)

    // Rich dark frosted-glass surfaces (prevents milky gray washout over bright glow orbs)
    static let cardTint = Color(hex: 0x121322).opacity(0.78)
    static let cardTintSelected = Color(hex: 0x1C193B).opacity(0.86)
    static let innerSurface = Color.white.opacity(0.06)
    static let innerBorder = Color.white.opacity(0.12)
    static let inputWell = Color(hex: 0x0B0C16).opacity(0.62)
    static let cardBorder = Color.white.opacity(0.16)

    // High-contrast typography tokens
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.78)
    static let textMuted = Color.white.opacity(0.56)
    static let success = Color(hex: 0x4CD964)
    static let warning = Color(hex: 0xFFB86C)

    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x9B89FF), Color(hex: 0x6355FF), Color(hex: 0xE7B89C)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// High-contrast primary CTA gradient designed for crisp `.white` text.
    static var ctaGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x7E6BFF), Color(hex: 0x5B49F5)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Top-edge specular highlight border for authentic Apple dark glass.
    static var specularBorder: LinearGradient {
        LinearGradient(
            colors: [.white.opacity(0.28), .white.opacity(0.10), .white.opacity(0.04)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Ambient multi-orb backdrop matching the purple + warm champagne glass aesthetic.
/// Uses `.overlay` + `.clipped()` so large blur orbs NEVER expand the parent ZStack width beyond the screen.
struct AmbientGlassBackground: View {
    var warmCenter: Bool = false

    var body: some View {
        GlassTheme.background
            .overlay {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.violetGlow.opacity(0.52), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 240
                            )
                        )
                        .frame(width: 420, height: 420)
                        .offset(x: -110, y: -250)
                        .blur(radius: 30)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.lavenderGlow.opacity(0.38), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 220
                            )
                        )
                        .frame(width: 360, height: 360)
                        .offset(x: 120, y: -210)
                        .blur(radius: 35)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.warmChampagne.opacity(warmCenter ? 0.38 : 0.25), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 240
                            )
                        )
                        .frame(width: 400, height: 400)
                        .offset(x: warmCenter ? 0 : -40, y: warmCenter ? 20 : 270)
                        .blur(radius: 40)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.violetGlow.opacity(0.32), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 220
                            )
                        )
                        .frame(width: 340, height: 340)
                        .offset(x: 110, y: 300)
                        .blur(radius: 30)
                }
                .allowsHitTesting(false)
            }
            .clipped()
            .ignoresSafeArea()
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var isSelected: Bool = false
    var accentTint: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(isSelected ? GlassTheme.cardTintSelected : GlassTheme.cardTint)
                    if isSelected, let accentTint {
                        shape.fill(accentTint.opacity(0.14))
                    }
                }
            )
            .clipShape(shape)
            .overlay(
                shape.strokeBorder(
                    isSelected
                        ? AnyShapeStyle(GlassTheme.accentGradient)
                        : AnyShapeStyle(GlassTheme.specularBorder),
                    lineWidth: isSelected ? 1.6 : 1
                )
            )
            .shadow(color: .black.opacity(0.38), radius: 18, x: 0, y: 10)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, isSelected: Bool = false, accentTint: Color? = nil) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, isSelected: isSelected, accentTint: accentTint))
    }
}

/// Glowing circular CTA button (matches the Next & Mic buttons in the design reference).
struct GlowingCircleButton: View {
    let systemImage: String
    var size: CGFloat = 62
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.white, GlassTheme.warmChampagne.opacity(0.95), GlassTheme.violetGlow],
                            center: .center,
                            startRadius: 2,
                            endRadius: size * 0.65
                        )
                    )
                    .frame(width: size, height: size)
                    .shadow(color: GlassTheme.lavenderGlow.opacity(0.75), radius: 18, x: 0, y: 4)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(0.55), lineWidth: 1.2)
                    )

                Image(systemName: systemImage)
                    .font(.system(size: size * 0.36, weight: .semibold))
                    .foregroundStyle(GlassTheme.background)
            }
        }
        .buttonStyle(.plain)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
