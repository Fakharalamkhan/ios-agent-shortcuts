import SwiftUI

/// Chat Screen (💬 tab) — Type commands in quiet places, confirm inline Action Cards, or save them as shortcuts.
struct ChatView: View {
    @EnvironmentObject private var store: AppStore
    @State private var inputText: String = ""
    @State private var isSending: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Agent Chat")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text(store.engineMode.shortLabel)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.lavenderGlow)
                }
                Spacer()
                Button {
                    store.chatMessages = [
                        ChatMessage(isUser: false, text: "Chat cleared. What would you like to do next?")
                    ]
                } label: {
                    Text("Clear")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(GlassTheme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 10)

            // Messages list
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        ForEach(store.chatMessages) { msg in
                            messageRow(msg)
                                .id(msg.id)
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

            if store.chatMessages.count <= 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        quickPromptChip("Message Sami: give me 30 min & remind me")
                        quickPromptChip("Remind me in 15 min to take a break")
                        quickPromptChip("Note: Buy coffee & milk")
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.bottom, 10)
            }

            // Input bar above the floating dock
            HStack(spacing: 10) {
                TextField("Ask me to message, remind, or note...", text: $inputText)
                    .foregroundStyle(.white)
                    .font(.subheadline)
                    .onSubmit { send() }

                Button(action: send) {
                    Image(systemName: isSending ? "hourglass" : "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(GlassTheme.background)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.accentGradient))
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassCard(cornerRadius: 24)
            .padding(.horizontal, 18)
            .padding(.bottom, 100)
        }
    }

    @ViewBuilder
    private func messageRow(_ msg: ChatMessage) -> some View {
        VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 8) {
            HStack {
                if msg.isUser { Spacer(minLength: 44) }
                Text(msg.text)
                    .font(.subheadline)
                    .foregroundStyle(msg.isUser ? GlassTheme.background : .white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                msg.isUser
                                    ? AnyShapeStyle(GlassTheme.accentGradient)
                                    : AnyShapeStyle(Color.white.opacity(0.1))
                            )
                    )
                if !msg.isUser { Spacer(minLength: 44) }
            }

            if let plan = msg.plan {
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
                        let shortcut = SavedShortcut(
                            name: String(msg.text.prefix(24)),
                            prompt: msg.text,
                            trigger: plan.trigger,
                            plan: plan,
                            symbol: plan.steps.first?.action.symbol ?? "wand.and.stars"
                        )
                        store.addShortcut(shortcut)
                    },
                    statusText: msg.executedStatus
                )
            }
        }
    }

    private func quickPromptChip(_ text: String) -> some View {
        Button {
            inputText = text
            send()
        } label: {
            Text(text)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    private func send() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        inputText = ""
        store.chatMessages.append(ChatMessage(isUser: true, text: prompt))
        isSending = true

        Task {
            let plan = await PlannerService.shared.plan(
                prompt: prompt,
                mode: store.engineMode,
                backendURL: store.backendURL
            )
            store.chatMessages.append(
                ChatMessage(
                    isUser: false,
                    text: plan.intentSummary,
                    plan: plan
                )
            )
            isSending = false
        }
    }
}
