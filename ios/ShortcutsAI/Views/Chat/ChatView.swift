import SwiftUI

/// Chat Screen (💬 tab) — Friendly conversational AI assistant with inline Action Cards and smart shortcut suggestions.
struct ChatView: View {
    @EnvironmentObject private var store: AppStore
    @State private var inputText: String = ""
    @State private var isSending: Bool = false
    @FocusState private var isInputFocused: Bool

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    private var greetingName: String {
        store.firstName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(spacing: 0) {
            if !store.chatMessages.isEmpty {
                HStack {
                    Spacer()
                    Button {
                        withAnimation {
                            store.chatMessages = []
                        }
                    } label: {
                        Text("New Chat")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(GlassTheme.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(GlassTheme.cardTint)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 4)
            }

            // Messages or clean minimal empty state
            if store.chatMessages.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(GlassTheme.violetGlow.opacity(0.24))
                            .frame(width: 64, height: 64)
                            .overlay(Circle().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                        Image(systemName: "sparkles")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    Text(greetingName.isEmpty ? "How can I help today?" : "Hi \(greetingName), how can I help?")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Ask me anything, run a quick iPhone task, or tell me a routine you'd like to automate.")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 14) {
                            ForEach(store.chatMessages) { msg in
                                messageRow(msg)
                                    .id(msg.id)
                            }
                            if isSending {
                                HStack {
                                    HStack(spacing: 8) {
                                        ProgressView()
                                            .tint(.white)
                                            .scaleEffect(0.8)
                                        Text("Thinking...")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(GlassTheme.cardTint)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                    .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                                            )
                                    )
                                    Spacer()
                                }
                                .id("typing")
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                    }
                    .onChange(of: store.chatMessages.count) { _, _ in
                        if let last = store.chatMessages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }

            // Input bar
            HStack(spacing: 10) {
                TextField(
                    "",
                    text: $inputText,
                    prompt: Text("Message Shortcuts AI...").foregroundStyle(GlassTheme.textMuted)
                )
                .foregroundStyle(.white)
                .tint(GlassTheme.lavenderGlow)
                .font(.subheadline)
                .focused($isInputFocused)
                .submitLabel(.send)
                .onSubmit { send() }

                Button(action: send) {
                    Image(systemName: isSending ? "hourglass" : "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(GlassTheme.ctaGradient)
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        )
                        .opacity(canSend ? 1.0 : 0.4)
                }
                .disabled(!canSend)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassCard(cornerRadius: 24)
            .padding(.horizontal, 18)
            .padding(.bottom, isInputFocused ? 12 : 102)
            .animation(.easeOut(duration: 0.2), value: isInputFocused)
        }
    }

    @ViewBuilder
    private func messageRow(_ msg: ChatMessage) -> some View {
        VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 10) {
            HStack {
                if msg.isUser { Spacer(minLength: 44) }
                Text(msg.text)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .lineSpacing(3)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                msg.isUser
                                    ? AnyShapeStyle(GlassTheme.ctaGradient)
                                    : AnyShapeStyle(GlassTheme.cardTint)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(
                                        msg.isUser ? Color.white.opacity(0.22) : GlassTheme.innerBorder,
                                        lineWidth: 1
                                    )
                            )
                    )
                if !msg.isUser { Spacer(minLength: 44) }
            }

            if let plan = msg.plan, !plan.steps.isEmpty {
                ActionCardView(
                    plan: plan,
                    onRun: {
                        Task {
                            let summary = await NativeExecutor.shared.execute(plan: plan, store: store)
                            if let idx = store.chatMessages.firstIndex(where: { $0.id == msg.id }) {
                                store.chatMessages[idx].executedStatus = summary
                            }
                        }
                    },
                    onSave: {
                        let cleanName = plan.shortcutName
                            ?? msg.suggestedShortcut?.name
                            ?? (plan.trigger.value.isEmpty ? String((msg.originalPrompt ?? plan.intentSummary).prefix(26)) : plan.trigger.value.capitalized)
                        let shortcut = SavedShortcut(
                            name: cleanName,
                            prompt: msg.originalPrompt ?? msg.suggestedShortcut?.prompt ?? msg.text,
                            trigger: plan.trigger,
                            plan: plan,
                            symbol: plan.steps.first?.action.symbol ?? "wand.and.stars"
                        )
                        store.addShortcut(shortcut)
                        if let idx = store.chatMessages.firstIndex(where: { $0.id == msg.id }) {
                            store.chatMessages[idx].planSaved = true
                        }
                    },
                    isSaved: msg.planSaved,
                    statusText: msg.executedStatus
                )
            }

            if let suggestion = msg.suggestedShortcut {
                suggestedShortcutCard(suggestion, messageId: msg.id, saved: msg.suggestionSaved, fallbackPlan: msg.plan)
            }
        }
    }

    private func suggestedShortcutCard(
        _ suggestion: SuggestedShortcut,
        messageId: UUID,
        saved: Bool,
        fallbackPlan: ActionPlan?
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(GlassTheme.warmChampagne.opacity(0.18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(GlassTheme.warmChampagne.opacity(0.35), lineWidth: 1)
                    )
                    .frame(width: 38, height: 38)
                Image(systemName: "bolt.badge.plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(GlassTheme.warmChampagne)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Suggested for next time")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(GlassTheme.warmChampagne)
                Text(suggestion.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if !suggestion.reason.isEmpty {
                    Text(suggestion.reason)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 6)

            Button {
                guard !saved else { return }
                Task {
                    let resolvedPlan: ActionPlan
                    if let fallbackPlan, !fallbackPlan.steps.isEmpty {
                        resolvedPlan = fallbackPlan
                    } else {
                        resolvedPlan = await PlannerService.shared.plan(
                            prompt: suggestion.prompt,
                            mode: store.engineMode,
                            backendURL: store.backendURL,
                            geminiAPIKey: store.geminiAPIKey
                        )
                    }
                    let shortcut = SavedShortcut(
                        name: suggestion.name,
                        prompt: suggestion.prompt,
                        trigger: TriggerSpec(type: suggestion.triggerType, value: suggestion.name),
                        plan: resolvedPlan,
                        symbol: resolvedPlan.steps.first?.action.symbol ?? "wand.and.stars"
                    )
                    store.addShortcut(shortcut)
                    if let idx = store.chatMessages.firstIndex(where: { $0.id == messageId }) {
                        store.chatMessages[idx].suggestionSaved = true
                    }
                }
            } label: {
                Text(saved ? "Saved" : "Add")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(saved ? AnyShapeStyle(GlassTheme.success.opacity(0.25)) : AnyShapeStyle(GlassTheme.ctaGradient))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                    )
            }
            .disabled(saved)
            .buttonStyle(.plain)
        }
        .padding(14)
        .glassCard(cornerRadius: 20)
    }

    private func send() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        let priorHistory = store.chatMessages
        inputText = ""
        isInputFocused = false
        store.chatMessages.append(ChatMessage(isUser: true, text: prompt))
        isSending = true

        Task {
            let result = await PlannerService.shared.chat(
                history: priorHistory,
                userMessage: prompt,
                userName: store.firstName,
                role: store.role,
                mode: store.engineMode,
                backendURL: store.backendURL,
                geminiAPIKey: store.geminiAPIKey
            )
            store.chatMessages.append(
                ChatMessage(
                    isUser: false,
                    text: result.reply,
                    originalPrompt: prompt,
                    plan: result.plan,
                    suggestedShortcut: result.suggestedShortcut
                )
            )
            isSending = false
        }
    }
}
