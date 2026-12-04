import SwiftUI

/// Guided Shortcut Builder (✏️ tab) — Create reusable shortcuts bound to Siri, Action Button, or Back Tap.
struct CreateShortcutView: View {
    @EnvironmentObject private var store: AppStore
    var onSaved: (() -> Void)? = nil

    @State private var name: String = ""
    @State private var prompt: String = ""
    @State private var selectedTrigger: TriggerType = .voicePhrase
    @State private var triggerPhrase: String = ""
    @State private var previewPlan: ActionPlan?
    @State private var isPlanning: Bool = false

    private var canPreview: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isPlanning
    }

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
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 12)

                // Name + Instruction Card
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("SHORTCUT NAME")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.textMuted)
                        TextField(
                            "",
                            text: $name,
                            prompt: Text("e.g. Morning Focus").foregroundStyle(GlassTheme.textMuted)
                        )
                        .foregroundStyle(.white)
                        .tint(GlassTheme.lavenderGlow)
                        .padding(13)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(GlassTheme.inputWell)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                )
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("WHAT SHOULD IT DO?")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.textMuted)
                        ZStack(alignment: .topLeading) {
                            if prompt.isEmpty {
                                Text("Describe the actions you want this shortcut to run...")
                                    .font(.subheadline)
                                    .foregroundStyle(GlassTheme.textMuted)
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 18)
                                    .allowsHitTesting(false)
                            }
                            TextEditor(text: $prompt)
                                .scrollContentBackground(.hidden)
                                .foregroundStyle(.white)
                                .tint(GlassTheme.lavenderGlow)
                                .font(.subheadline)
                                .frame(minHeight: 92)
                                .padding(10)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(GlassTheme.inputWell)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                )
                        )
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
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            selectedTrigger = trig
                                        }
                                    } label: {
                                        Label(trig.displayName, systemImage: trig.symbol)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 9)
                                            .background(
                                                Capsule()
                                                    .fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(GlassTheme.innerSurface))
                                                    .overlay(
                                                        Capsule().strokeBorder(
                                                            active ? Color.white.opacity(0.25) : GlassTheme.innerBorder,
                                                            lineWidth: 1
                                                        )
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        if selectedTrigger == .voicePhrase {
                            TextField(
                                "",
                                text: $triggerPhrase,
                                prompt: Text("Siri phrase (e.g. call back)").foregroundStyle(GlassTheme.textMuted)
                            )
                            .foregroundStyle(.white)
                            .tint(GlassTheme.lavenderGlow)
                            .font(.subheadline)
                            .padding(13)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                    )
                            )
                        }
                    }

                    Button {
                        Task { await generatePreview() }
                    } label: {
                        HStack(spacing: 8) {
                            if isPlanning {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "wand.and.stars")
                            }
                            Text("Preview Action Plan")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            Capsule()
                                .fill(GlassTheme.ctaGradient)
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        )
                        .opacity(canPreview ? 1.0 : 0.45)
                    }
                    .disabled(!canPreview)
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
            .padding(.bottom, 120)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func generatePreview() async {
        isPlanning = true
        var plan = await PlannerService.shared.plan(
            prompt: prompt,
            mode: store.engineMode,
            backendURL: store.backendURL,
            geminiAPIKey: store.geminiAPIKey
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
        if let onSaved {
            onSaved()
        } else {
            store.selectedTab = .home
        }
    }
}
