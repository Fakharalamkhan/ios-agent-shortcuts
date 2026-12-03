import SwiftUI

/// Voice Screen ("Just Speak, I'll Handle It") — Animated robot mascot, live transcript, Action Card & ✕ / 🎙 / ✓ controls.
struct VoiceView: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var speech = SpeechService()

    @State private var plannedAction: ActionPlan?
    @State private var isPlanning: Bool = false
    @State private var pulseScale: CGFloat = 1.0

    private var canConfirm: Bool {
        !speech.transcript.isEmpty || plannedAction != nil
    }

    var body: some View {
        VStack(spacing: 16) {
            // Top bar matching the design reference
            HStack {
                Button {
                    speech.stopListening()
                    store.selectedTab = .home
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Text("Voice Agent")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.leading, 6)

                Spacer()

                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warmChampagne)
                    Text("\(store.shortcuts.count)")
                        .font(.caption.weight(.bold).monospacedDigit())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(GlassTheme.cardTint))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
            }
            .padding(.top, 8)

            Spacer(minLength: 4)

            // Animated Friendly Robot Mascot Orb (compacts smoothly when Action Card appears)
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [GlassTheme.warmChampagne.opacity(0.45), GlassTheme.violetGlow.opacity(0.28), .clear],
                            center: .center,
                            startRadius: 15,
                            endRadius: 110
                        )
                    )
                    .frame(width: 200, height: 200)
                    .scaleEffect(speech.isListening ? pulseScale : 1.0)
                    .animation(
                        speech.isListening
                            ? .easeInOut(duration: 1.0).repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.3),
                        value: pulseScale
                    )

                VStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.white, Color(hex: 0xD5D8FF), Color(hex: 0x7E74FF)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 112, height: 92)
                            .shadow(color: GlassTheme.violetGlow.opacity(0.6), radius: 18, x: 0, y: 8)

                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color(hex: 0x10111A))
                            .frame(width: 84, height: 54)

                        VStack(spacing: 6) {
                            HStack(spacing: 20) {
                                Circle().fill(Color(hex: 0xC8FF6B)).frame(width: 10, height: 10)
                                Circle().fill(Color(hex: 0xC8FF6B)).frame(width: 10, height: 10)
                            }
                            Capsule()
                                .fill(Color(hex: 0xC8FF6B))
                                .frame(width: speech.isListening ? 24 : 16, height: 4)
                        }
                    }

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x8F7BFF), Color(hex: 0x4E46C8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 58, height: 22)
                        .opacity(0.92)
                }
            }
            .scaleEffect(plannedAction == nil ? 1.0 : 0.68)
            .frame(height: plannedAction == nil ? 185 : 118)
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: plannedAction != nil)
            .onChange(of: speech.isListening) { _, listening in
                pulseScale = listening ? 1.16 : 1.0
            }

            // Headline / Live Transcript
            VStack(spacing: 6) {
                Text(speech.isListening ? "Listening..." : "Just Speak, I'll Handle It")
                    .font(.system(size: plannedAction == nil ? 24 : 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                if !speech.transcript.isEmpty {
                    Text("“\(speech.transcript)”")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(GlassTheme.warmChampagne)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                } else if let err = speech.errorMessage {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warning)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Try: “Message Sami I'll call back in 30 min and remind me”")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }

            // Live Action Card preview
            if isPlanning {
                ProgressView("Planning actions...")
                    .tint(.white)
                    .foregroundStyle(GlassTheme.textSecondary)
            } else if let plan = plannedAction {
                ScrollView(showsIndicators: false) {
                    ActionCardView(
                        plan: plan,
                        onSave: {
                            let shortcut = SavedShortcut(
                                name: String(speech.transcript.prefix(28)),
                                prompt: speech.transcript,
                                trigger: plan.trigger,
                                plan: plan,
                                symbol: plan.steps.first?.action.symbol ?? "wand.and.stars"
                            )
                            store.addShortcut(shortcut)
                        }
                    )
                }
                .frame(maxHeight: 260)
            }

            Spacer(minLength: 6)

            // Bottom ✕ / 🎙 / ✓ controls matching the design reference
            HStack(spacing: 36) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    speech.stopListening()
                    speech.transcript = ""
                    plannedAction = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                }
                .buttonStyle(.plain)

                GlowingCircleButton(systemImage: speech.isListening ? "stop.fill" : "mic.fill", size: 70) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    if speech.isListening {
                        speech.stopListening()
                        Task { await buildPlanFromTranscript() }
                    } else {
                        plannedAction = nil
                        speech.toggleListening()
                    }
                }

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    Task {
                        if plannedAction == nil && !speech.transcript.isEmpty {
                            await buildPlanFromTranscript()
                        }
                        if let plan = plannedAction {
                            _ = await NativeExecutor.shared.execute(plan: plan, store: store)
                        }
                    }
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(
                            Circle().fill(
                                canConfirm
                                    ? AnyShapeStyle(GlassTheme.ctaGradient)
                                    : AnyShapeStyle(GlassTheme.cardTint)
                            )
                        )
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .opacity(canConfirm ? 1.0 : 0.45)
                }
                .disabled(!canConfirm)
                .buttonStyle(.plain)
            }
            .padding(.bottom, 108)
        }
        .padding(.horizontal, 20)
        .onDisappear {
            speech.stopListening()
        }
    }

    private func buildPlanFromTranscript() async {
        let text = speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        isPlanning = true
        plannedAction = await PlannerService.shared.plan(
            prompt: text,
            mode: store.engineMode,
            backendURL: store.backendURL,
            geminiAPIKey: store.geminiAPIKey
        )
        isPlanning = false
    }
}
