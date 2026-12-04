import SwiftUI

/// Home Screen — Welcome <First Name> + 2 clean sections: My Notes and Stored Shortcuts.
struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showSettings: Bool = false
    @State private var showNewNoteAlert: Bool = false
    @State private var newNoteText: String = ""

    private var displayName: String {
        let trimmed = store.firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "there" : trimmed
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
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
                                .foregroundStyle(GlassTheme.lavenderGlow)
                            Text(store.engineMode == .cloudGemini && !store.geminiAPIKey.isEmpty ? "Gemini 2.5 Flash" : store.engineMode.shortLabel)
                                .font(.caption.weight(.semibold))
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(GlassTheme.cardTint)
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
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
                            .background(Circle().fill(GlassTheme.cardTint))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    ZStack {
                        Circle()
                            .fill(GlassTheme.ctaGradient)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                            .frame(width: 38, height: 38)
                        Text(String(displayName.prefix(1)).uppercased())
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.top, 8)

                // Hero Greeting: Welcome <First Name>
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome,")
                        .font(.system(size: 32, weight: .medium, design: .rounded))
                        .foregroundStyle(GlassTheme.textSecondary)
                    Text(displayName)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }

                // Section 1 — My Notes
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("My Notes", systemImage: "note.text")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            newNoteText = ""
                            showNewNoteAlert = true
                        } label: {
                            Text("+ Note")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(GlassTheme.lavenderGlow)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(GlassTheme.violetGlow.opacity(0.22))
                                        .overlay(Capsule().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    if store.savedNotes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("No notes yet")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("Tap + Note or ask the Agent to jot something down — your notes stay saved right here on your iPhone.")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 20)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(store.savedNotes.prefix(6)) { note in
                                HStack(alignment: .top, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(note.body)
                                            .font(.subheadline)
                                            .foregroundStyle(.white)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Text(note.createdAt, style: .relative)
                                            .font(.caption2)
                                            .foregroundStyle(GlassTheme.textMuted)
                                    }
                                    Spacer()
                                    Button {
                                        store.pendingShareText = note.body
                                    } label: {
                                        Image(systemName: "square.and.arrow.up")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(GlassTheme.lavenderGlow)
                                            .frame(width: 32, height: 32)
                                            .background(Circle().fill(GlassTheme.innerSurface))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(14)
                                .glassCard(cornerRadius: 18)
                                .contextMenu {
                                    Button {
                                        store.pendingShareText = note.body
                                    } label: {
                                        Label("Send to Apple Notes", systemImage: "square.and.arrow.up")
                                    }
                                    Button(role: .destructive) {
                                        store.deleteNote(note.id)
                                    } label: {
                                        Label("Delete Note", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }

                // Section 2 — Stored Shortcuts
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Stored Shortcuts", systemImage: "bolt.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            store.selectedTab = .shortcuts
                        } label: {
                            Text("Manage")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(GlassTheme.lavenderGlow)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(GlassTheme.violetGlow.opacity(0.22))
                                        .overlay(Capsule().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    if store.shortcuts.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("No shortcuts saved yet")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("Ask the Agent to create a routine or add one in the Shortcuts & Reminders tab.")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 20)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(store.shortcuts) { item in
                                shortcutCard(item)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView()
                .environmentObject(store)
        }
        .alert("New Note", isPresented: $showNewNoteAlert) {
            TextField("Write a quick note...", text: $newNoteText)
            Button("Save") {
                store.addNote(newNoteText)
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func shortcutCard(_ shortcut: SavedShortcut) -> some View {
        let triggerText = shortcut.trigger.type == .voicePhrase && !shortcut.trigger.value.isEmpty
            ? "“\(shortcut.trigger.value)”"
            : shortcut.trigger.type.displayName

        return Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            Task {
                _ = await NativeExecutor.shared.execute(plan: shortcut.plan, store: store)
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(GlassTheme.violetGlow.opacity(0.28))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1)
                            )
                            .frame(width: 38, height: 38)
                        Image(systemName: shortcut.symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    ZStack {
                        Circle()
                            .fill(GlassTheme.warmChampagne.opacity(0.16))
                            .overlay(Circle().strokeBorder(GlassTheme.warmChampagne.opacity(0.35), lineWidth: 1))
                            .frame(width: 28, height: 28)
                        Image(systemName: "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(GlassTheme.warmChampagne)
                    }
                }

                Text(shortcut.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 2)

                HStack(spacing: 5) {
                    Image(systemName: shortcut.trigger.type.symbol)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(GlassTheme.lavenderGlow)
                    Text(triggerText)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(GlassTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 136, maxHeight: 136, alignment: .topLeading)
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
}
