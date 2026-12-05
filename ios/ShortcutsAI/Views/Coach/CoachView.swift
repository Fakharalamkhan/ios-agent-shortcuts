import SwiftUI

/// Tab 1 — Personal German Coach (Icon-only Chat / Speak switcher + Live Hands-Free Speak Conversation).
/// Tap or hold ANY German word to see its meaning, play pronunciation, or save to Vocabulary.
struct CoachView: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var speech = SpeechService()
    @ObservedObject private var voice = GermanVoiceService.shared

    @State private var inputText: String = ""
    @State private var isSending: Bool = false
    @State private var showSettings: Bool = false
    @State private var showChatHistory: Bool = false
    @State private var showMistakes: Bool = false
    @State private var pulseScale: CGFloat = 1.0
    @State private var silenceTask: Task<Void, Never>? = nil
    @FocusState private var isInputFocused: Bool

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    private var greetingName: String {
        let t = store.firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "there" : t
    }

    private var latestUserMessage: GermanChatMessage? {
        store.chatMessages.last(where: { $0.isUser })
    }

    private var latestCoachMessage: GermanChatMessage? {
        store.chatMessages.last(where: { !$0.isUser })
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Bar: Saved Chats | Greeting + Level | Icon-Only Chat/Speak Toggle | New Chat | Settings
            HStack(spacing: 8) {
                Button {
                    showChatHistory = true
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                }
                .accessibilityLabel("Saved Chats")
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Hallo, \(greetingName)")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(store.targetLevel.badgeText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(GlassTheme.warmChampagne)
                }

                Spacer()

                // Icon-only Chat / Speak toggle (clean, zero text clutter)
                HStack(spacing: 4) {
                    iconModeButton(.chat, icon: "bubble.left.fill", label: "Chat mode")
                    iconModeButton(.voice, icon: "mic.fill", label: "Speak mode")
                }
                .padding(3)
                .background(
                    Capsule()
                        .fill(GlassTheme.cardTint)
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                )

                Button {
                    showMistakes = true
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "exclamationmark.bubble.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(store.mistakes.isEmpty ? .white : GlassTheme.warmChampagne)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(GlassTheme.cardTint))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                        if !store.mistakes.isEmpty {
                            Text("\(min(store.mistakes.count, 99))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(GlassTheme.warmChampagne))
                                .offset(x: 4, y: -3)
                        }
                    }
                }
                .accessibilityLabel("My Mistakes")
                .buttonStyle(.plain)

                Button {
                    withAnimation { store.startNewChat() }
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                }
                .accessibilityLabel("New Chat")
                .buttonStyle(.plain)

                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(GlassTheme.cardTint))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                }
                .accessibilityLabel("Settings")
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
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
        .sheet(isPresented: $showChatHistory) {
            savedChatsSheet
        }
        .sheet(isPresented: $showMistakes) {
            mistakesSheet
        }
        .onChange(of: store.pendingCoachPrompt) { _, newPrompt in
            if let prompt = newPrompt, !prompt.isEmpty {
                store.pendingCoachPrompt = nil
                store.coachMode = .chat
                sendPrompt(prompt, speakReply: false)
            }
        }
        .onAppear {
            if let prompt = store.pendingCoachPrompt, !prompt.isEmpty {
                store.pendingCoachPrompt = nil
                store.coachMode = .chat
                sendPrompt(prompt, speakReply: false)
            }
        }
    }

    // MARK: - Chat Mode

    private var chatContent: some View {
        VStack(spacing: 0) {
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
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Spacer(minLength: 16)
                        ZStack {
                            Circle()
                                .fill(GlassTheme.violetGlow.opacity(0.24))
                                .frame(width: 64, height: 64)
                                .overlay(Circle().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                            Image(systemName: "text.bubble.fill")
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        Text("Sprich oder schreib auf Deutsch")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                        Text("Chat at \(store.targetLevel.rawValue) level, or pick a real-life German roleplay mission below. Tap any word for meaning & voice.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)

                        // 1-Tap Roleplay Missions
                        VStack(alignment: .leading, spacing: 10) {
                            Text("ROLEPLAY MISSIONS")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(GlassTheme.warmChampagne)
                                .padding(.horizontal, 18)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(GermanCurriculum.roleplayScenarios) { scenario in
                                        Button {
                                            sendPrompt(scenario.prompt, speakReply: false)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Image(systemName: scenario.icon)
                                                    .font(.subheadline)
                                                    .foregroundStyle(GlassTheme.lavenderGlow)
                                                Text(scenario.germanTitle)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                                Text(scenario.subtitle)
                                                    .font(.caption2)
                                                    .foregroundStyle(GlassTheme.textSecondary)
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                            }
                                            .padding(13)
                                            .frame(width: 156, alignment: .leading)
                                            .glassCard(cornerRadius: 18)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 18)
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(.bottom, 12)
                }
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

            // Keyboard-safe text box above true bottom navbar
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

            if let tool = msg.toolSummary, !tool.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.success)
                    Text(tool)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GlassTheme.success)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(GlassTheme.success.opacity(0.14))
                        .overlay(Capsule().strokeBorder(GlassTheme.success.opacity(0.32), lineWidth: 1))
                )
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

    // MARK: - Live Hands-Free German Speak Mode (Responds right under the Robot Orb!)

    private var voiceContent: some View {
        VStack(spacing: 14) {
            // Compact Animated Coach Robot Orb
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                (voice.isSpeaking ? GlassTheme.lavenderGlow : GlassTheme.warmChampagne).opacity(0.48),
                                GlassTheme.violetGlow.opacity(0.26),
                                .clear
                            ],
                            center: .center,
                            startRadius: 12,
                            endRadius: 88
                        )
                    )
                    .frame(width: 164, height: 164)
                    .scaleEffect((speech.isListening || voice.isSpeaking) ? pulseScale : 1.0)
                    .animation(
                        (speech.isListening || voice.isSpeaking)
                            ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.3),
                        value: pulseScale
                    )

                VStack(spacing: 5) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.white, Color(hex: 0xD5D8FF), Color(hex: 0x7E74FF)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 96, height: 78)
                            .shadow(color: GlassTheme.violetGlow.opacity(0.55), radius: 14, x: 0, y: 6)

                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(hex: 0x10111A))
                            .frame(width: 72, height: 46)

                        VStack(spacing: 5) {
                            HStack(spacing: 16) {
                                Circle().fill(Color(hex: 0xC8FF6B)).frame(width: 9, height: 9)
                                Circle().fill(Color(hex: 0xC8FF6B)).frame(width: 9, height: 9)
                            }
                            Capsule()
                                .fill(Color(hex: 0xC8FF6B))
                                .frame(width: (speech.isListening || voice.isSpeaking) ? 22 : 14, height: 3.5)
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
                        .frame(width: 50, height: 18)
                }
            }
            .frame(height: 150)
            .onChange(of: speech.isListening) { _, active in
                pulseScale = (active || voice.isSpeaking) ? 1.14 : 1.0
            }
            .onChange(of: voice.isSpeaking) { _, active in
                pulseScale = (active || speech.isListening) ? 1.14 : 1.0
            }

            Text(
                speech.isListening ? "Ich höre zu..." :
                isSending ? "Coach antwortet..." :
                voice.isSpeaking ? "Coach spricht..." :
                "Tippe auf das Mikrofon"
            )
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(GlassTheme.warmChampagne)

            // Live Two-Way Conversation Card directly under the Robot Orb
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    // 1. User's spoken German (live while speaking, or last spoken turn)
                    let displayUserText = !speech.transcript.isEmpty ? speech.transcript : (latestUserMessage?.germanText ?? "")
                    if !displayUserText.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("YOU")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(GlassTheme.lavenderGlow)
                            InteractiveGermanText(
                                text: displayUserText,
                                font: .subheadline.weight(.medium),
                                textColor: .white
                            ) { word in
                                store.selectedWordForInspection = SelectedWordContext(word: word, sentence: displayUserText)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(GlassTheme.ctaGradient.opacity(0.32))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                        )
                    }

                    // 2. Coach's short response right below your text
                    if isSending {
                        HStack(spacing: 8) {
                            ProgressView().tint(.white).scaleEffect(0.85)
                            Text("Coach denkt nach...")
                                .font(.subheadline)
                                .foregroundStyle(GlassTheme.textSecondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 18)
                    } else if let coach = latestCoachMessage {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("COACH (\(store.targetLevel.rawValue))")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(GlassTheme.warmChampagne)
                                Spacer()
                                Button {
                                    voice.speak(coach.germanText, slow: false)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.caption)
                                        .foregroundStyle(GlassTheme.warmChampagne)
                                        .frame(width: 28, height: 28)
                                        .background(Circle().fill(GlassTheme.innerSurface))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    voice.speak(coach.germanText, slow: true)
                                } label: {
                                    Image(systemName: "tortoise.fill")
                                        .font(.caption)
                                        .foregroundStyle(GlassTheme.lavenderGlow)
                                        .frame(width: 28, height: 28)
                                        .background(Circle().fill(GlassTheme.innerSurface))
                                }
                                .buttonStyle(.plain)
                            }

                            InteractiveGermanText(
                                text: coach.germanText,
                                font: .body.weight(.medium),
                                textColor: .white
                            ) { word in
                                store.selectedWordForInspection = SelectedWordContext(word: word, sentence: coach.germanText)
                            }

                            if store.showEnglishTranslations, let en = coach.englishTranslation, !en.isEmpty {
                                Text(en)
                                    .font(.caption)
                                    .foregroundStyle(GlassTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            if let tool = coach.toolSummary, !tool.isEmpty {
                                Label(tool, systemImage: "checkmark.circle.fill")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(GlassTheme.success)
                            }

                            if let tip = coach.correctionTip, !tip.isEmpty {
                                Label(tip, systemImage: "lightbulb.fill")
                                    .font(.caption2)
                                    .foregroundStyle(GlassTheme.warmChampagne)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 18)
                    } else if let err = speech.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(GlassTheme.warning)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Tap the mic and speak German. Your Coach will reply automatically in voice and text right here.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 18)
            }

            // Hands-free Mic Control (auto-sends when you finish speaking or tap Stop!)
            HStack(spacing: 28) {
                if voice.isSpeaking {
                    Button {
                        voice.stop()
                    } label: {
                        Image(systemName: "speaker.slash.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(GlassTheme.cardTint))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                GlowingCircleButton(systemImage: speech.isListening ? "stop.fill" : "mic.fill", size: 68) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    if speech.isListening {
                        finishVoiceTurnAndSend()
                    } else {
                        voice.stop()
                        speech.toggleListening()
                    }
                }
            }
            .padding(.bottom, 14)
        }
        // Auto-send after ~1.2 seconds of silence once the user has spoken!
        .onChange(of: speech.transcript) { _, newValue in
            guard speech.isListening, !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            silenceTask?.cancel()
            silenceTask = Task {
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled, speech.isListening else { return }
                await MainActor.run {
                    finishVoiceTurnAndSend()
                }
            }
        }
        .onDisappear {
            silenceTask?.cancel()
            speech.stopListening()
        }
    }

    private func finishVoiceTurnAndSend() {
        silenceTask?.cancel()
        let spoken = speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        speech.stopListening()
        speech.transcript = ""
        guard !spoken.isEmpty else { return }
        sendPrompt(spoken, speakReply: true)
    }

    private func iconModeButton(_ mode: CoachMode, icon: String, label: String) -> some View {
        let active = store.coachMode == mode
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            isInputFocused = false
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                store.coachMode = mode
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(active ? .white : GlassTheme.textMuted)
                .frame(width: 36, height: 32)
                .background(
                    Capsule().fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(Color.clear))
                )
        }
        .accessibilityLabel(label)
        .buttonStyle(.plain)
    }

    private var savedChatsSheet: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        Button {
                            store.startNewChat()
                            showChatHistory = false
                        } label: {
                            Label("Start New Chat Page", systemImage: "square.and.pencil")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(Capsule().fill(GlassTheme.ctaGradient))
                        }
                        .buttonStyle(.plain)

                        ForEach(store.chatSessions) { session in
                            let isActive = session.id == store.activeChatId
                            Button {
                                store.selectChat(session.id)
                                showChatHistory = false
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(session.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Text(session.messages.last?.germanText ?? "Empty chat")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text(session.updatedAt, style: .relative)
                                            .font(.caption2)
                                            .foregroundStyle(GlassTheme.textMuted)
                                        if isActive {
                                            Text("Active")
                                                .font(.caption2.weight(.bold))
                                                .foregroundStyle(GlassTheme.warmChampagne)
                                        }
                                    }
                                }
                                .padding(14)
                                .glassCard(cornerRadius: 18, isSelected: isActive)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.deleteChat(session.id)
                                } label: {
                                    Label("Delete Chat Page", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Saved Chats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showChatHistory = false }
                }
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
    }

    private var mistakesSheet: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        if store.mistakes.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(GlassTheme.success)
                                Text("No mistakes logged yet")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("Whenever your Coach corrects a German sentence while you chat or speak, it is saved here automatically so you can review and drill it.")
                                    .font(.caption)
                                    .foregroundStyle(GlassTheme.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(24)
                            .frame(maxWidth: .infinity)
                            .glassCard(cornerRadius: 20)
                        } else {
                            ForEach(store.mistakes) { item in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .top, spacing: 6) {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.warning)
                                        Text(item.saidGerman)
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.textSecondary)
                                            .strikethrough(true, color: GlassTheme.warning.opacity(0.7))
                                    }

                                    HStack(alignment: .top, spacing: 6) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.success)
                                        Text(item.betterGerman)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                    }

                                    if !item.reason.isEmpty {
                                        Text(item.reason)
                                            .font(.caption2)
                                            .foregroundStyle(GlassTheme.warmChampagne)
                                    }

                                    HStack(spacing: 8) {
                                        Button {
                                            voice.speak(item.betterGerman, slow: store.slowVoiceDefault)
                                        } label: {
                                            Label("Listen", systemImage: "speaker.wave.2.fill")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(GlassTheme.warmChampagne)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(Capsule().fill(GlassTheme.innerSurface))
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            showMistakes = false
                                            sendPrompt("Kannst du mit mir diesen Satz üben: „\(item.betterGerman)“?", speakReply: false)
                                        } label: {
                                            Label("Drill with Coach", systemImage: "sparkles")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(Capsule().fill(GlassTheme.ctaGradient))
                                        }
                                        .buttonStyle(.plain)

                                        Spacer()

                                        Button {
                                            withAnimation { store.deleteMistake(item.id) }
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.caption)
                                                .foregroundStyle(GlassTheme.textMuted)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .glassCard(cornerRadius: 18)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("My Mistake Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showMistakes = false }
                }
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
    }

    private func sendCurrentInput() {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        inputText = ""
        isInputFocused = false
        sendPrompt(prompt, speakReply: false)
    }

    private func sendPrompt(_ prompt: String, speakReply: Bool) {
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
                notes: store.notes,
                apiKey: store.geminiAPIKey
            )

            let toolSummary = store.applyToolActions(reply.toolActions ?? [])

            if let corrected = reply.correctedSentence?.trimmingCharacters(in: .whitespacesAndNewlines),
               !corrected.isEmpty {
                store.logMistake(
                    said: prompt,
                    better: corrected,
                    reason: reply.correctionTip ?? ""
                )
            }

            store.chatMessages.append(
                GermanChatMessage(
                    isUser: false,
                    germanText: reply.germanReply,
                    englishTranslation: reply.englishTranslation,
                    correctionTip: reply.correctionTip,
                    toolSummary: toolSummary
                )
            )
            isSending = false

            if speakReply {
                voice.speak(reply.germanReply, slow: store.slowVoiceDefault)
            }
        }
    }
}
