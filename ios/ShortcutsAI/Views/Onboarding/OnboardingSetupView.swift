import SwiftUI

/// Onboarding Page 2 (02/02) — Name, Daily Study Pace & Optional Gemini API Key.
struct OnboardingSetupView: View {
    @Binding var firstName: String
    @Binding var selectedPace: StudyPace
    @Binding var apiKey: String
    var selectedLevel: GermanLevel
    var onBack: () -> Void
    var onFinish: () -> Void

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

                            Label(selectedLevel.badgeText, systemImage: selectedLevel.symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(GlassTheme.cardTint))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                        }
                        .padding(.top, 8)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Your Personal")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("German Plan")
                                .font(.system(size: 32, weight: .medium, design: .serif))
                                .italic()
                                .foregroundStyle(.white)
                            Text("Your vocabulary, progress, and Gemini key stay privately on your iPhone.")
                                .font(.subheadline)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        // First Name input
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
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                    )
                            )
                        }

                        // Study Pace picker
                        VStack(alignment: .leading, spacing: 10) {
                            Text("DAILY STUDY PACE")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(GlassTheme.textMuted)

                            ForEach(StudyPace.allCases) { pace in
                                let active = selectedPace == pace
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                        selectedPace = pace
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
                                            Image(systemName: pace.symbol)
                                                .font(.system(size: 17, weight: .semibold))
                                                .foregroundStyle(active ? GlassTheme.warmChampagne : .white)
                                        }

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(pace.rawValue)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.white)
                                            Text(pace.subtitle)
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

                        // Optional Gemini API Key
                        VStack(alignment: .leading, spacing: 8) {
                            Text("GEMINI API KEY (OPTIONAL — CAN ADD IN SETTINGS)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(GlassTheme.textMuted)

                            SecureField(
                                "",
                                text: $apiKey,
                                prompt: Text("Paste Gemini API key...").foregroundStyle(GlassTheme.textMuted)
                            )
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .tint(GlassTheme.lavenderGlow)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .padding(15)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                    )
                            )
                        }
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
}
