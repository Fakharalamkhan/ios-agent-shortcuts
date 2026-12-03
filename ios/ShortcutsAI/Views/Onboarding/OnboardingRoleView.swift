import SwiftUI

/// Onboarding Page 1 (01/02) — "Choose Your Smart Role" matching the staggered glass card layout.
struct OnboardingRoleView: View {
    @Binding var selectedRole: UserRole
    var onNext: () -> Void

    var body: some View {
        ZStack {
            AmbientGlassBackground()

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Color.white.opacity(0.1)))
                }
                .padding(.top, 8)

                Spacer(minLength: 14)

                // Staggered 2x2 role cards matching the reference image
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 12) {
                        roleCard(.student, height: 152)
                        roleCard(.freelancer, height: 152)
                    }
                    VStack(spacing: 12) {
                        Spacer().frame(height: 22)
                        roleCard(.worker, height: 152)
                        roleCard(.other, height: 152)
                    }
                }

                Spacer(minLength: 18)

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

                Spacer(minLength: 16)

                HStack {
                    // Page indicator (01 / 02)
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
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 20)
        }
    }

    private func roleCard(_ role: UserRole, height: CGFloat) -> some View {
        let active = selectedRole == role
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedRole = role
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(role.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    if active {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(GlassTheme.warmChampagne)
                            .font(.subheadline)
                    }
                }

                Spacer(minLength: 2)

                ZStack {
                    Circle()
                        .fill(Color(hex: role.accentHex).opacity(0.32))
                        .frame(width: 52, height: 52)
                        .blur(radius: 6)
                    Image(systemName: role.symbol)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)

                Spacer(minLength: 2)

                Text(role.tagline)
                    .font(.caption2)
                    .foregroundStyle(GlassTheme.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading)
            .glassCard(cornerRadius: 22, isSelected: active)
        }
        .buttonStyle(.plain)
    }
}
