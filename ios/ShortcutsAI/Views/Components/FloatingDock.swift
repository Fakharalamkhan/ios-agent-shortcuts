import SwiftUI

/// Floating 4-icon frosted glass bottom dock matching the design reference.
struct FloatingDock: View {
    @Binding var selectedTab: MainTab

    private let items: [(tab: MainTab, icon: String, label: String)] = [
        (.home, "house.fill", "Home"),
        (.voice, "mic.fill", "Voice"),
        (.create, "pencil.line", "Create"),
        (.chat, "bubble.left.and.bubble.right.fill", "Chat")
    ]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(items, id: \.tab) { item in
                let active = selectedTab == item.tab
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        selectedTab = item.tab
                    }
                } label: {
                    ZStack {
                        if active {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [.white, GlassTheme.warmChampagne.opacity(0.95), GlassTheme.violetGlow.opacity(0.85)],
                                        center: .center,
                                        startRadius: 2,
                                        endRadius: 30
                                    )
                                )
                                .frame(width: 48, height: 48)
                                .shadow(color: GlassTheme.warmChampagne.opacity(0.55), radius: 12, x: 0, y: 2)
                        } else {
                            Circle()
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 48, height: 48)
                        }

                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(active ? GlassTheme.background : Color.white.opacity(0.75))
                    }
                }
                .accessibilityLabel(item.label)
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
        )
        .shadow(color: .black.opacity(0.45), radius: 22, x: 0, y: 12)
    }
}
