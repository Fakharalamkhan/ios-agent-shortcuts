import SwiftUI

enum PrepSection: String, CaseIterable, Identifiable {
    case daily = "Daily"
    case grammar = "Grammar"
    case write = "Write"
    case tests = "Tests"

    var id: String { rawValue }
}

/// Tab 3 — Intensive German Prep: Daily Lesson, Grammar by Topic, Written Test & Listening Test.
struct PrepView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var voice = GermanVoiceService.shared

    @State private var section: PrepSection = .daily
    @State private var isGeneratingLesson: Bool = false

    // Grammar sheet state
    @State private var selectedGrammarTopic: GrammarTopic? = nil
    @State private var grammarDetail: GrammarLessonDetail? = nil
    @State private var isLoadingGrammar: Bool = false

    // Written Test state
    @State private var writtenTest: WrittenTest? = nil
    @State private var writtenAnswers: [Int: String] = [:]
    @State private var writtenGrade: TestGradeResult? = nil
    @State private var isLoadingWritten: Bool = false
    @State private var isGradingWritten: Bool = false

    // Listening Test state
    @State private var listeningTest: ListeningTest? = nil
    @State private var listeningChoices: [Int: Int] = [:]
    @State private var listeningSubmitted: Bool = false
    @State private var isLoadingListening: Bool = false

    // Daily Writing Practice state
    @State private var writingTask: WritingTask? = nil
    @State private var writingText: String = ""
    @State private var writingGrade: WritingGradeResult? = nil
    @State private var isLoadingWriting: Bool = false
    @State private var isGradingWriting: Bool = false

    // Vocab-to-Sentence Drill state
    @State private var drillWords: [String] = []
    @State private var drillTense: String = "Perfekt (Past)"
    @State private var drillInput: String = ""
    @State private var drillResult: SentenceDrillResult? = nil
    @State private var isCheckingDrill: Bool = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Header
                VStack(alignment: .leading, spacing: 2) {
                    Text("German Prep & Tests")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("\(store.targetLevel.badgeText) • \(store.studyPace.rawValue)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GlassTheme.warmChampagne)
                }
                .padding(.top, 12)

                // 3-Pill Section Switcher
                HStack(spacing: 6) {
                    ForEach(PrepSection.allCases) { sec in
                        let active = section == sec
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                section = sec
                            }
                        } label: {
                            Text(sec.rawValue)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule()
                                        .fill(active ? AnyShapeStyle(GlassTheme.ctaGradient) : AnyShapeStyle(Color.clear))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(
                    Capsule()
                        .fill(GlassTheme.cardTint)
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                )

                switch section {
                case .daily:
                    dailyLessonSection
                case .grammar:
                    grammarSection
                case .write:
                    writingPracticeSection
                case .tests:
                    testsSection
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $selectedGrammarTopic) { topic in
            grammarDetailSheet(topic: topic)
        }
    }

    // MARK: - 1. Daily Intensive Lesson

    private var dailyLessonSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.dailyLesson?.title ?? "Today's Intensive Course")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(store.dailyLesson?.focusSummary ?? "5 new \(store.targetLevel.rawValue) words combined with your saved vocabulary in Past, Present & Future.")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }

            Button {
                Task { await generateLesson() }
            } label: {
                HStack(spacing: 8) {
                    if isGeneratingLesson {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(isGeneratingLesson ? "Building Today's Lesson..." : (store.dailyLesson == nil ? "Generate Today's Lesson" : "Generate Fresh Lesson"))
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(Capsule().fill(GlassTheme.ctaGradient))
            }
            .disabled(isGeneratingLesson)
            .buttonStyle(.plain)

            if let lesson = store.dailyLesson, !lesson.words.isEmpty {
                // Save all + Practice with Coach row
                HStack(spacing: 10) {
                    Button {
                        for w in lesson.words { store.saveWord(w) }
                        store.showToast("Added \(lesson.words.count) words to Vocabulary")
                    } label: {
                        Label("Add All to Vocab", systemImage: "bookmark.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(
                                Capsule()
                                    .fill(GlassTheme.cardTint)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.jumpToCoach(withPrompt: lesson.practicePrompt.isEmpty ? "Lass uns die neuen Wörter von heute üben!" : lesson.practicePrompt)
                    } label: {
                        Label("Practice with Coach", systemImage: "bubble.left.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(lesson.words) { word in
                    lessonWordCard(word)
                }
            }
        }
    }

    private func lessonWordCard(_ word: VocabWord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(word.displayGerman)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("\(word.english) • \(word.pronunciation)")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.warmChampagne)
                }
                Spacer()
                Button {
                    voice.speak(word.displayGerman, slow: store.slowVoiceDefault)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.violetGlow.opacity(0.32)))
                }
                .buttonStyle(.plain)

                Button {
                    store.saveWord(word)
                } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(GlassTheme.innerSurface))
                        .overlay(Circle().strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(Color.white.opacity(0.10))

            VStack(alignment: .leading, spacing: 6) {
                if !word.presentExample.isEmpty {
                    tenseMini("Present", word.presentExample)
                }
                if !word.pastExample.isEmpty {
                    tenseMini("Past (Perfekt)", word.pastExample)
                }
                if !word.futureExample.isEmpty {
                    tenseMini("Future", word.futureExample)
                }
            }

            Button {
                store.jumpToCoach(
                    withPrompt: "Please show me more examples of \"\(word.displayGerman)\" in Past (Perfekt) and Present tense using my vocabulary."
                )
            } label: {
                Label("Ask Coach about this word", systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GlassTheme.lavenderGlow)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .glassCard(cornerRadius: 20)
    }

    private func tenseMini(_ label: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(GlassTheme.lavenderGlow)
                InteractiveGermanText(text: text, font: .caption, textColor: .white) { word in
                    store.selectedWordForInspection = SelectedWordContext(word: word, sentence: text)
                }
            }
            Spacer()
            Button {
                voice.speak(text, slow: store.slowVoiceDefault)
            } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.caption2)
                    .foregroundStyle(GlassTheme.warmChampagne)
                    .frame(width: 26, height: 26)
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

    // MARK: - 2. Grammar Topics Roadmap

    private var grammarSection: some View {
        let topics = GermanCurriculum.grammarTopics(for: store.targetLevel)
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(store.targetLevel.rawValue) Grammar Roadmap")
                .font(.headline)
                .foregroundStyle(.white)

            ForEach(topics) { topic in
                let done = store.completedGrammarIds.contains(topic.id)
                Button {
                    selectedGrammarTopic = topic
                    grammarDetail = nil
                    isLoadingGrammar = true
                    Task {
                        grammarDetail = await GermanCoachService.shared.explainGrammar(
                            topic: topic,
                            existingVocab: store.vocabulary,
                            apiKey: store.geminiAPIKey
                        )
                        isLoadingGrammar = false
                    }
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(GlassTheme.violetGlow.opacity(0.28))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                                .frame(width: 42, height: 42)
                            Image(systemName: topic.icon)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(topic.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text(topic.subtitle)
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer()

                        Image(systemName: done ? "checkmark.circle.fill" : "chevron.right")
                            .foregroundStyle(done ? GlassTheme.success : GlassTheme.textMuted)
                    }
                    .padding(14)
                    .glassCard(cornerRadius: 18)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func grammarDetailSheet(topic: GrammarTopic) -> some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if isLoadingGrammar {
                            HStack(spacing: 10) {
                                ProgressView().tint(.white)
                                Text("Preparing \(topic.title) lesson...")
                                    .font(.subheadline)
                                    .foregroundStyle(GlassTheme.textSecondary)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 20)
                        } else if let detail = grammarDetail {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("OVERVIEW")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(GlassTheme.lavenderGlow)
                                Text(detail.explanation)
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 20)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("KEY RULES")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(GlassTheme.warmChampagne)
                                ForEach(detail.keyRules, id: \.self) { rule in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("•").foregroundStyle(GlassTheme.warmChampagne)
                                        Text(rule)
                                            .font(.subheadline)
                                            .foregroundStyle(.white)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 20)

                            VStack(alignment: .leading, spacing: 10) {
                                Text("EXAMPLES")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(GlassTheme.lavenderGlow)
                                ForEach(detail.examples) { ex in
                                    HStack(alignment: .top, spacing: 10) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(ex.german)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.white)
                                            Text(ex.english)
                                                .font(.caption)
                                                .foregroundStyle(GlassTheme.textSecondary)
                                            if !ex.note.isEmpty {
                                                Text(ex.note)
                                                    .font(.caption2)
                                                    .foregroundStyle(GlassTheme.warmChampagne)
                                            }
                                        }
                                        Spacer()
                                        Button {
                                            voice.speak(ex.german, slow: store.slowVoiceDefault)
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
                                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                                    )
                                }
                            }
                            .padding(16)
                            .glassCard(cornerRadius: 20)

                            VStack(spacing: 10) {
                                Button {
                                    store.toggleGrammarCompleted(topic.id)
                                } label: {
                                    let done = store.completedGrammarIds.contains(topic.id)
                                    Label(done ? "Completed" : "Mark Topic Completed", systemImage: done ? "checkmark.circle.fill" : "circle")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity, minHeight: 46)
                                        .background(
                                            Capsule()
                                                .fill(done ? AnyShapeStyle(GlassTheme.success.opacity(0.28)) : AnyShapeStyle(GlassTheme.cardTint))
                                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                                        )
                                }
                                .buttonStyle(.plain)

                                Button {
                                    selectedGrammarTopic = nil
                                    store.jumpToCoach(withPrompt: detail.coachPrompt)
                                } label: {
                                    Label("Practice \(topic.title) with Coach", systemImage: "bubble.left.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity, minHeight: 46)
                                        .background(Capsule().fill(GlassTheme.ctaGradient))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle(topic.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { selectedGrammarTopic = nil }
                }
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
    }

    // MARK: - 2b. Daily Writing Practice & Vocab-to-Sentence Drill

    private var writingPracticeSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Card 1: Goethe / telc Daily Writing Prompt
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Daily Writing (\(store.targetLevel.rawValue))", systemImage: "square.and.pencil")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        Task { await loadWritingTask() }
                    } label: {
                        Text(writingTask == nil ? "Get Prompt" : "New Prompt")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .disabled(isLoadingWriting)
                    .buttonStyle(.plain)
                }

                if isLoadingWriting {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Creating \(store.targetLevel.rawValue) Goethe/telc writing prompt...")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                } else if let task = writingTask {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(GlassTheme.warmChampagne)
                        Text(task.scenario)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)

                        ForEach(task.bulletPoints, id: \.self) { point in
                            HStack(alignment: .top, spacing: 6) {
                                Text("•").foregroundStyle(GlassTheme.lavenderGlow)
                                Text(point)
                                    .font(.caption)
                                    .foregroundStyle(GlassTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(GlassTheme.innerSurface)
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                    )

                    let wordCount = writingText.split { $0.isWhitespace || $0.isNewline }.count
                    HStack {
                        Text("YOUR GERMAN RESPONSE")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(GlassTheme.textMuted)
                        Spacer()
                        Text("\(wordCount) / ~\(task.targetWordCount) words")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(wordCount >= task.targetWordCount ? GlassTheme.success : GlassTheme.warmChampagne)
                    }

                    ZStack(alignment: .topLeading) {
                        if writingText.isEmpty {
                            Text("Schreib hier deine Antwort auf Deutsch...")
                                .font(.subheadline)
                                .foregroundStyle(GlassTheme.textMuted)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $writingText)
                            .scrollContentBackground(.hidden)
                            .foregroundStyle(.white)
                            .tint(GlassTheme.lavenderGlow)
                            .font(.subheadline)
                            .frame(minHeight: 130)
                            .padding(8)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(GlassTheme.inputWell)
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                    )

                    Button {
                        Task { await submitWriting() }
                    } label: {
                        HStack(spacing: 8) {
                            if isGradingWriting { ProgressView().tint(.white) }
                            Text(isGradingWriting ? "Checking German..." : "Check & Grade My Writing")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Capsule().fill(GlassTheme.ctaGradient))
                        .opacity(writingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                    }
                    .disabled(writingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGradingWriting)
                    .buttonStyle(.plain)

                    if let grade = writingGrade {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Score: \(grade.scorePercent)%")
                                    .font(.headline)
                                    .foregroundStyle(grade.scorePercent >= 70 ? GlassTheme.success : GlassTheme.warmChampagne)
                                Spacer()
                                Text("Est. \(grade.cefrEstimate)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(GlassTheme.violetGlow.opacity(0.45)))
                            }

                            Text(grade.summary)
                                .font(.caption)
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)

                            if !grade.corrections.isEmpty {
                                ForEach(grade.corrections) { c in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(c.original)
                                            .font(.caption2)
                                            .foregroundStyle(GlassTheme.warning)
                                            .strikethrough(true, color: GlassTheme.warning.opacity(0.7))
                                        Text(c.corrected)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(GlassTheme.success)
                                        if !c.reason.isEmpty {
                                            Text(c.reason)
                                                .font(.caption2)
                                                .foregroundStyle(GlassTheme.textSecondary)
                                        }
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(GlassTheme.innerSurface))
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("NATURAL MODEL VERSION")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(GlassTheme.lavenderGlow)
                                    Spacer()
                                    Button {
                                        voice.speak(grade.correctedText, slow: store.slowVoiceDefault)
                                    } label: {
                                        Image(systemName: "speaker.wave.2.fill")
                                            .font(.caption)
                                            .foregroundStyle(GlassTheme.warmChampagne)
                                    }
                                    .buttonStyle(.plain)
                                }
                                Text(grade.correctedText)
                                    .font(.caption)
                                    .foregroundStyle(.white)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(GlassTheme.innerSurface))

                            Button {
                                store.saveNote(PersonalNote(
                                    title: task.title,
                                    body: grade.correctedText,
                                    tag: .journal
                                ))
                                store.showToast("Saved corrected draft to Notes ✓")
                            } label: {
                                Label("Save Corrected Draft to Notes", systemImage: "note.text.badge.plus")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(
                                        Capsule()
                                            .fill(GlassTheme.cardTint)
                                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(GlassTheme.violetGlow.opacity(0.14))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                        )
                    }
                } else {
                    Text("Practice 3-minute Goethe/telc-style German writing with CEFR estimation and sentence-by-sentence corrections.")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                }
            }
            .padding(16)
            .glassCard(cornerRadius: 22)

            // Card 2: Vocab-to-Sentence Drill
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Vocab-to-Sentence Drill", systemImage: "bolt.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        pickNewDrill()
                    } label: {
                        Text(drillWords.isEmpty ? "Start Drill" : "Shuffle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .buttonStyle(.plain)
                }

                if drillWords.isEmpty {
                    Text("Builds active recall: write 1 German sentence combining 2 words from your saved Vocabulary in Präsens or Perfekt.")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("USE THESE WORDS IN \(drillTense.uppercased())")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(GlassTheme.warmChampagne)

                        HStack(spacing: 8) {
                            ForEach(drillWords, id: \.self) { w in
                                Text(w)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(GlassTheme.violetGlow.opacity(0.38)))
                            }
                        }
                    }

                    TextField(
                        "",
                        text: $drillInput,
                        prompt: Text("Write 1 German sentence using both words...").foregroundStyle(GlassTheme.textMuted),
                        axis: .vertical
                    )
                    .lineLimit(1...3)
                    .foregroundStyle(.white)
                    .tint(GlassTheme.lavenderGlow)
                    .font(.subheadline)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(GlassTheme.inputWell)
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                    )

                    Button {
                        Task { await checkDrill() }
                    } label: {
                        HStack(spacing: 8) {
                            if isCheckingDrill { ProgressView().tint(.white) }
                            Text(isCheckingDrill ? "Checking..." : "Check My Sentence")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Capsule().fill(GlassTheme.ctaGradient))
                        .opacity(drillInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                    }
                    .disabled(drillInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isCheckingDrill)
                    .buttonStyle(.plain)

                    if let res = drillResult {
                        VStack(alignment: .leading, spacing: 6) {
                            Label(res.isCorrect ? "Super Satz! ✓" : "Fast! Try this version:", systemImage: res.isCorrect ? "checkmark.circle.fill" : "lightbulb.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(res.isCorrect ? GlassTheme.success : GlassTheme.warmChampagne)
                            HStack {
                                Text(res.correctedSentence)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Button {
                                    voice.speak(res.correctedSentence, slow: store.slowVoiceDefault)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.caption)
                                        .foregroundStyle(GlassTheme.warmChampagne)
                                }
                                .buttonStyle(.plain)
                            }
                            Text(res.feedback)
                                .font(.caption2)
                                .foregroundStyle(GlassTheme.textSecondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 14).fill(GlassTheme.innerSurface))
                    }
                }
            }
            .padding(16)
            .glassCard(cornerRadius: 22)
        }
    }

    // MARK: - 3. Written & Listening Tests

    private var testsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            // WRITTEN TEST CARD
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Written Test (\(store.targetLevel.rawValue))", systemImage: "pencil.and.list.clipboard")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        Task { await startWrittenTest() }
                    } label: {
                        Text(writtenTest == nil ? "Start" : "New Test")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .disabled(isLoadingWritten)
                    .buttonStyle(.plain)
                }

                if isLoadingWritten {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Generating \(store.targetLevel.rawValue) written test...")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                } else if let test = writtenTest {
                    ForEach(test.questions) { q in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Q\(q.id) • \(q.instruction)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(GlassTheme.lavenderGlow)
                            Text(q.promptGerman)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            if !q.hint.isEmpty {
                                Text("Hint: \(q.hint)")
                                    .font(.caption2)
                                    .foregroundStyle(GlassTheme.textMuted)
                            }
                            TextField(
                                "",
                                text: Binding(
                                    get: { writtenAnswers[q.id] ?? "" },
                                    set: { writtenAnswers[q.id] = $0 }
                                ),
                                prompt: Text("Type your German answer...").foregroundStyle(GlassTheme.textMuted),
                                axis: .vertical
                            )
                            .lineLimit(1...3)
                            .foregroundStyle(.white)
                            .tint(GlassTheme.lavenderGlow)
                            .font(.subheadline)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(GlassTheme.inputWell)
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                            )
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(GlassTheme.innerSurface)
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                        )
                    }

                    Button {
                        Task { await submitWrittenTest() }
                    } label: {
                        HStack(spacing: 8) {
                            if isGradingWritten { ProgressView().tint(.white) }
                            Text(isGradingWritten ? "Grading..." : "Grade My Written Test")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .disabled(isGradingWritten)
                    .buttonStyle(.plain)

                    if let grade = writtenGrade {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Score: \(grade.scorePercent)%")
                                    .font(.title3.bold())
                                    .foregroundStyle(grade.scorePercent >= 70 ? GlassTheme.success : GlassTheme.warmChampagne)
                                Spacer()
                            }
                            Text(grade.summary)
                                .font(.caption)
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)

                            ForEach(grade.items) { item in
                                VStack(alignment: .leading, spacing: 4) {
                                    Label(item.isCorrect ? "Q\(item.id) Correct" : "Q\(item.id) Correction", systemImage: item.isCorrect ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(item.isCorrect ? GlassTheme.success : GlassTheme.warning)
                                    Text(item.correction)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(item.explanation)
                                        .font(.caption2)
                                        .foregroundStyle(GlassTheme.textSecondary)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 12).fill(GlassTheme.innerSurface))
                            }
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(GlassTheme.violetGlow.opacity(0.14))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                        )
                    }
                } else {
                    Text("Tap Start to get a 4-question \(store.targetLevel.rawValue) German written test graded by Gemini with exact corrections.")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                }
            }
            .padding(16)
            .glassCard(cornerRadius: 22)

            // LISTENING TEST CARD (Hörverstehen)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Listening Test (Hörverstehen)", systemImage: "headphones")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        Task { await startListeningTest() }
                    } label: {
                        Text(listeningTest == nil ? "Start" : "New Audio")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(GlassTheme.ctaGradient))
                    }
                    .disabled(isLoadingListening)
                    .buttonStyle(.plain)
                }

                if isLoadingListening {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Generating German audio passage...")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                } else if let test = listeningTest {
                    Text(test.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GlassTheme.warmChampagne)

                    // Audio Player Controls
                    HStack(spacing: 10) {
                        Button {
                            voice.speak(test.audioScriptGerman, slow: false)
                        } label: {
                            Label("Play Audio", systemImage: "play.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 42)
                                .background(Capsule().fill(GlassTheme.ctaGradient))
                        }
                        .buttonStyle(.plain)

                        Button {
                            voice.speak(test.audioScriptGerman, slow: true)
                        } label: {
                            Label("Slow", systemImage: "tortoise.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 42)
                                .background(
                                    Capsule()
                                        .fill(GlassTheme.innerSurface)
                                        .overlay(Capsule().strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)

                        if voice.isSpeaking {
                            Button {
                                voice.stop()
                            } label: {
                                Image(systemName: "stop.fill")
                                    .font(.caption)
                                    .foregroundStyle(.white)
                                    .frame(width: 42, height: 42)
                                    .background(Circle().fill(Color.red.opacity(0.3)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Questions
                    ForEach(test.questions) { q in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Q\(q.id). \(q.question)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)

                            ForEach(Array(q.options.enumerated()), id: \.offset) { idx, opt in
                                let picked = listeningChoices[q.id] == idx
                                let isRight = listeningSubmitted && idx == q.correctIndex
                                let isWrongPick = listeningSubmitted && picked && idx != q.correctIndex
                                Button {
                                    guard !listeningSubmitted else { return }
                                    listeningChoices[q.id] = idx
                                } label: {
                                    HStack {
                                        Text(opt)
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        if isRight {
                                            Image(systemName: "checkmark.circle.fill").foregroundStyle(GlassTheme.success)
                                        } else if isWrongPick {
                                            Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                                        } else if picked {
                                            Image(systemName: "checkmark.circle.fill").foregroundStyle(GlassTheme.warmChampagne)
                                        }
                                    }
                                    .padding(11)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(
                                                isRight ? GlassTheme.success.opacity(0.18) :
                                                isWrongPick ? Color.red.opacity(0.18) :
                                                picked ? GlassTheme.violetGlow.opacity(0.28) :
                                                GlassTheme.inputWell
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(picked ? GlassTheme.lavenderGlow.opacity(0.5) : GlassTheme.innerBorder, lineWidth: 1)
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(GlassTheme.innerSurface)
                        )
                    }

                    if !listeningSubmitted {
                        Button {
                            listeningSubmitted = true
                        } label: {
                            Text("Check Listening Answers & Reveal Transcript")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(Capsule().fill(GlassTheme.ctaGradient))
                        }
                        .buttonStyle(.plain)
                    } else {
                        let correctCount = test.questions.filter { listeningChoices[$0.id] == $0.correctIndex }.count
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Listening Score: \(correctCount) / \(test.questions.count)")
                                .font(.headline)
                                .foregroundStyle(GlassTheme.success)

                            Text("GERMAN TRANSCRIPT (TAP ANY WORD)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(GlassTheme.lavenderGlow)

                            InteractiveGermanText(text: test.audioScriptGerman, font: .subheadline, textColor: .white) { word in
                                store.selectedWordForInspection = SelectedWordContext(word: word, sentence: test.audioScriptGerman)
                            }

                            Divider().overlay(Color.white.opacity(0.10))

                            Text(test.englishSummary)
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(GlassTheme.violetGlow.opacity(0.14))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                        )
                    }
                } else {
                    Text("Listen to a spoken German passage (Normal or Slow speed), answer comprehension questions, and reveal the interactive transcript.")
                        .font(.caption)
                        .foregroundStyle(GlassTheme.textSecondary)
                }
            }
            .padding(16)
            .glassCard(cornerRadius: 22)
        }
    }

    // MARK: - Actions

    private func generateLesson() async {
        isGeneratingLesson = true
        store.dailyLesson = await GermanCoachService.shared.generateDailyLesson(
            targetLevel: store.targetLevel,
            pace: store.studyPace,
            existingVocab: store.vocabulary,
            apiKey: store.geminiAPIKey
        )
        isGeneratingLesson = false
    }

    private func startWrittenTest() async {
        isLoadingWritten = true
        writtenGrade = nil
        writtenAnswers = [:]
        writtenTest = await GermanCoachService.shared.generateWrittenTest(
            targetLevel: store.targetLevel,
            vocabulary: store.vocabulary,
            apiKey: store.geminiAPIKey
        )
        isLoadingWritten = false
    }

    private func submitWrittenTest() async {
        guard let test = writtenTest else { return }
        isGradingWritten = true
        writtenGrade = await GermanCoachService.shared.gradeWrittenTest(
            test: test,
            answers: writtenAnswers,
            targetLevel: store.targetLevel,
            apiKey: store.geminiAPIKey
        )
        isGradingWritten = false
    }

    private func startListeningTest() async {
        isLoadingListening = true
        listeningChoices = [:]
        listeningSubmitted = false
        voice.stop()
        listeningTest = await GermanCoachService.shared.generateListeningTest(
            targetLevel: store.targetLevel,
            vocabulary: store.vocabulary,
            apiKey: store.geminiAPIKey
        )
        isLoadingListening = false
    }

    private func loadWritingTask() async {
        isLoadingWriting = true
        writingGrade = nil
        writingText = ""
        writingTask = await GermanCoachService.shared.generateWritingTask(
            targetLevel: store.targetLevel,
            vocabulary: store.vocabulary,
            apiKey: store.geminiAPIKey
        )
        isLoadingWriting = false
    }

    private func submitWriting() async {
        guard let task = writingTask else { return }
        isGradingWriting = true
        let result = await GermanCoachService.shared.gradeWriting(
            task: task,
            userText: writingText,
            targetLevel: store.targetLevel,
            apiKey: store.geminiAPIKey
        )
        writingGrade = result
        for c in result.corrections.prefix(3) {
            store.logMistake(said: c.original, better: c.corrected, reason: c.reason)
        }
        isGradingWriting = false
    }

    private func pickNewDrill() {
        let pool = store.vocabulary.isEmpty
            ? GermanCurriculum.starterVocabulary(for: store.targetLevel)
            : store.vocabulary
        let picked = Array(pool.shuffled().prefix(2)).map(\.displayGerman)
        drillWords = picked
        drillTense = ["Präsens (Present)", "Perfekt (Past)", "Futur I (Future)"].randomElement() ?? "Perfekt (Past)"
        drillInput = ""
        drillResult = nil
    }

    private func checkDrill() async {
        isCheckingDrill = true
        let res = await GermanCoachService.shared.checkSentenceDrill(
            targetWords: drillWords,
            tense: drillTense,
            userSentence: drillInput,
            targetLevel: store.targetLevel,
            apiKey: store.geminiAPIKey
        )
        drillResult = res
        if !res.isCorrect {
            store.logMistake(said: drillInput, better: res.correctedSentence, reason: res.feedback)
        }
        isCheckingDrill = false
    }
}
