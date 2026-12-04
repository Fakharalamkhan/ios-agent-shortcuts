import Foundation

enum GermanLevel: String, CaseIterable, Codable, Identifiable {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"

    var id: String { rawValue }

    var currentStage: String {
        switch self {
        case .a1: return "Absolute Beginner"
        case .a2: return "Completed A1"
        case .b1: return "Completed A2"
        case .b2: return "Completed B1"
        }
    }

    var tagline: String {
        switch self {
        case .a1: return "Start from basics & everyday phrases"
        case .a2: return "On A1 now — preparing for A2 exam"
        case .b1: return "On A2 now — building B1 fluency"
        case .b2: return "On B1 now — mastering B2 German"
        }
    }

    var badgeText: String {
        switch self {
        case .a1: return "Beginner → A1"
        case .a2: return "A1 → Preparing A2"
        case .b1: return "A2 → Preparing B1"
        case .b2: return "B1 → Preparing B2"
        }
    }

    var symbol: String {
        switch self {
        case .a1: return "leaf.fill"
        case .a2: return "flame.fill"
        case .b1: return "sparkles"
        case .b2: return "crown.fill"
        }
    }

    var accentHex: UInt {
        switch self {
        case .a1: return 0x64D2FF
        case .a2: return 0x8F7BFF
        case .b1: return 0xFFB86C
        case .b2: return 0xFF8FB1
        }
    }
}

enum StudyPace: String, CaseIterable, Codable, Identifiable {
    case light = "Light (15 min/day)"
    case daily = "Daily (30 min/day)"
    case intensive = "Intensive (60 min/day)"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .light: return "sun.min.fill"
        case .daily: return "bolt.fill"
        case .intensive: return "flame.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .light: return "5 new words + short daily chat"
        case .daily: return "Intensive vocab + 1 grammar topic + chat"
        case .intensive: return "Full course + grammar + daily written & listening tests"
        }
    }
}

enum MainTab: Int, CaseIterable {
    case coach = 0
    case vocabulary = 1
    case notes = 2
    case prep = 3
}

enum CoachMode: String, CaseIterable {
    case chat = "Chat"
    case voice = "Speak"
}

enum VocabFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case nouns = "Nouns"
    case verbs = "Verbs"
    case phrases = "Phrases"

    var id: String { rawValue }
}

struct VocabWord: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var german: String
    var article: String // "der", "die", "das", or ""
    var english: String
    var partOfSpeech: String // "Noun", "Verb", "Adjective", "Phrase"
    var pronunciation: String
    var presentExample: String
    var pastExample: String
    var futureExample: String
    var createdAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, german, article, english
        case partOfSpeech = "part_of_speech"
        case pronunciation
        case presentExample = "present_example"
        case pastExample = "past_example"
        case futureExample = "future_example"
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        german: String,
        article: String = "",
        english: String,
        partOfSpeech: String = "Phrase",
        pronunciation: String = "",
        presentExample: String = "",
        pastExample: String = "",
        futureExample: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.german = german
        self.article = article
        self.english = english
        self.partOfSpeech = partOfSpeech
        self.pronunciation = pronunciation
        self.presentExample = presentExample
        self.pastExample = pastExample
        self.futureExample = futureExample
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        self.german = try c.decode(String.self, forKey: .german)
        self.article = (try? c.decode(String.self, forKey: .article)) ?? ""
        self.english = (try? c.decode(String.self, forKey: .english)) ?? ""
        self.partOfSpeech = (try? c.decode(String.self, forKey: .partOfSpeech)) ?? "Word"
        self.pronunciation = (try? c.decode(String.self, forKey: .pronunciation)) ?? ""
        self.presentExample = (try? c.decode(String.self, forKey: .presentExample)) ?? ""
        self.pastExample = (try? c.decode(String.self, forKey: .pastExample)) ?? ""
        self.futureExample = (try? c.decode(String.self, forKey: .futureExample)) ?? ""
        self.createdAt = (try? c.decode(Date.self, forKey: .createdAt)) ?? Date()
    }

    var displayGerman: String {
        article.isEmpty ? german : "\(article) \(german)"
    }
}

struct PersonalNote: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var body: String
    var updatedAt: Date = Date()
}

struct AgentToolAction: Codable, Equatable {
    var type: String // add_vocab, edit_vocab, delete_vocab, create_note, edit_note, delete_note
    var german: String?
    var article: String?
    var english: String?
    var partOfSpeech: String?
    var pronunciation: String?
    var presentExample: String?
    var pastExample: String?
    var futureExample: String?
    var noteTitle: String?
    var noteBody: String?

    enum CodingKeys: String, CodingKey {
        case type, german, article, english
        case partOfSpeech = "part_of_speech"
        case pronunciation
        case presentExample = "present_example"
        case pastExample = "past_example"
        case futureExample = "future_example"
        case noteTitle = "note_title"
        case noteBody = "note_body"
    }
}

struct NoteAssistResult: Codable, Equatable {
    var revisedTitle: String
    var revisedBody: String
    var feedback: String

    enum CodingKeys: String, CodingKey {
        case revisedTitle = "revised_title"
        case revisedBody = "revised_body"
        case feedback
    }
}

struct GermanChatMessage: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var isUser: Bool
    var germanText: String
    var englishTranslation: String?
    var correctionTip: String?
    var toolSummary: String?
    var timestamp: Date = Date()
}

struct ChatSession: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var messages: [GermanChatMessage]
    var updatedAt: Date = Date()
}

struct CoachReplyPayload: Codable {
    var germanReply: String
    var englishTranslation: String
    var correctionTip: String?
    var toolActions: [AgentToolAction]?

    enum CodingKeys: String, CodingKey {
        case germanReply = "german_reply"
        case englishTranslation = "english_translation"
        case correctionTip = "correction_tip"
        case toolActions = "tool_actions"
    }
}

struct DailyLesson: Codable, Equatable {
    var dateKey: String
    var title: String
    var focusSummary: String
    var words: [VocabWord]
    var practicePrompt: String

    enum CodingKeys: String, CodingKey {
        case dateKey = "date_key"
        case title
        case focusSummary = "focus_summary"
        case words
        case practicePrompt = "practice_prompt"
    }

    init(dateKey: String = "", title: String, focusSummary: String, words: [VocabWord], practicePrompt: String) {
        self.dateKey = dateKey
        self.title = title
        self.focusSummary = focusSummary
        self.words = words
        self.practicePrompt = practicePrompt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.dateKey = (try? c.decode(String.self, forKey: .dateKey)) ?? ""
        self.title = try c.decode(String.self, forKey: .title)
        self.focusSummary = (try? c.decode(String.self, forKey: .focusSummary)) ?? ""
        self.words = (try? c.decode([VocabWord].self, forKey: .words)) ?? []
        self.practicePrompt = (try? c.decode(String.self, forKey: .practicePrompt)) ?? ""
    }
}

struct GrammarTopic: Identifiable, Equatable {
    let id: String
    let level: GermanLevel
    let title: String
    let subtitle: String
    let icon: String
}

struct GrammarLessonDetail: Codable, Equatable {
    var title: String
    var explanation: String
    var keyRules: [String]
    var examples: [GrammarExample]
    var coachPrompt: String

    enum CodingKeys: String, CodingKey {
        case title, explanation
        case keyRules = "key_rules"
        case examples
        case coachPrompt = "coach_prompt"
    }
}

struct GrammarExample: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var german: String
    var english: String
    var note: String

    enum CodingKeys: String, CodingKey {
        case german, english, note
    }

    init(german: String, english: String, note: String = "") {
        self.german = german
        self.english = english
        self.note = note
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.german = try c.decode(String.self, forKey: .german)
        self.english = (try? c.decode(String.self, forKey: .english)) ?? ""
        self.note = (try? c.decode(String.self, forKey: .note)) ?? ""
    }
}

struct WrittenTestQuestion: Codable, Identifiable, Equatable {
    var id: Int
    var instruction: String
    var promptGerman: String
    var hint: String

    enum CodingKeys: String, CodingKey {
        case id, instruction
        case promptGerman = "prompt_german"
        case hint
    }
}

struct WrittenTest: Codable, Equatable {
    var title: String
    var questions: [WrittenTestQuestion]
}

struct TestFeedbackItem: Codable, Identifiable, Equatable {
    var id: Int
    var isCorrect: Bool
    var correction: String
    var explanation: String

    enum CodingKeys: String, CodingKey {
        case id
        case isCorrect = "is_correct"
        case correction, explanation
    }
}

struct TestGradeResult: Codable, Equatable {
    var scorePercent: Int
    var summary: String
    var items: [TestFeedbackItem]

    enum CodingKeys: String, CodingKey {
        case scorePercent = "score_percent"
        case summary, items
    }
}

struct ListeningQuestion: Codable, Identifiable, Equatable {
    var id: Int
    var question: String
    var options: [String]
    var correctIndex: Int

    enum CodingKeys: String, CodingKey {
        case id, question, options
        case correctIndex = "correct_index"
    }
}

struct ListeningTest: Codable, Equatable {
    var title: String
    var audioScriptGerman: String
    var englishSummary: String
    var questions: [ListeningQuestion]

    enum CodingKeys: String, CodingKey {
        case title
        case audioScriptGerman = "audio_script_german"
        case englishSummary = "english_summary"
        case questions
    }
}

struct SelectedWordContext: Identifiable, Equatable {
    let id = UUID()
    let word: String
    let sentence: String
}

enum GermanCurriculum {
    static func starterVocabulary(for level: GermanLevel) -> [VocabWord] {
        switch level {
        case .a1:
            return [
                VocabWord(german: "lernen", article: "", english: "to learn", partOfSpeech: "Verb", pronunciation: "LEHR-nen", presentExample: "Ich lerne jeden Tag Deutsch.", pastExample: "Gestern habe ich zehn Wörter gelernt.", futureExample: "Morgen werde ich weiter lernen."),
                VocabWord(german: "Tag", article: "der", english: "day", partOfSpeech: "Noun", pronunciation: "tahk", presentExample: "Heute ist ein schöner Tag.", pastExample: "Der Tag war sehr lang.", futureExample: "Morgen wird ein guter Tag sein.")
            ]
        case .a2:
            return [
                VocabWord(german: "Termin", article: "der", english: "appointment", partOfSpeech: "Noun", pronunciation: "tehr-MEEN", presentExample: "Ich habe heute einen Termin beim Arzt.", pastExample: "Gestern habe ich meinen Termin verschoben.", futureExample: "Nächste Woche werde ich einen neuen Termin machen."),
                VocabWord(german: "verstehen", article: "", english: "to understand", partOfSpeech: "Verb", pronunciation: "fehr-SHTEH-en", presentExample: "Ich verstehe die Frage gut.", pastExample: "Ich habe den Text sofort verstanden.", futureExample: "Bald werde ich alles besser verstehen."),
                VocabWord(german: "einkaufen", article: "", english: "to go shopping", partOfSpeech: "Verb", pronunciation: "EYN-kow-fen", presentExample: "Ich kaufe am Abend im Supermarkt ein.", pastExample: "Gestern habe ich Brot und Obst eingekauft.", futureExample: "Am Samstag werde ich für die Woche einkaufen.")
            ]
        case .b1, .b2:
            return [
                VocabWord(german: "Erfahrung", article: "die", english: "experience", partOfSpeech: "Noun", pronunciation: "ehr-FAH-roong", presentExample: "Ich sammle wichtige Erfahrung in meinem Beruf.", pastExample: "Ich habe letztes Jahr viel Erfahrung gesammelt.", futureExample: "In diesem Projekt werde ich neue Erfahrung machen."),
                VocabWord(german: "entscheiden", article: "", english: "to decide", partOfSpeech: "Verb", pronunciation: "ent-SHY-den", presentExample: "Wir entscheiden heute über den Plan.", pastExample: "Ich habe mich für den Intensivkurs entschieden.", futureExample: "Morgen werde ich mich endgültig entscheiden.")
            ]
        }
    }

    static func grammarTopics(for level: GermanLevel) -> [GrammarTopic] {
        switch level {
        case .a1:
            return [
                GrammarTopic(id: "a1-verb-pos", level: .a1, title: "Verb Position (V2)", subtitle: "Main clause word order & questions", icon: "arrow.left.arrow.right"),
                GrammarTopic(id: "a1-articles", level: .a1, title: "der / die / das & ein", subtitle: "Gender & Nominative vs. Accusative", icon: "tag.fill"),
                GrammarTopic(id: "a1-present", level: .a1, title: "Präsens (Present Tense)", subtitle: "Regular & irregular verb endings", icon: "clock.fill"),
                GrammarTopic(id: "a1-modal", level: .a1, title: "Modal Verbs (können, möchten)", subtitle: "Polite requests & abilities", icon: "bubble.left.fill")
            ]
        case .a2:
            return [
                GrammarTopic(id: "a2-perfekt", level: .a2, title: "Perfekt (Past Tense)", subtitle: "haben / sein + Partizip II in daily speech", icon: "clock.arrow.circlepath"),
                GrammarTopic(id: "a2-nebensatz", level: .a2, title: "Nebensätze (weil, dass, wenn)", subtitle: "Subordinate clauses & verb at the end", icon: "link"),
                GrammarTopic(id: "a2-dativ", level: .a2, title: "Dativ vs. Akkusativ", subtitle: "Objects, pronouns & prepositions", icon: "arrow.triangle.branch"),
                GrammarTopic(id: "a2-trennbar", level: .a2, title: "Trennbare Verben", subtitle: "Separable verbs like einkaufen & anrufen", icon: "scissors"),
                GrammarTopic(id: "a2-wechsel", level: .a2, title: "Wechselpräpositionen", subtitle: "in, auf, an — Wohin (Akk) vs. Wo (Dat)", icon: "map.fill"),
                GrammarTopic(id: "a2-reflexiv", level: .a2, title: "Reflexive Verben", subtitle: "sich freuen, sich treffen, sich erinnern", icon: "person.2.fill")
            ]
        case .b1:
            return [
                GrammarTopic(id: "b1-praeteritum", level: .b1, title: "Präteritum & Plusquamperfekt", subtitle: "Narrative past & sequencing events", icon: "book.fill"),
                GrammarTopic(id: "b1-konjunktiv2", level: .b1, title: "Konjunktiv II (würde, hätte)", subtitle: "Polite requests, wishes & hypotheticals", icon: "sparkles"),
                GrammarTopic(id: "b1-passiv", level: .b1, title: "Passiv (werden + Partizip II)", subtitle: "Process passive in present & past", icon: "gearshape.2.fill"),
                GrammarTopic(id: "b1-relativ", level: .b1, title: "Relativsätze", subtitle: "Describing people & things precisely", icon: "quote.opening")
            ]
        case .b2:
            return [
                GrammarTopic(id: "b2-konnektoren", level: .b2, title: "Zweiteilige Konnektoren", subtitle: "sowohl...als auch, weder...noch, je...desto", icon: "point.topleft.down.curvedto.point.bottomright.up"),
                GrammarTopic(id: "b2-nominal", level: .b2, title: "Nominalisierung", subtitle: "Formal & professional German style", icon: "doc.text.fill"),
                GrammarTopic(id: "b2-passiv-ersatz", level: .b2, title: "Passiversatzformen", subtitle: "sich lassen, -bar, sein + zu + Infinitiv", icon: "slider.horizontal.3"),
                GrammarTopic(id: "b2-subjektiv", level: .b2, title: "Subjektive Modalverben", subtitle: "Expressing certainty & assumptions", icon: "brain.head.profile")
            ]
        }
    }
}
