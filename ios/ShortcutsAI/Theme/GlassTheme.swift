import SwiftUI

enum GlassTheme {
    // Core dark obsidian & violet palette matching the design reference
    static let background = Color(hex: 0x090910)
    static let violetGlow = Color(hex: 0x6D5BFF)
    static let lavenderGlow = Color(hex: 0x9C8BFF)
    static let warmChampagne = Color(hex: 0xE7B89C)
    static let cardFill = Color.white.opacity(0.08)
    static let cardFillStrong = Color.white.opacity(0.13)
    static let cardBorder = Color.white.opacity(0.16)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let textMuted = Color.white.opacity(0.45)
    static let success = Color(hex: 0x4CD964)
    static let warning = Color(hex: 0xFFB86C)

    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x8F7BFF), Color(hex: 0x6355FF), Color(hex: 0xE7B89C)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var pillGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x7D6BFF).opacity(0.85), Color(hex: 0xA896FF).opacity(0.55)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Ambient multi-orb backdrop matching the purple + warm champagne glass aesthetic.
/// Uses `.background` + `.clipped()` so large blur orbs NEVER expand the parent ZStack width beyond the screen.
struct AmbientGlassBackground: View {
    var warmCenter: Bool = false

    var body: some View {
        GlassTheme.background
            .overlay {
                ZStack {
                    // Top-left violet glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.violetGlow.opacity(0.55), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 240
                            )
                        )
                        .frame(width: 420, height: 420)
                        .offset(x: -110, y: -250)
                        .blur(radius: 30)

                    // Top-right lavender mist
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.lavenderGlow.opacity(0.42), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 220
                            )
                        )
                        .frame(width: 360, height: 360)
                        .offset(x: 120, y: -210)
                        .blur(radius: 35)

                    // Warm champagne center/bottom aura
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.warmChampagne.opacity(warmCenter ? 0.42 : 0.28), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 240
                            )
                        )
                        .frame(width: 400, height: 400)
                        .offset(x: warmCenter ? 0 : -40, y: warmCenter ? 20 : 270)
                        .blur(radius: 40)

                    // Bottom-right indigo depth
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [GlassTheme.violetGlow.opacity(0.35), .clear],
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

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(isSelected ? GlassTheme.cardFillStrong : GlassTheme.cardFill)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? AnyShapeStyle(GlassTheme.accentGradient)
                            : AnyShapeStyle(GlassTheme.cardBorder),
                        lineWidth: isSelected ? 1.8 : 1
                    )
            )
            .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, isSelected: Bool = false) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, isSelected: isSelected))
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
