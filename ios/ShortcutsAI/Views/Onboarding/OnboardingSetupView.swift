import SwiftUI

/// Onboarding Page 2 (02/02) — First Name, Preferred Trigger & On-Device Privacy Promise.
struct OnboardingSetupView: View {
    @Binding var firstName: String
    @Binding var selectedTrigger: TriggerType
    var selectedRole: UserRole
    var onBack: () -> Void
    var onFinish: () -> Void

    private let triggerChoices: [TriggerType] = [.voicePhrase, .actionButton, .backTap]

    var body: some View {
        ZStack {
            AmbientGlassBackground(warmCenter: true)

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            Button(action: onBack) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Circle().fill(GlassTheme.cardTint))
                                    .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Label(selectedRole.rawValue, systemImage: selectedRole.symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(GlassTheme.cardTint))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                        }
                        .padding(.top, 8)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Make It")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Effortless")
                                .font(.system(size: 32, weight: .medium, design: .serif))
                                .italic()
                                .foregroundStyle(.white)
                            Text("No account or login needed. Everything stays on your iPhone.")
                                .font(.subheadline)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        // Name input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("YOUR FIRST NAME")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(GlassTheme.textMuted)

                            TextField(
                                "",
                                text: $firstName,
                                prompt: Text("e.g. Fakhr").foregroundStyle(GlassTheme.textMuted)
                            )
                            .font(.body.weight(.medium))
                            .foregroundStyle(.white)
                            .tint(GlassTheme.lavenderGlow)
                            .submitLabel(.done)
                            .padding(15)
                            .glassCard(cornerRadius: 18)
                        }

                        // Preferred quick trigger
                        VStack(alignment: .leading, spacing: 10) {
                            Text("HOW DO YOU WANT TO FIRE SHORTCUTS?")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(GlassTheme.textMuted)

                            ForEach(triggerChoices) { trigger in
                                let active = selectedTrigger == trigger
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                        selectedTrigger = trigger
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(GlassTheme.violetGlow.opacity(active ? 0.30 : 0.14))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .strokeBorder(
                                                            active ? GlassTheme.lavenderGlow.opacity(0.45) : Color.white.opacity(0.12),
                                                            lineWidth: 1
                                                        )
                                                )
                                                .frame(width: 40, height: 40)
                                            Image(systemName: trigger.symbol)
                                                .font(.system(size: 17, weight: .semibold))
                                                .foregroundStyle(active ? GlassTheme.warmChampagne : .white)
                                        }

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(trigger.displayName)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.white)
                                            Text(triggerSubtitle(trigger))
                                                .font(.caption)
                                                .foregroundStyle(GlassTheme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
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
                                    .padding(14)
                                    .glassCard(cornerRadius: 18, isSelected: active)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if selectedTrigger == .backTap || selectedTrigger == .actionButton {
                            HStack(spacing: 10) {
                                Image(systemName: "info.circle.fill")
                                    .foregroundStyle(GlassTheme.warmChampagne)
                                Text(selectedTrigger == .backTap
                                     ? "iOS requires enabling Back Tap once in Settings → Accessibility → Touch → Back Tap → Double Tap → Ask Shortcuts AI."
                                     : "iOS requires assigning Action Button once in Settings → Action Button → Shortcut → Ask Shortcuts AI.")
                                    .font(.caption2)
                                    .foregroundStyle(GlassTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                                Button("Settings") {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        UIApplication.shared.open(url)
                                    }
                                }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(GlassTheme.ctaGradient))
                                .buttonStyle(.plain)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(GlassTheme.cardTint)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(GlassTheme.warmChampagne.opacity(0.35), lineWidth: 1)
                                    )
                            )
                        }

                        // Privacy badge
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(GlassTheme.lavenderGlow)
                                .padding(.top, 2)
                            Text("On-Device AI runs locally by default. Optional Gemini/Claude cloud mode only activates when you pick it.")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(GlassTheme.cardTint)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                )
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
                .scrollDismissesKeyboard(.interactively)

                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.white.opacity(0.3))
                            .frame(width: 6, height: 6)
                        Capsule()
                            .fill(GlassTheme.accentGradient)
                            .frame(width: 24, height: 6)
                        Text("02 / 02")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(GlassTheme.textSecondary)
                            .padding(.leading, 4)
                    }

                    Spacer()

                    GlowingCircleButton(systemImage: "checkmark", size: 58) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onFinish()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
    }

    private func triggerSubtitle(_ trigger: TriggerType) -> String {
        switch trigger {
        case .voicePhrase: return "Say \"Hey Siri, Ask Shortcuts AI\""
        case .actionButton: return "Press iPhone Action Button to launch Voice"
        case .backTap: return "Double-tap back of iPhone (Accessibility)"
        default: return "Tap directly from Home or Widgets"
        }
    }
}
