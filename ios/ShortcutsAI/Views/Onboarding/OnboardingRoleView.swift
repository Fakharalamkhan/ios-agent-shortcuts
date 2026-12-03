import SwiftUI

/// Onboarding Page 1 (01/02) — "Choose Your Smart Role" with crisp dark-glass role cards.
struct OnboardingRoleView: View {
    @Binding var selectedRole: UserRole
    var onNext: () -> Void

    var body: some View {
        ZStack {
            AmbientGlassBackground()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(.white.opacity(0.9))
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(GlassTheme.cardTint))
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                        }
                        .padding(.top, 8)

                        // Staggered 2x2 role cards with balanced spacing
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 12) {
                                roleCard(.student)
                                roleCard(.freelancer)
                            }
                            VStack(spacing: 12) {
                                Spacer().frame(height: 14)
                                roleCard(.worker)
                                roleCard(.other)
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Choose Your")
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Smart Role")
                                .font(.system(size: 34, weight: .medium, design: .serif))
                                .italic()
                                .foregroundStyle(.white)

                            Text("Pick your style so Shortcuts AI prepares starter automations tailored to your daily flow.")
                                .font(.subheadline)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 4)
                        }
                        .padding(.top, 6)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }

                // Pinned bottom bar (01 / 02 + Next)
                HStack {
                    HStack(spacing: 6) {
                        Capsule()
                            .fill(GlassTheme.accentGradient)
                            .frame(width: 24, height: 6)
                        Circle()
                            .fill(Color.white.opacity(0.3))
                            .frame(width: 6, height: 6)
                        Text("01 / 02")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(GlassTheme.textSecondary)
                            .padding(.leading, 4)
                    }

                    Spacer()

                    GlowingCircleButton(systemImage: "chevron.right", size: 58) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onNext()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
    }

    private func roleCard(_ role: UserRole) -> some View {
        let active = selectedRole == role
        let accent = Color(hex: role.accentHex)

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedRole = role
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(accent.opacity(0.24))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(accent.opacity(0.45), lineWidth: 1)
                            )
                            .frame(width: 46, height: 46)
                        Image(systemName: role.symbol)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    if active {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(GlassTheme.warmChampagne)
                    } else {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1.5)
                            .frame(width: 22, height: 22)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 4) {
                    Text(role.rawValue)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Text(role.tagline)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 162, alignment: .topLeading)
            .glassCard(cornerRadius: 22, isSelected: active, accentTint: accent)
        }
        .buttonStyle(.plain)
    }
}
