import SwiftUI

/// Home Screen — Engine pill, Settings gear, greeting, search, My Shortcuts cards, and session-only Recent Actions.
struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var searchText: String = ""
    @State private var selectedFilter: ActionType? = nil
    @State private var showSettings: Bool = false

    private var filteredShortcuts: [SavedShortcut] {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else { return store.shortcuts }
        return store.shortcuts.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.prompt.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredRecent: [RecentAction] {
        guard let selectedFilter else { return store.recentActions }
        return store.recentActions.filter { $0.category == selectedFilter }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                // Top bar: Engine pill + Settings gear + Avatar
                HStack(spacing: 10) {
                    Menu {
                        ForEach(EngineMode.allCases) { mode in
                            Button {
                                store.engineMode = mode
                            } label: {
                                Label(mode.rawValue, systemImage: store.engineMode == mode ? "checkmark" : "sparkles")
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.caption.weight(.semibold))
                            Text(store.engineMode.shortLabel)
                                .font(.caption.weight(.semibold))
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.14))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        )
                    }

                    Spacer()

                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Color.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)

                    ZStack {
                        Circle()
                            .fill(GlassTheme.accentGradient)
                            .frame(width: 38, height: 38)
                        Text(String((store.firstName.isEmpty ? "F" : store.firstName).prefix(1)).uppercased())
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(GlassTheme.background)
                    }
                }
                .padding(.top, 8)

                // Hero Greeting
                VStack(alignment: .leading, spacing: 4) {
                    Text("Hey \(store.firstName.isEmpty ? "there" : store.firstName),")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("what should I do?")
                        .font(.system(size: 30, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                }

                // Frosted Search Bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(GlassTheme.textMuted)
                    TextField("Search shortcuts...", text: $searchText)
                        .foregroundStyle(.white)
                        .font(.subheadline)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(GlassTheme.textMuted)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .glassCard(cornerRadius: 18)

                // My Shortcuts Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("My Shortcuts")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            store.selectedTab = .create
                        } label: {
                            Text("+ New")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(GlassTheme.lavenderGlow)
                        }
                    }

                    if filteredShortcuts.isEmpty {
                        Text("No matching shortcuts. Tap + New or Voice to create one.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 20)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(filteredShortcuts) { item in
                                shortcutCard(item)
                            }
                        }
                    }
                }

                // Recent Actions (Knowledge Hub style container — session-only)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Recent Actions")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Text("Session only")
                            .font(.caption2)
                            .foregroundStyle(GlassTheme.textMuted)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(title: "All", type: nil)
                            filterChip(title: "Reminders", type: .createReminder)
                            filterChip(title: "Messages", type: .draftMessage)
                            filterChip(title: "Notes", type: .createNote)
                        }
                    }

                    if filteredRecent.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ready when you are")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("Tap any shortcut above or open Voice to run your first action. History clears when you close the app.")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
                    } else {
                        VStack(spacing: 10) {
                            ForEach(filteredRecent.prefix(5)) { action in
                                HStack(spacing: 12) {
                                    Image(systemName: action.category.symbol)
                                        .font(.subheadline)
                                        .foregroundStyle(GlassTheme.warmChampagne)
                                        .frame(width: 34, height: 34)
                                        .background(Circle().fill(Color.white.opacity(0.09)))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(action.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Text(action.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                            .lineLimit(2)
                                    }
                                    Spacer()
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
                            }
                        }
                    }
                }
                .padding(16)
                .glassCard(cornerRadius: 24)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 110)
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView()
                .environmentObject(store)
        }
    }

    private func shortcutCard(_ shortcut: SavedShortcut) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            Task {
                _ = await NativeExecutor.shared.execute(plan: shortcut.plan, store: store)
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: shortcut.symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(GlassTheme.violetGlow.opacity(0.35)))
                    Spacer()
                    Image(systemName: "play.fill")
                        .font(.caption2)
                        .foregroundStyle(GlassTheme.warmChampagne)
                }

                Text(shortcut.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 4)

                Label(
                    shortcut.trigger.type == .voicePhrase && !shortcut.trigger.value.isEmpty
                        ? "“\(shortcut.trigger.value)”"
                        : shortcut.trigger.type.displayName,
                    systemImage: shortcut.trigger.type.symbol
                )
                .font(.caption2.weight(.medium))
                .foregroundStyle(GlassTheme.textSecondary)
                .lineLimit(1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .glassCard(cornerRadius: 22)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                store.deleteShortcut(shortcut.id)
            } label: {
                Label("Delete Shortcut", systemImage: "trash")
            }
        }
    }

    private func filterChip(title: String, type: ActionType?) -> some View {
        let active = selectedFilter == type
        return Button {
            selectedFilter = type
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? GlassTheme.background : .white.opacity(0.8))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(active ? Color.white : Color.white.opacity(0.1))
                )
        }
        .buttonStyle(.plain)
    }
}
