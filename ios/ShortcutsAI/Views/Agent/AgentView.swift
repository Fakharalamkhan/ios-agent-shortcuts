import SwiftUI

/// Unified Agent Page — Switch smoothly between Chat and Voice in one screen.
struct AgentView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(spacing: 0) {
            // Unified Agent Header with Chat / Voice Segmented Pill
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Agent")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text(store.engineMode == .cloudGemini && !store.geminiAPIKey.isEmpty ? "Gemini 2.5 Flash" : store.engineMode.shortLabel)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GlassTheme.lavenderGlow)
                }

                Spacer()

                // Segmented Chat / Voice switcher
                HStack(spacing: 4) {
                    modeButton(.chat, icon: "bubble.left.fill")
                    modeButton(.voice, icon: "mic.fill")
                }
                .padding(4)
                .background(
                    Capsule()
                        .fill(GlassTheme.cardTint)
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)

            // Active Mode Content
            if store.agentInputMode == .chat {
                ChatView()
            } else {
                VoiceView()
            }
        }
    }

    private func modeButton(_ mode: AgentInputMode, icon: String) -> some View {
        let active = store.agentInputMode == mode
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                store.agentInputMode = mode
            }
        } label: {
            Label(mode.rawValue, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(Color.clear))
                )
        }
        .buttonStyle(.plain)
    }
}
