import SwiftUI

/// Guided Shortcut Builder (✏️ tab) — Create reusable shortcuts bound to Siri, Action Button, or Back Tap.
struct CreateShortcutView: View {
    @EnvironmentObject private var store: AppStore

    @State private var name: String = ""
    @State private var prompt: String = ""
    @State private var selectedTrigger: TriggerType = .voicePhrase
    @State private var triggerPhrase: String = ""
    @State private var previewPlan: ActionPlan?
    @State private var isPlanning: Bool = false

    private let templates: [(title: String, prompt: String, trigger: TriggerType)] = [
        ("Call Back Sami", "Message Sami: give me 30 min, I'll call back and remind me in 30 minutes", .voicePhrase),
        ("Quick Lecture Note", "Write this in my notes: ", .backTap),
        ("Quick Camera Snap", "Open quick camera capture", .actionButton)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Create Shortcut")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Describe what should happen, pick a trigger, and save it on your iPhone.")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.textSecondary)
                }
                .padding(.top, 12)

                // Quick Templates
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(templates, id: \.title) { tpl in
                            Button {
                                name = tpl.title
                                prompt = tpl.prompt
                                selectedTrigger = tpl.trigger
                            } label: {
                                Text(tpl.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(Color.white.opacity(0.12)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Name + Instruction Card
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("SHORTCUT NAME")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.textMuted)
                        TextField("e.g. Call Back Sami", text: $name)
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("WHAT SHOULD IT DO?")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.textMuted)
                        ZStack(alignment: .topLeading) {
                            if prompt.isEmpty {
                                Text("e.g. Message Sami I'll call back in 30 min and remind me")
                                    .font(.subheadline)
                                    .foregroundStyle(GlassTheme.textMuted)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 16)
                                    .allowsHitTesting(false)
                            }
                            TextEditor(text: $prompt)
                                .scrollContentBackground(.hidden)
                                .foregroundStyle(.white)
                                .font(.subheadline)
                                .frame(minHeight: 88)
                                .padding(10)
                        }
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("TRIGGER")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.textMuted)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach([TriggerType.voicePhrase, .actionButton, .backTap, .manual]) { trig in
                                    let active = selectedTrigger == trig
                                    Button {
                                        selectedTrigger = trig
                                    } label: {
                                        Label(trig.displayName, systemImage: trig.symbol)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(active ? GlassTheme.background : .white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule().fill(active ? Color.white : Color.white.opacity(0.1))
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        if selectedTrigger == .voicePhrase {
                            TextField("Siri phrase (e.g. call back)", text: $triggerPhrase)
                                .foregroundStyle(.white)
                                .font(.subheadline)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
                        }
                    }

                    Button {
                        Task { await generatePreview() }
                    } label: {
                        HStack {
                            if isPlanning {
                                ProgressView().tint(GlassTheme.background)
                            } else {
                                Image(systemName: "wand.and.stars")
                            }
                            Text("Preview Action Plan")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(GlassTheme.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Capsule().fill(GlassTheme.accentGradient))
                    }
                    .disabled(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isPlanning)
                    .buttonStyle(.plain)
                }
                .padding(16)
                .glassCard(cornerRadius: 24)

                // Live Preview + Save
                if let plan = previewPlan {
                    ActionCardView(
                        plan: plan,
                        onRun: {
                            Task { _ = await NativeExecutor.shared.execute(plan: plan, store: store) }
                        },
                        onSave: {
                            saveShortcut(plan: plan)
                        }
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 115)
        }
    }

    private func generatePreview() async {
        isPlanning = true
        var plan = await PlannerService.shared.plan(
            prompt: prompt,
            mode: store.engineMode,
            backendURL: store.backendURL
        )
        plan.trigger = TriggerSpec(
            type: selectedTrigger,
            value: selectedTrigger == .voicePhrase ? triggerPhrase : selectedTrigger.rawValue
        )
        previewPlan = plan
        isPlanning = false
    }

    private func saveShortcut(plan: ActionPlan) {
        let finalName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? String(prompt.prefix(24))
            : name.trimmingCharacters(in: .whitespacesAndNewlines)

        let shortcut = SavedShortcut(
            name: finalName,
            prompt: prompt,
            trigger: plan.trigger,
            plan: plan,
            symbol: plan.steps.first?.action.symbol ?? "wand.and.stars"
        )
        store.addShortcut(shortcut)
        name = ""
        prompt = ""
        triggerPhrase = ""
        previewPlan = nil
        store.selectedTab = .home
    }
}
