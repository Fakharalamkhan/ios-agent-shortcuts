import SwiftUI

/// Bottom sheet shown when the user taps or holds any German word — meaning, pronunciation, 3 tenses, Save to Vocab, & Ask Coach.
struct WordInspectorSheet: View {
    let context: SelectedWordContext
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var voice = GermanVoiceService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var result: VocabWord?
    @State private var isLoading: Bool = true
    @State private var isSaved: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Header Card: Word + Play Normal / Slow German Voice
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(alignment: .center, spacing: 10) {
                                if let art = result?.article, !art.isEmpty {
                                    Text(art)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(articleColor(art)))
                                }

                                Text(result?.german ?? context.word)
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)

                                Spacer()

                                if let pos = result?.partOfSpeech, !pos.isEmpty {
                                    Text(pos)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(GlassTheme.lavenderGlow)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(GlassTheme.violetGlow.opacity(0.24)))
                                }
                            }

                            if let pron = result?.pronunciation, !pron.isEmpty {
                                Text("Pronunciation: \(pron)")
                                    .font(.caption)
                                    .foregroundStyle(GlassTheme.warmChampagne)
                            }

                            // Audio buttons
                            HStack(spacing: 10) {
                                Button {
                                    voice.speak(result?.displayGerman ?? context.word, slow: false)
                                } label: {
                                    Label("Play Voice", systemImage: "speaker.wave.2.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity, minHeight: 42)
                                        .background(Capsule().fill(GlassTheme.ctaGradient))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    voice.speak(result?.displayGerman ?? context.word, slow: true)
                                } label: {
                                    Label("Slow", systemImage: "tortoise.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 16)
                                        .frame(minHeight: 42)
                                        .background(
                                            Capsule()
                                                .fill(GlassTheme.innerSurface)
                                                .overlay(Capsule().strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                        .glassCard(cornerRadius: 22)

                        if isLoading {
                            HStack(spacing: 10) {
                                ProgressView().tint(.white)
                                Text("Looking up meaning & examples...")
                                    .font(.subheadline)
                                    .foregroundStyle(GlassTheme.textSecondary)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 20)
                        } else if let word = result {
                            // Meaning Card
                            VStack(alignment: .leading, spacing: 6) {
                                Text("MEANING")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(GlassTheme.textMuted)
                                Text(word.english)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 20)

                            // 3-Tense Examples Card
                            if !word.presentExample.isEmpty || !word.pastExample.isEmpty || !word.futureExample.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("EXAMPLES IN CONTEXT")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(GlassTheme.textMuted)

                                    if !word.presentExample.isEmpty {
                                        tenseRow(label: "Präsens (Present)", sentence: word.presentExample)
                                    }
                                    if !word.pastExample.isEmpty {
                                        tenseRow(label: "Perfekt (Past)", sentence: word.pastExample)
                                    }
                                    if !word.futureExample.isEmpty {
                                        tenseRow(label: "Futur I (Future)", sentence: word.futureExample)
                                    }
                                }
                                .padding(16)
                                .glassCard(cornerRadius: 20)
                            }

                            // Save + Practice with Coach buttons
                            VStack(spacing: 10) {
                                Button {
                                    store.saveWord(word)
                                    isSaved = true
                                } label: {
                                    Label(isSaved ? "Saved in My Vocabulary" : "Save to My Vocabulary", systemImage: isSaved ? "checkmark.circle.fill" : "bookmark.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity, minHeight: 46)
                                        .background(
                                            Capsule()
                                                .fill(isSaved ? AnyShapeStyle(GlassTheme.success.opacity(0.28)) : AnyShapeStyle(GlassTheme.ctaGradient))
                                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                                        )
                                }
                                .disabled(isSaved)
                                .buttonStyle(.plain)

                                Button {
                                    dismiss()
                                    store.jumpToCoach(
                                        withPrompt: "Please show me how to use \"\(word.displayGerman)\" in Present (Präsens), Past (Perfekt), and Future sentences with my vocabulary."
                                    )
                                } label: {
                                    Label("Ask Coach to Practice This Word", systemImage: "bubble.left.and.bubble.right.fill")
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
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Word Inspector")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
        .task {
            isLoading = true
            let lookedUp = await GermanCoachService.shared.lookupWord(
                word: context.word,
                contextSentence: context.sentence,
                targetLevel: store.targetLevel,
                existingVocab: store.vocabulary,
                apiKey: store.geminiAPIKey
            )
            result = lookedUp
            isSaved = store.vocabulary.contains { $0.german.caseInsensitiveCompare(lookedUp.german) == .orderedSame }
            isLoading = false
        }
    }

    private func tenseRow(label: String, sentence: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(GlassTheme.lavenderGlow)
                Text(sentence)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button {
                voice.speak(sentence, slow: store.slowVoiceDefault)
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.caption)
                    .foregroundStyle(GlassTheme.warmChampagne)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(GlassTheme.innerSurface))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(GlassTheme.innerSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                )
        )
    }

    private func articleColor(_ article: String) -> Color {
        switch article.lowercased() {
        case "der": return Color(hex: 0x3B82F6)
        case "die": return Color(hex: 0xEC4899)
        case "das": return Color(hex: 0x10B981)
        default: return GlassTheme.violetGlow
        }
    }
}
