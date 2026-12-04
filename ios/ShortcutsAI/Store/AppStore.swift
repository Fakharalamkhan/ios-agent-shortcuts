import Foundation
import SwiftUI

/// Local on-device store for your German learning profile, saved vocabulary, daily lesson cache, and chat session.
@MainActor
final class AppStore: ObservableObject {
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarded) }
    }
    @Published var firstName: String {
        didSet { UserDefaults.standard.set(firstName, forKey: Keys.firstName) }
    }
    @Published var targetLevel: GermanLevel {
        didSet { UserDefaults.standard.set(targetLevel.rawValue, forKey: Keys.targetLevel) }
    }
    @Published var studyPace: StudyPace {
        didSet { UserDefaults.standard.set(studyPace.rawValue, forKey: Keys.studyPace) }
    }
    @Published var geminiAPIKey: String {
        didSet { UserDefaults.standard.set(geminiAPIKey, forKey: Keys.geminiAPIKey) }
    }
    @Published var slowVoiceDefault: Bool {
        didSet { UserDefaults.standard.set(slowVoiceDefault, forKey: Keys.slowVoice) }
    }
    @Published var showEnglishTranslations: Bool {
        didSet { UserDefaults.standard.set(showEnglishTranslations, forKey: Keys.showTranslations) }
    }
    @Published var vocabulary: [VocabWord] {
        didSet { persistVocabulary() }
    }
    @Published var completedGrammarIds: Set<String> {
        didSet { UserDefaults.standard.set(Array(completedGrammarIds), forKey: Keys.completedGrammar) }
    }
    @Published var dailyLesson: DailyLesson? {
        didSet { persistDailyLesson() }
    }

    // Active UI navigation & session state
    @Published var selectedTab: MainTab = .coach
    @Published var coachMode: CoachMode = .chat
    @Published var chatMessages: [GermanChatMessage] = []
    @Published var pendingCoachPrompt: String? = nil
    @Published var selectedWordForInspection: SelectedWordContext? = nil
    @Published var toastMessage: String? = nil

    private enum Keys {
        static let onboarded = "german.onboarded"
        static let firstName = "german.firstName"
        static let targetLevel = "german.targetLevel"
        static let studyPace = "german.studyPace"
        static let geminiAPIKey = "german.geminiAPIKey"
        static let legacyGeminiKey = "shortcutsai.geminiAPIKey"
        static let slowVoice = "german.slowVoice"
        static let showTranslations = "german.showTranslations"
        static let vocabulary = "german.vocabulary"
        static let completedGrammar = "german.completedGrammar"
        static let dailyLesson = "german.dailyLesson"
    }

    init() {
        let ud = UserDefaults.standard
        self.hasCompletedOnboarding = ud.bool(forKey: Keys.onboarded)
        self.firstName = ud.string(forKey: Keys.firstName) ?? ""
        self.targetLevel = GermanLevel(rawValue: ud.string(forKey: Keys.targetLevel) ?? "") ?? .a2
        self.studyPace = StudyPace(rawValue: ud.string(forKey: Keys.studyPace) ?? "") ?? .daily
        // Carry over any Gemini API key the user already pasted in an earlier build
        let savedKey = ud.string(forKey: Keys.geminiAPIKey) ?? ud.string(forKey: Keys.legacyGeminiKey) ?? ""
        self.geminiAPIKey = savedKey
        self.slowVoiceDefault = ud.bool(forKey: Keys.slowVoice)
        self.showEnglishTranslations = ud.object(forKey: Keys.showTranslations) == nil ? true : ud.bool(forKey: Keys.showTranslations)

        if let data = ud.data(forKey: Keys.vocabulary),
           let decoded = try? JSONDecoder().decode([VocabWord].self, from: data) {
            self.vocabulary = decoded
        } else {
            self.vocabulary = []
        }

        self.completedGrammarIds = Set(ud.stringArray(forKey: Keys.completedGrammar) ?? [])

        if let data = ud.data(forKey: Keys.dailyLesson),
           let decoded = try? JSONDecoder().decode(DailyLesson.self, from: data) {
            self.dailyLesson = decoded
        } else {
            self.dailyLesson = nil
        }
    }

    func completeOnboarding(name: String, level: GermanLevel, pace: StudyPace, apiKey: String) {
        self.firstName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.targetLevel = level
        self.studyPace = pace
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            self.geminiAPIKey = trimmedKey
        }
        if self.vocabulary.isEmpty {
            self.vocabulary = GermanCurriculum.starterVocabulary(for: level)
        }
        self.hasCompletedOnboarding = true
    }

    func saveWord(_ word: VocabWord) {
        let clean = word.german.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        if let idx = vocabulary.firstIndex(where: { $0.german.caseInsensitiveCompare(clean) == .orderedSame }) {
            vocabulary[idx] = word
            showToast("Updated “\(word.displayGerman)”")
        } else {
            vocabulary.insert(word, at: 0)
            showToast("Added “\(word.displayGerman)” to Vocabulary")
        }
    }

    func deleteWord(_ id: UUID) {
        vocabulary.removeAll { $0.id == id }
    }

    func toggleGrammarCompleted(_ id: String) {
        if completedGrammarIds.contains(id) {
            completedGrammarIds.remove(id)
        } else {
            completedGrammarIds.insert(id)
        }
    }

    func jumpToCoach(withPrompt prompt: String) {
        selectedTab = .coach
        coachMode = .chat
        pendingCoachPrompt = prompt
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }

    func resetAllData() {
        let ud = UserDefaults.standard
        [Keys.onboarded, Keys.firstName, Keys.targetLevel, Keys.studyPace, Keys.slowVoice, Keys.showTranslations, Keys.vocabulary, Keys.completedGrammar, Keys.dailyLesson]
            .forEach { ud.removeObject(forKey: $0) }
        hasCompletedOnboarding = false
        firstName = ""
        targetLevel = .a2
        studyPace = .daily
        slowVoiceDefault = false
        showEnglishTranslations = true
        vocabulary = []
        completedGrammarIds = []
        dailyLesson = nil
        chatMessages = []
        selectedTab = .coach
        coachMode = .chat
    }

    private func persistVocabulary() {
        if let data = try? JSONEncoder().encode(vocabulary) {
            UserDefaults.standard.set(data, forKey: Keys.vocabulary)
        }
    }

    private func persistDailyLesson() {
        if let dailyLesson, let data = try? JSONEncoder().encode(dailyLesson) {
            UserDefaults.standard.set(data, forKey: Keys.dailyLesson)
        } else {
            UserDefaults.standard.removeObject(forKey: Keys.dailyLesson)
        }
    }
}
