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
    @Published var useNeuralVoice: Bool {
        didSet { UserDefaults.standard.set(useNeuralVoice, forKey: Keys.useNeuralVoice) }
    }
    @Published var coachVoiceName: String {
        didSet { UserDefaults.standard.set(coachVoiceName, forKey: Keys.coachVoiceName) }
    }
    @Published var selectedAppleVoiceId: String {
        didSet { UserDefaults.standard.set(selectedAppleVoiceId, forKey: Keys.selectedAppleVoiceId) }
    }
    @Published var dailyReminderEnabled: Bool {
        didSet { UserDefaults.standard.set(dailyReminderEnabled, forKey: Keys.dailyReminderEnabled) }
    }
    @Published var reminderHour: Int {
        didSet { UserDefaults.standard.set(reminderHour, forKey: Keys.reminderHour) }
    }
    @Published var reminderMinute: Int {
        didSet { UserDefaults.standard.set(reminderMinute, forKey: Keys.reminderMinute) }
    }
    @Published var showEnglishTranslations: Bool {
        didSet { UserDefaults.standard.set(showEnglishTranslations, forKey: Keys.showTranslations) }
    }
    @Published var vocabulary: [VocabWord] {
        didSet { persistVocabulary() }
    }
    @Published var notes: [PersonalNote] {
        didSet { persistNotes() }
    }
    @Published var mistakes: [MistakeItem] {
        didSet { persistMistakes() }
    }
    @Published var completedGrammarIds: Set<String> {
        didSet { UserDefaults.standard.set(Array(completedGrammarIds), forKey: Keys.completedGrammar) }
    }
    @Published var dailyLesson: DailyLesson? {
        didSet { persistDailyLesson() }
    }
    @Published var chatSessions: [ChatSession] {
        didSet { persistChatSessions() }
    }
    @Published var activeChatId: UUID

    // Active UI navigation & session state
    @Published var selectedTab: MainTab = .coach
    @Published var coachMode: CoachMode = .chat
    @Published var pendingCoachPrompt: String? = nil

    var chatMessages: [GermanChatMessage] {
        get {
            chatSessions.first(where: { $0.id == activeChatId })?.messages ?? []
        }
        set {
            if let idx = chatSessions.firstIndex(where: { $0.id == activeChatId }) {
                chatSessions[idx].messages = newValue
                chatSessions[idx].updatedAt = Date()
                if chatSessions[idx].title == "New Chat",
                   let firstUser = newValue.first(where: { $0.isUser }) {
                    chatSessions[idx].title = String(firstUser.germanText.prefix(34))
                }
            } else {
                let title = newValue.first(where: { $0.isUser }).map { String($0.germanText.prefix(34)) } ?? "New Chat"
                let session = ChatSession(id: activeChatId, title: title, messages: newValue, updatedAt: Date())
                chatSessions.insert(session, at: 0)
            }
        }
    }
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
        static let useNeuralVoice = "german.useNeuralVoice"
        static let coachVoiceName = "german.coachVoiceName"
        static let selectedAppleVoiceId = "german.selectedAppleVoiceId"
        static let dailyReminderEnabled = "german.dailyReminderEnabled"
        static let reminderHour = "german.reminderHour"
        static let reminderMinute = "german.reminderMinute"
        static let showTranslations = "german.showTranslations"
        static let vocabulary = "german.vocabulary"
        static let notes = "german.notes"
        static let mistakes = "german.mistakes"
        static let completedGrammar = "german.completedGrammar"
        static let dailyLesson = "german.dailyLesson"
        static let chatSessions = "german.chatSessions"
        static let migratedVoiceDefaultV20 = "german.migratedVoiceDefaultV20"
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
        // One-time migration for Build #20: switch default to Apple Premium/Enhanced voice (unlimited, 0ms, avoids Gemini TTS 429)
        if !ud.bool(forKey: Keys.migratedVoiceDefaultV20) {
            ud.set(false, forKey: Keys.useNeuralVoice)
            ud.set(true, forKey: Keys.migratedVoiceDefaultV20)
        }
        self.useNeuralVoice = ud.bool(forKey: Keys.useNeuralVoice)
        self.coachVoiceName = ud.string(forKey: Keys.coachVoiceName) ?? CoachVoiceOption.aoede.rawValue
        self.selectedAppleVoiceId = ud.string(forKey: Keys.selectedAppleVoiceId) ?? ""
        self.dailyReminderEnabled = ud.bool(forKey: Keys.dailyReminderEnabled)
        self.reminderHour = ud.object(forKey: Keys.reminderHour) == nil ? 19 : ud.integer(forKey: Keys.reminderHour)
        self.reminderMinute = ud.integer(forKey: Keys.reminderMinute)
        self.showEnglishTranslations = ud.object(forKey: Keys.showTranslations) == nil ? true : ud.bool(forKey: Keys.showTranslations)

        if let data = ud.data(forKey: Keys.vocabulary),
           let decoded = try? JSONDecoder().decode([VocabWord].self, from: data) {
            self.vocabulary = decoded
        } else {
            self.vocabulary = []
        }

        if let data = ud.data(forKey: Keys.notes),
           let decoded = try? JSONDecoder().decode([PersonalNote].self, from: data) {
            self.notes = decoded
        } else {
            self.notes = []
        }

        if let data = ud.data(forKey: Keys.mistakes),
           let decoded = try? JSONDecoder().decode([MistakeItem].self, from: data) {
            self.mistakes = decoded
        } else {
            self.mistakes = []
        }

        self.completedGrammarIds = Set(ud.stringArray(forKey: Keys.completedGrammar) ?? [])

        if let data = ud.data(forKey: Keys.dailyLesson),
           let decoded = try? JSONDecoder().decode(DailyLesson.self, from: data) {
            self.dailyLesson = decoded
        } else {
            self.dailyLesson = nil
        }

        if let data = ud.data(forKey: Keys.chatSessions),
           let decoded = try? JSONDecoder().decode([ChatSession].self, from: data),
           !decoded.isEmpty {
            self.chatSessions = decoded
            self.activeChatId = decoded[0].id
        } else {
            let initial = ChatSession(title: "New Chat", messages: [])
            self.chatSessions = [initial]
            self.activeChatId = initial.id
        }
    }

    func startNewChat() {
        // Reuse current chat if it's already empty
        if let current = chatSessions.first(where: { $0.id == activeChatId }), current.messages.isEmpty {
            return
        }
        let fresh = ChatSession(title: "New Chat", messages: [], updatedAt: Date())
        chatSessions.insert(fresh, at: 0)
        activeChatId = fresh.id
    }

    func selectChat(_ id: UUID) {
        activeChatId = id
    }

    func deleteChat(_ id: UUID) {
        chatSessions.removeAll { $0.id == id }
        if chatSessions.isEmpty {
            let fresh = ChatSession(title: "New Chat", messages: [])
            chatSessions = [fresh]
            activeChatId = fresh.id
        } else if activeChatId == id {
            activeChatId = chatSessions[0].id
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

    func saveNote(_ note: PersonalNote) {
        var updated = note
        updated.updatedAt = Date()
        if let idx = notes.firstIndex(where: { $0.id == updated.id }) {
            notes[idx] = updated
        } else {
            notes.insert(updated, at: 0)
        }
    }

    func deleteNote(_ id: UUID) {
        notes.removeAll { $0.id == id }
    }

    func logMistake(said: String, better: String, reason: String) {
        let cleanSaid = said.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBetter = better.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanSaid.isEmpty, !cleanBetter.isEmpty,
              cleanSaid.caseInsensitiveCompare(cleanBetter) != .orderedSame else { return }
        if mistakes.first?.saidGerman.caseInsensitiveCompare(cleanSaid) == .orderedSame { return }
        mistakes.insert(MistakeItem(saidGerman: cleanSaid, betterGerman: cleanBetter, reason: reason), at: 0)
        if mistakes.count > 60 {
            mistakes = Array(mistakes.prefix(60))
        }
    }

    func deleteMistake(_ id: UUID) {
        mistakes.removeAll { $0.id == id }
    }

    /// Executes structured tool actions returned by the Gemini Coach (add/edit/delete Vocabulary & Notes).
    func applyToolActions(_ actions: [AgentToolAction]) -> String? {
        guard !actions.isEmpty else { return nil }
        var logs: [String] = []

        for act in actions {
            switch act.type.lowercased() {
            case "add_vocab", "edit_vocab":
                guard let german = act.german?.trimmingCharacters(in: .whitespacesAndNewlines), !german.isEmpty else { continue }
                let existing = vocabulary.first { $0.german.caseInsensitiveCompare(german) == .orderedSame }
                let word = VocabWord(
                    id: existing?.id ?? UUID(),
                    german: german,
                    article: act.article ?? existing?.article ?? "",
                    english: act.english ?? existing?.english ?? "",
                    partOfSpeech: act.partOfSpeech ?? existing?.partOfSpeech ?? "Word",
                    pronunciation: act.pronunciation ?? existing?.pronunciation ?? "",
                    presentExample: act.presentExample ?? existing?.presentExample ?? "",
                    pastExample: act.pastExample ?? existing?.pastExample ?? "",
                    futureExample: act.futureExample ?? existing?.futureExample ?? ""
                )
                saveWord(word)
                logs.append("\(existing == nil ? "Added" : "Updated") vocab “\(word.displayGerman)”")

            case "delete_vocab":
                guard let german = act.german?.trimmingCharacters(in: .whitespacesAndNewlines), !german.isEmpty else { continue }
                let before = vocabulary.count
                vocabulary.removeAll { $0.german.caseInsensitiveCompare(german) == .orderedSame || $0.displayGerman.caseInsensitiveCompare(german) == .orderedSame }
                if vocabulary.count < before {
                    logs.append("Deleted vocab “\(german)”")
                }

            case "create_note", "edit_note":
                let title = (act.noteTitle?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "German Note"
                let body = act.noteBody ?? ""
                if let idx = notes.firstIndex(where: { $0.title.caseInsensitiveCompare(title) == .orderedSame }) {
                    notes[idx].body = body
                    notes[idx].updatedAt = Date()
                    logs.append("Updated note “\(title)”")
                } else {
                    notes.insert(PersonalNote(title: title, body: body), at: 0)
                    logs.append("Created note “\(title)”")
                }

            case "delete_note":
                guard let title = act.noteTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else { continue }
                let before = notes.count
                notes.removeAll { $0.title.caseInsensitiveCompare(title) == .orderedSame }
                if notes.count < before {
                    logs.append("Deleted note “\(title)”")
                }

            default:
                break
            }
        }

        if !logs.isEmpty {
            let summary = logs.joined(separator: " • ")
            showToast(summary)
            return summary
        }
        return nil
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
        [Keys.onboarded, Keys.firstName, Keys.targetLevel, Keys.studyPace, Keys.slowVoice, Keys.showTranslations, Keys.vocabulary, Keys.notes, Keys.completedGrammar, Keys.dailyLesson, Keys.chatSessions]
            .forEach { ud.removeObject(forKey: $0) }
        hasCompletedOnboarding = false
        firstName = ""
        targetLevel = .a2
        studyPace = .daily
        slowVoiceDefault = false
        showEnglishTranslations = true
        vocabulary = []
        notes = []
        completedGrammarIds = []
        dailyLesson = nil
        let fresh = ChatSession(title: "New Chat", messages: [])
        chatSessions = [fresh]
        activeChatId = fresh.id
        selectedTab = .coach
        coachMode = .chat
    }

    private func persistVocabulary() {
        if let data = try? JSONEncoder().encode(vocabulary) {
            UserDefaults.standard.set(data, forKey: Keys.vocabulary)
        }
    }

    private func persistNotes() {
        if let data = try? JSONEncoder().encode(notes) {
            UserDefaults.standard.set(data, forKey: Keys.notes)
        }
    }

    private func persistMistakes() {
        if let data = try? JSONEncoder().encode(mistakes) {
            UserDefaults.standard.set(data, forKey: Keys.mistakes)
        }
    }

    private func persistDailyLesson() {
        if let dailyLesson, let data = try? JSONEncoder().encode(dailyLesson) {
            UserDefaults.standard.set(data, forKey: Keys.dailyLesson)
        } else {
            UserDefaults.standard.removeObject(forKey: Keys.dailyLesson)
        }
    }

    private func persistChatSessions() {
        if let data = try? JSONEncoder().encode(chatSessions) {
            UserDefaults.standard.set(data, forKey: Keys.chatSessions)
        }
    }
}
