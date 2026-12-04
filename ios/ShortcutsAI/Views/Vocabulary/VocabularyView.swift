import SwiftUI

/// Tab 2 — Personal German Vocabulary Bank.
/// Store every word you learn, hear German pronunciation, view Present/Past/Future examples, and practice with your Coach.
struct VocabularyView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var voice = GermanVoiceService.shared

    @State private var searchText: String = ""
    @State private var filter: VocabFilter = .all
    @State private var expandedWordId: UUID? = nil
    @State private var showAddSheet: Bool = false
    @State private var newWordInput: String = ""
    @State private var isEnrichingWord: Bool = false

    private var filteredWords: [VocabWord] {
        store.vocabulary.filter { word in
            let matchesSearch = searchText.trimmingCharacters(in: .whitespaces).isEmpty
                || word.german.localizedCaseInsensitiveContains(searchText)
                || word.english.localizedCaseInsensitiveContains(searchText)

            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .nouns: matchesFilter = word.partOfSpeech.localizedCaseInsensitiveContains("noun") || !word.article.isEmpty
            case .verbs: matchesFilter = word.partOfSpeech.localizedCaseInsensitiveContains("verb")
            case .phrases: matchesFilter = word.partOfSpeech.localizedCaseInsensitiveContains("phrase") || word.partOfSpeech.localizedCaseInsensitiveContains("adj")
            }
            return matchesSearch && matchesFilter
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("My Vocabulary")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(store.vocabulary.count) saved German words • \(store.targetLevel.rawValue)")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    Spacer()
                    Button {
                        newWordInput = ""
                        showAddSheet = true
                    } label: {
                        Label("Add", systemImage: "plus")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(GlassTheme.ctaGradient)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 12)

                // Search bar (recessed dark well)
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(GlassTheme.textMuted)
                    TextField(
                        "",
                        text: $searchText,
                        prompt: Text("Search German or English...").foregroundStyle(GlassTheme.textMuted)
                    )
                    .foregroundStyle(.white)
                    .tint(GlassTheme.lavenderGlow)
                    .font(.subheadline)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(GlassTheme.textMuted)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(GlassTheme.inputWell)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                        )
                )

                // Category filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(VocabFilter.allCases) { item in
                            let active = filter == item
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) { filter = item }
                            } label: {
                                Text(item.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(GlassTheme.cardTint))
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

                // Word Cards
                if filteredWords.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("No words found")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text("Tap + Add above, or tap & hold any German word in Coach chat to save it here.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(cornerRadius: 20)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredWords) { word in
                            vocabCard(word)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(isPresented: $showAddSheet) {
            addWordSheet
        }
    }

    private func vocabCard(_ word: VocabWord) -> some View {
        let isExpanded = expandedWordId == word.id

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                if !word.article.isEmpty {
                    Text(word.article)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(articleColor(word.article)))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(word.german)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(word.english)
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                }

                Spacer()

                Button {
                    voice.speak(word.displayGerman, slow: store.slowVoiceDefault)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.warmChampagne)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.innerSurface))
                        .overlay(Circle().strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        expandedWordId = isExpanded ? nil : word.id
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(GlassTheme.textSecondary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
            }

            if isExpanded {
                Divider().overlay(Color.white.opacity(0.10))

                if !word.pronunciation.isEmpty {
                    Text("Pronunciation: \(word.pronunciation)")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warmChampagne)
                }

                VStack(alignment: .leading, spacing: 8) {
                    if !word.presentExample.isEmpty {
                        exampleLine("Präsens", word.presentExample)
                    }
                    if !word.pastExample.isEmpty {
                        exampleLine("Perfekt", word.pastExample)
                    }
                    if !word.futureExample.isEmpty {
                        exampleLine("Futur I", word.futureExample)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        store.jumpToCoach(
                            withPrompt: "Please show me how to use \"\(word.displayGerman)\" in Present (Präsens), Past (Perfekt), and Future sentences using my vocabulary."
                        )
                    } label: {
                        Label("Practice with Coach", systemImage: "bubble.left.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .buttonStyle(.plain)

                    Button(role: .destructive) {
                        withAnimation { store.deleteWord(word.id) }
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.red.opacity(0.9))
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.red.opacity(0.15)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .glassCard(cornerRadius: 20)
    }

    private func exampleLine(_ label: String, _ sentence: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(GlassTheme.lavenderGlow)
                Text(sentence)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button {
                voice.speak(sentence, slow: store.slowVoiceDefault)
            } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.caption2)
                    .foregroundStyle(GlassTheme.warmChampagne)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(GlassTheme.innerSurface))
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(GlassTheme.innerSurface)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
        )
    }

    private var addWordSheet: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                VStack(alignment: .leading, spacing: 18) {
                    Text("Type any German word or phrase and Gemini will automatically add its article, English meaning, pronunciation, and Present / Past / Future examples.")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.textSecondary)

                    TextField(
                        "",
                        text: $newWordInput,
                        prompt: Text("e.g. vorbereiten, der Bahnhof, sich freuen").foregroundStyle(GlassTheme.textMuted)
                    )
                    .font(.body)
                    .foregroundStyle(.white)
                    .tint(GlassTheme.lavenderGlow)
                    .padding(15)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(GlassTheme.inputWell)
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                    )

                    Button {
                        let clean = newWordInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !clean.isEmpty else { return }
                        isEnrichingWord = true
                        Task {
                            let enriched = await GermanCoachService.shared.lookupWord(
                                word: clean,
                                contextSentence: "",
                                targetLevel: store.targetLevel,
                                existingVocab: store.vocabulary,
                                apiKey: store.geminiAPIKey
                            )
                            store.saveWord(enriched)
                            isEnrichingWord = false
                            showAddSheet = false
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isEnrichingWord {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "sparkles")
                            }
                            Text(isEnrichingWord ? "Generating details..." : "Add to My Vocabulary")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Capsule().fill(GlassTheme.ctaGradient))
                        .opacity(newWordInput.trimmingCharacters(in: .whitespaces).isEmpty || isEnrichingWord ? 0.45 : 1.0)
                    }
                    .disabled(newWordInput.trimmingCharacters(in: .whitespaces).isEmpty || isEnrichingWord)
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Add German Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { showAddSheet = false }
                }
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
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
