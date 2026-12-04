import SwiftUI

/// Dedicated Shortcuts & Reminders Tab — Live Apple Reminders (EventKit) + Saved Shortcuts + Quick Builder.
struct ShortcutsRemindersView: View {
    @EnvironmentObject private var store: AppStore
    @State private var reminders: [ReminderItem] = []
    @State private var isLoadingReminders: Bool = false
    @State private var showNewReminderAlert: Bool = false
    @State private var newReminderTitle: String = ""
    @State private var showCreateShortcutSheet: Bool = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Shortcuts & Reminders")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Manage your Apple Reminders and saved automations")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    Spacer()
                }
                .padding(.top, 12)

                // Section 1 — Live Apple Reminders
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Apple Reminders", systemImage: "bell.badge.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            newReminderTitle = ""
                            showNewReminderAlert = true
                        } label: {
                            Text("+ Reminder")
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

                    if isLoadingReminders {
                        HStack(spacing: 8) {
                            ProgressView().tint(.white)
                            Text("Syncing Apple Reminders...")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 20)
                    } else if reminders.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("All caught up")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("No upcoming Apple Reminders. Tap + Reminder or ask the Agent to remind you.")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 20)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(reminders) { item in
                                HStack(spacing: 12) {
                                    Button {
                                        Task {
                                            if await NativeExecutor.shared.completeReminder(id: item.id) {
                                                withAnimation {
                                                    reminders.removeAll { $0.id == item.id }
                                                }
                                                store.showToast("Completed “\(item.title)”")
                                            }
                                        }
                                    } label: {
                                        Circle()
                                            .strokeBorder(GlassTheme.lavenderGlow, lineWidth: 1.8)
                                            .frame(width: 24, height: 24)
                                    }
                                    .buttonStyle(.plain)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(.white)
                                        if let due = item.dueDate {
                                            Text(due, format: .dateTime.month().day().hour().minute())
                                                .font(.caption2)
                                                .foregroundStyle(GlassTheme.warmChampagne)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(14)
                                .glassCard(cornerRadius: 18)
                            }
                        }
                    }
                }

                // Section 2 — Saved Shortcuts
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("My Shortcuts", systemImage: "bolt.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            showCreateShortcutSheet = true
                        } label: {
                            Text("+ New")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(GlassTheme.ctaGradient)
                                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    if store.shortcuts.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("No shortcuts saved")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("Tap + New or ask the Agent to build a routine.")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 20)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(store.shortcuts) { shortcut in
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(GlassTheme.violetGlow.opacity(0.28))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1)
                                            )
                                            .frame(width: 40, height: 40)
                                        Image(systemName: shortcut.symbol)
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(.white)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(shortcut.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                        Text("\(shortcut.plan.steps.count) \(shortcut.plan.steps.count == 1 ? "step" : "steps") • \(shortcut.trigger.type.displayName)")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                    }

                                    Spacer()

                                    Button {
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                        Task {
                                            _ = await NativeExecutor.shared.execute(plan: shortcut.plan, store: store)
                                        }
                                    } label: {
                                        Image(systemName: "play.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 34, height: 34)
                                            .background(Circle().fill(GlassTheme.ctaGradient))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(14)
                                .glassCard(cornerRadius: 18)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.deleteShortcut(shortcut.id)
                                    } label: {
                                        Label("Delete Shortcut", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }

                    Button {
                        NativeExecutor.shared.openAppleShortcutsCreator()
                    } label: {
                        Label("Open Apple Shortcuts App", systemImage: "square.grid.2x2.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(
                                Capsule()
                                    .fill(GlassTheme.cardTint)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .task {
            await reloadReminders()
        }
        .refreshable {
            await reloadReminders()
        }
        .alert("New Apple Reminder", isPresented: $showNewReminderAlert) {
            TextField("Reminder title...", text: $newReminderTitle)
            Button("Add") {
                let title = newReminderTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { return }
                Task {
                    let msg = await NativeExecutor.shared.createReminder(title: title, dueInMinutes: nil)
                    store.showToast(msg)
                    await reloadReminders()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showCreateShortcutSheet) {
            NavigationStack {
                ZStack {
                    AmbientGlassBackground()
                    CreateShortcutView(onSaved: { showCreateShortcutSheet = false })
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { showCreateShortcutSheet = false }
                    }
                }
            }
            .environmentObject(store)
            .preferredColorScheme(.dark)
        }
    }

    private func reloadReminders() async {
        isLoadingReminders = true
        reminders = await NativeExecutor.shared.fetchIncompleteReminders()
        isLoadingReminders = false
    }
}
