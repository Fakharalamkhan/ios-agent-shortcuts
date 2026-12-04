import SwiftUI

/// True 4-tab bottom navigation bar (Coach, Vocab, Notes, Prep) anchored via `.safeAreaInset(edge: .bottom)`.
struct FloatingDock: View {
    @Binding var selectedTab: MainTab

    private let items: [(tab: MainTab, icon: String, title: String)] = [
        (.coach, "bubble.left.and.bubble.right.fill", "Coach"),
        (.vocabulary, "book.closed.fill", "Vocab"),
        (.notes, "note.text", "Notes"),
        (.prep, "graduationcap.fill", "Prep")
    ]

    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .overlay(Color.white.opacity(0.12))

            HStack(spacing: 6) {
                ForEach(items, id: \.tab) { item in
                    let active = selectedTab == item.tab
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            selectedTab = item.tab
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: item.icon)
                                .font(.system(size: 17, weight: .semibold))
                            Text(item.title)
                                .font(.caption2.weight(active ? .bold : .medium))
                                .lineLimit(1)
                        }
                        .foregroundStyle(active ? .white : GlassTheme.textMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(Color.clear))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .strokeBorder(active ? Color.white.opacity(0.22) : Color.clear, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 6)
        }
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(Color(hex: 0x0C0D18).opacity(0.92))
            }
            .ignoresSafeArea(edges: .bottom)
        )
    }
}
