import SwiftUI

/// Tab 1 — Personal German Coach (Chat + de-DE Voice).
/// Tap or hold ANY German word in messages to see its meaning, play pronunciation, or save to Vocabulary.
struct CoachView: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var speech = SpeechService()
    @ObservedObject private var voice = GermanVoiceService.shared

    @State private var inputText: String = ""
    @State private var isSending: Bool = false
    @State private var showSettings: Bool = false
    @State private var pulseScale: CGFloat = 1.0
    @FocusState private var isInputFocused: Bool

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    private var greetingName: String {
        let t = store.firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "there" : t
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Bar: Level badge + Chat/Speak toggle + Settings gear
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hallo, \(greetingName)")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Text(store.targetLevel.badgeText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(GlassTheme.warmChampagne)
                }

                Spacer()

                // Chat | Speak toggle
                HStack(spacing: 3) {
                    modePill(.chat, icon: "bubble.left.fill")
                    modePill(.voice, icon: "mic.fill")
                }
                .padding(3)
                .background(
                    Capsule()
                        .fill(GlassTheme.cardTint)
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                )

                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 10)

            if store.coachMode == .chat {
                chatContent
            } else {
                voiceContent
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView()
                .environmentObject(store)
        }
        .onChange(of: store.pendingCoachPrompt) { _, newPrompt in
            if let prompt = newPrompt, !prompt.isEmpty {
                store.pendingCoachPrompt = nil
                store.coachMode = .chat
                sendPrompt(prompt)
            }
        }
        .onAppear {
            if let prompt = store.pendingCoachPrompt, !prompt.isEmpty {
                store.pendingCoachPrompt = nil
                store.coachMode = .chat
                sendPrompt(prompt)
            }
        }
    }

    // MARK: - Chat Mode

    private var chatContent: some View {
        VStack(spacing: 0) {
            // Subtle controls row (Translations toggle + New Chat)
            if !store.chatMessages.isEmpty {
                HStack(spacing: 10) {
                    Text("Tap or hold any German word for meaning & voice")
                        .font(.caption2)
                        .foregroundStyle(GlassTheme.textMuted)
                        .lineLimit(1)

                    Spacer()

                    Button {
                        store.showEnglishTranslations.toggle()
                    } label: {
                        Text(store.showEnglishTranslations ? "EN: On" : "EN: Off")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.lavenderGlow)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(GlassTheme.cardTint))
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation { store.chatMessages = [] }
                    } label: {
                        Text("Clear")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GlassTheme.textSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(GlassTheme.cardTint))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 6)
            }

            if store.chatMessages.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(GlassTheme.violetGlow.opacity(0.24))
                            .frame(width: 68, height: 68)
                            .overlay(Circle().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                        Image(systemName: "text.bubble.fill")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    Text("Sprich oder schreib auf Deutsch")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Practice daily German conversation, ask how to use any word in Past or Present tense, and tap or hold any word to hear it & save it to your vocabulary.")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 14) {
                            ForEach(store.chatMessages) { msg in
                                chatBubble(msg)
                                    .id(msg.id)
                            }
                            if isSending {
                                HStack {
                                    HStack(spacing: 8) {
                                        ProgressView().tint(.white).scaleEffect(0.8)
                                        Text("Coach schreibt...")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .glassCard(cornerRadius: 18)
                                    Spacer()
                                }
                                .id("typing")
                            }
                        }
                        .padding(.horizontal, 16)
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

            // Crisp Keyboard-Safe Text Box (sits cleanly above the true bottom navbar)
            HStack(spacing: 10) {
                Button {
                    isInputFocused = false
                    withAnimation { store.coachMode = .voice }
                } label: {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(GlassTheme.lavenderGlow)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.innerSurface))
                }
                .buttonStyle(.plain)

                TextField(
                    "",
                    text: $inputText,
                    prompt: Text("Schreib auf Deutsch oder frag etwas...").foregroundStyle(GlassTheme.textMuted),
                    axis: .vertical
                )
                .lineLimit(1...4)
                .foregroundStyle(.white)
                .tint(GlassTheme.lavenderGlow)
                .font(.subheadline)
                .focused($isInputFocused)
                .submitLabel(.send)
                .onSubmit { sendCurrentInput() }

                Button(action: sendCurrentInput) {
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
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(GlassTheme.inputWell)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func chatBubble(_ msg: GermanChatMessage) -> some View {
        VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 8) {
            HStack {
                if msg.isUser { Spacer(minLength: 36) }

                VStack(alignment: .leading, spacing: 8) {
                    // Interactive German text: tap or hold ANY word!
                    InteractiveGermanText(
                        text: msg.germanText,
                        font: .subheadline,
                        textColor: .white
                    ) { tappedWord in
                        store.selectedWordForInspection = SelectedWordContext(
                            word: tappedWord,
                            sentence: msg.germanText
                        )
                    }

                    if !msg.isUser {
                        if store.showEnglishTranslations, let en = msg.englishTranslation, !en.isEmpty {
                            Divider().overlay(Color.white.opacity(0.10))
                            Text(en)
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        // Audio controls for the Coach reply
                        HStack(spacing: 8) {
                            Button {
                                voice.speak(msg.germanText, slow: false)
                            } label: {
                                Label("Listen", systemImage: "speaker.wave.2.fill")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(GlassTheme.warmChampagne)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(GlassTheme.innerSurface))
                            }
                            .buttonStyle(.plain)

                            Button {
                                voice.speak(msg.germanText, slow: true)
                            } label: {
                                Label("Slow", systemImage: "tortoise.fill")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(GlassTheme.lavenderGlow)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(GlassTheme.innerSurface))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            msg.isUser
                                ? AnyShapeStyle(GlassTheme.ctaGradient)
                                : AnyShapeStyle(GlassTheme.cardTint)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(
                                    msg.isUser ? Color.white.opacity(0.22) : GlassTheme.innerBorder,
                                    lineWidth: 1
                                )
                        )
                )

                if !msg.isUser { Spacer(minLength: 28) }
            }

            if let tip = msg.correctionTip, !tip.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warmChampagne)
                    Text(tip)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warmChampagne)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(GlassTheme.warmChampagne.opacity(0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(GlassTheme.warmChampagne.opacity(0.30), lineWidth: 1)
                        )
                )
            }
        }
    }

    // MARK: - German Voice Mode (de-DE)

    private var voiceContent: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 8)

            // Animated Friendly Coach Robot Orb
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [GlassTheme.warmChampagne.opacity(0.45), GlassTheme.violetGlow.opacity(0.28), .clear],
                            center: .center,
                            startRadius: 15,
                            endRadius: 110
                        )
                    )
                    .frame(width: 200, height: 200)
                    .scaleEffect(speech.isListening ? pulseScale : 1.0)
                    .animation(
                        speech.isListening
                            ? .easeInOut(duration: 1.0).repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.3),
                        value: pulseScale
                    )

                VStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.white, Color(hex: 0xD5D8FF), Color(hex: 0x7E74FF)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 112, height: 92)
                            .shadow(color: GlassTheme.violetGlow.opacity(0.6), radius: 18, x: 0, y: 8)

                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color(hex: 0x10111A))
                            .frame(width: 84, height: 54)

                        VStack(spacing: 6) {
                            HStack(spacing: 20) {
                                Circle().fill(Color(hex: 0xC8FF6B)).frame(width: 10, height: 10)
                                Circle().fill(Color(hex: 0xC8FF6B)).frame(width: 10, height: 10)
                            }
                            Capsule()
                                .fill(Color(hex: 0xC8FF6B))
                                .frame(width: speech.isListening ? 24 : 16, height: 4)
                        }
                    }

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x8F7BFF), Color(hex: 0x4E46C8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 58, height: 22)
                }
            }
            .onChange(of: speech.isListening) { _, listening in
                pulseScale = listening ? 1.15 : 1.0
            }

            VStack(spacing: 8) {
                Text(speech.isListening ? "Ich höre zu... (Deutsch)" : "Sprich auf Deutsch")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                if !speech.transcript.isEmpty {
                    InteractiveGermanText(
                        text: speech.transcript,
                        font: .body.weight(.medium),
                        textColor: GlassTheme.warmChampagne
                    ) { word in
                        store.selectedWordForInspection = SelectedWordContext(word: word, sentence: speech.transcript)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 18)
                } else if let err = speech.errorMessage {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warning)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Tap the mic and speak in German. Your words appear in text so you can send them to your Coach or tap any word.")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 22)

            Spacer(minLength: 10)

            // ✕ Clear / 🎙 Mic / ✓ Send to Coach
            HStack(spacing: 34) {
                Button {
                    speech.stopListening()
                    speech.transcript = ""
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                }
                .buttonStyle(.plain)

                GlowingCircleButton(systemImage: speech.isListening ? "stop.fill" : "mic.fill", size: 70) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    speech.toggleListening()
                }

                Button {
                    let spoken = speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !spoken.isEmpty else { return }
                    speech.stopListening()
                    speech.transcript = ""
                    store.coachMode = .chat
                    sendPrompt(spoken, speakReply: true)
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(
                            Circle().fill(
                                !speech.transcript.isEmpty
                                    ? AnyShapeStyle(GlassTheme.ctaGradient)
                                    : AnyShapeStyle(GlassTheme.cardTint)
                            )
                        )
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .opacity(speech.transcript.isEmpty ? 0.45 : 1.0)
                }
                .disabled(speech.transcript.isEmpty)
                .buttonStyle(.plain)
            }
            .padding(.bottom, 20)
        }
        .onDisappear {
            speech.stopListening()
        }
    }

    private func modePill(_ mode: CoachMode, icon: String) -> some View {
        let active = store.coachMode == mode
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            isInputFocused = false
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                store.coachMode = mode
            }
        } label: {
            Label(mode.rawValue, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(Color.clear))
                )
        }
        .buttonStyle(.plain)
    }

    private func sendCurrentInput() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        inputText = ""
        isInputFocused = false
        sendPrompt(prompt)
    }

    private func sendPrompt(_ prompt: String, speakReply: Bool = false) {
        let prior = store.chatMessages
        store.chatMessages.append(GermanChatMessage(isUser: true, germanText: prompt))
        isSending = true

        Task {
            let reply = await GermanCoachService.shared.chat(
                history: prior,
                userMessage: prompt,
                userName: store.firstName,
                targetLevel: store.targetLevel,
                vocabulary: store.vocabulary,
                apiKey: store.geminiAPIKey
            )
            store.chatMessages.append(
                GermanChatMessage(
                    isUser: false,
                    germanText: reply.germanReply,
                    englishTranslation: reply.englishTranslation,
                    correctionTip: reply.correctionTip
                )
            )
            isSending = false
            if speakReply {
                voice.speak(reply.germanReply, slow: store.slowVoiceDefault)
            }
        }
    }
}
