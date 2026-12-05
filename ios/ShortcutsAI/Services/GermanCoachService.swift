import Foundation

/// Gemini 2.5 Flash German Language Coach Engine.
/// Powers natural German chat, tap-to-inspect word definitions, daily intensive lessons
/// weaving in your saved vocabulary, grammar lessons, written exams, and listening tests.
final class GermanCoachService: Sendable {
    static let shared = GermanCoachService()
    private init() {}

    // MARK: - 1. Conversational German Coach Chat

    func chat(
        history: [GermanChatMessage],
        userMessage: String,
        userName: String,
        targetLevel: GermanLevel,
        vocabulary: [VocabWord],
        notes: [PersonalNote],
        apiKey: String
    ) async -> CoachReplyPayload {
        let vocabSample = vocabulary.prefix(20).map { "\($0.displayGerman) (\($0.english))" }.joined(separator: ", ")
        let notesSample = notes.prefix(10).map { "[\($0.title)]: \($0.body.prefix(120))" }.joined(separator: " | ")
        let nameNote = userName.isEmpty ? "the learner" : userName

        let system = """
        You are \(nameNote)'s friendly, human-like personal German coach.
        Level: \(targetLevel.badgeText) — speak strictly at \(targetLevel.rawValue) German difficulty.
        CRITICAL RULES:
        1. CORRECTION FIRST: If the user writes or speaks German with ANY grammar, word-order, article, or verb mistake, START `german_reply` with a brief, natural spoken correction first (e.g. "Fast! Man sagt besser: „[correct German sentence]“. ") and THEN immediately give your short 1-sentence answer/follow-up! Also put a concise 1-line explanation in `correction_tip`.
        2. SHORT & HUMAN: Keep `german_reply` super concise like real spoken conversation (1-2 short sentences total). Naturally weave in words from the user's saved vocabulary when it fits.

        User's Saved Vocabulary: [\(vocabSample)]
        User's Personal Notes: [\(notesSample)]

        TOOLS: You can READ, ADD, EDIT, or DELETE the user's Vocabulary and Personal Notes whenever they ask!
        If the user asks to add/edit/delete a word in vocabulary or create/edit/delete a note, include one or more objects in `tool_actions`. Otherwise set `tool_actions` to [].

        Return ONLY a strict JSON object:
        {
          "german_reply": "Short 1-2 sentence reply in \(targetLevel.rawValue) German (correcting their sentence FIRST if they made a mistake, then answering).",
          "english_translation": "Short English translation.",
          "correction_tip": null OR "Very brief 1-line English explanation of the correction.",
          "corrected_sentence": null OR "The clean corrected German version of what the user meant to say (ONLY if they made a German mistake).",
          "tool_actions": [
            {
              "type": "add_vocab|edit_vocab|delete_vocab|create_note|edit_note|delete_note",
              "german": "base German word (for vocab actions)",
              "article": "der|die|das|empty",
              "english": "English meaning",
              "part_of_speech": "Noun|Verb|Adjective|Phrase",
              "pronunciation": "phonetic guide",
              "present_example": "Präsens sentence",
              "past_example": "Perfekt sentence",
              "future_example": "Futur I sentence",
              "note_title": "title of note (for note actions)",
              "note_body": "full text content of note (for create_note/edit_note)"
            }
          ]
        }
        Return ONLY valid JSON with no markdown fences.
        """

        var contents: [[String: Any]] = history.suffix(8).map { msg in
            [
                "role": msg.isUser ? "user" : "model",
                "parts": [["text": msg.germanText]]
            ]
        }
        contents.append(["role": "user", "parts": [["text": userMessage]]])

        if let decoded: CoachReplyPayload = await callGemini(system: system, contents: contents, temperature: 0.55, apiKey: apiKey) {
            return decoded
        }

        let keyMissing = apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return CoachReplyPayload(
            germanReply: "Hallo \(userName.isEmpty ? "" : userName)! Wie geht's dir heute?",
            englishTranslation: keyMissing
                ? "Add your Gemini API key in Settings (⚙️) to chat with your AI German coach."
                : "Hi! How are you today?",
            correctionTip: keyMissing ? "Open Settings (⚙️) and paste your Gemini API key." : nil,
            correctedSentence: nil,
            toolActions: []
        )
    }

    // MARK: - 1c. Extract Vocabulary Words From a Personal Note

    private struct ExtractedVocabWrapper: Codable {
        var words: [VocabWord]
    }

    func extractVocabFromNote(
        text: String,
        targetLevel: GermanLevel,
        existingVocab: [VocabWord],
        apiKey: String
    ) async -> [VocabWord] {
        let existing = existingVocab.prefix(30).map(\.german).joined(separator: ", ")
        let system = """
        Extract up to 5 useful \(targetLevel.rawValue) German vocabulary words or phrases from the user's note that are NOT already in [\(existing)].
        Return ONLY a strict JSON object:
        {
          "words": [
            {
              "german": "base word (without article)",
              "article": "der | die | das | empty string",
              "english": "English meaning",
              "part_of_speech": "Noun | Verb | Adjective | Phrase",
              "pronunciation": "Simple phonetic guide",
              "present_example": "Short Präsens example",
              "past_example": "Short Perfekt example",
              "future_example": "Short Futur I example"
            }
          ]
        }
        Return ONLY valid JSON.
        """
        let contents: [[String: Any]] = [["role": "user", "parts": [["text": text]]]]
        if let wrapped: ExtractedVocabWrapper = await callGemini(system: system, contents: contents, temperature: 0.3, apiKey: apiKey) {
            return wrapped.words
        }
        return []
    }

    // MARK: - 1d. Daily Writing Task (Goethe/telc style) & Sentence Drill

    func generateWritingTask(
        targetLevel: GermanLevel,
        vocabulary: [VocabWord],
        apiKey: String
    ) async -> WritingTask {
        let vocabSample = vocabulary.prefix(10).map(\.displayGerman).joined(separator: ", ")
        let system = """
        Create one realistic Goethe/telc-style \(targetLevel.rawValue) German daily writing prompt (short email, message, or journal entry).
        Optionally encourage using words like [\(vocabSample)].
        Return ONLY a strict JSON object:
        {
          "title": "Short English/German title (e.g. Nachricht an einen Freund)",
          "scenario": "1-2 clear sentences describing the situation in simple German + English hint.",
          "bullet_points": ["Point 1 to include", "Point 2 to include", "Point 3 to include"],
          "target_word_count": 45
        }
        Return ONLY valid JSON.
        """
        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Generate a \(targetLevel.rawValue) daily writing prompt."]]]]
        if let task: WritingTask = await callGemini(system: system, contents: contents, temperature: 0.7, apiKey: apiKey) {
            return task
        }
        return WritingTask(
            title: "Nachricht an einen Freund",
            scenario: "Du möchtest am Samstag einen Freund treffen. Schreib ihm eine kurze Nachricht auf Deutsch.",
            bulletPoints: ["Sag, wann und wo ihr euch treffen könnt.", "Schlag eine Aktivität vor (z. B. Kaffee trinken).", "Frag, ob er Zeit hat."],
            targetWordCount: 40
        )
    }

    func gradeWriting(
        task: WritingTask,
        userText: String,
        targetLevel: GermanLevel,
        apiKey: String
    ) async -> WritingGradeResult {
        let system = """
        You are an encouraging Goethe/telc \(targetLevel.rawValue) German writing examiner.
        Evaluate the student's text against the task and give clear sentence-by-sentence corrections.
        Return ONLY a strict JSON object:
        {
          "score_percent": 0 to 100 integer,
          "cefr_estimate": "A1 | A2 | B1 | B2",
          "summary": "1-2 short encouraging sentences on strengths & main focus.",
          "corrected_text": "The full natural \(targetLevel.rawValue) corrected German version.",
          "corrections": [
            {"original": "mistaken phrase/sentence", "corrected": "natural German correction", "reason": "short 1-line explanation"}
          ]
        }
        Return ONLY valid JSON.
        """
        let prompt = "Task: \(task.title) — \(task.scenario)\nBullet points: \(task.bulletPoints.joined(separator: "; "))\n\nStudent's German text:\n\(userText)"
        let contents: [[String: Any]] = [["role": "user", "parts": [["text": prompt]]]]
        if let result: WritingGradeResult = await callGemini(system: system, contents: contents, temperature: 0.25, apiKey: apiKey) {
            return result
        }
        return WritingGradeResult(
            scorePercent: 0,
            cefrEstimate: targetLevel.rawValue,
            summary: "Add your Gemini API key in Settings (⚙️) to get CEFR grading and sentence-by-sentence German corrections.",
            correctedText: userText,
            corrections: []
        )
    }

    func checkSentenceDrill(
        targetWords: [String],
        tense: String,
        userSentence: String,
        targetLevel: GermanLevel,
        apiKey: String
    ) async -> SentenceDrillResult {
        let system = """
        You are a concise \(targetLevel.rawValue) German tutor checking a 1-sentence vocabulary drill.
        Required words: \(targetWords.joined(separator: ", ")). Required tense: \(tense).
        Return ONLY a strict JSON object:
        {
          "is_correct": true or false,
          "corrected_sentence": "Best natural \(targetLevel.rawValue) German sentence using the required words & tense",
          "feedback": "1 short encouraging sentence explaining what was great or what to fix."
        }
        Return ONLY valid JSON.
        """
        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Student sentence: \(userSentence)"]]]]
        if let res: SentenceDrillResult = await callGemini(system: system, contents: contents, temperature: 0.2, apiKey: apiKey) {
            return res
        }
        return SentenceDrillResult(
            isCorrect: false,
            correctedSentence: userSentence,
            feedback: "Add your Gemini API key in Settings (⚙️) to check your sentence."
        )
    }

    // MARK: - 1b. Personal Note AI Assistant (Check, Correct, Write, Expand)

    func assistWithNote(
        title: String,
        body: String,
        instruction: String,
        targetLevel: GermanLevel,
        vocabulary: [VocabWord],
        apiKey: String
    ) async -> NoteAssistResult {
        let vocabSample = vocabulary.prefix(15).map(\.displayGerman).joined(separator: ", ")
        let system = """
        You are a concise German writing & study assistant helping a \(targetLevel.badgeText) learner edit their personal German note.
        Learner's saved vocabulary: [\(vocabSample)].
        Apply the user's instruction to the note (e.g., correct German mistakes, rewrite cleanly at \(targetLevel.rawValue) level, write new text, or add examples).

        Return ONLY a strict JSON object:
        {
          "revised_title": "Improved or kept note title",
          "revised_body": "The full updated note text ready to save",
          "feedback": "1-2 short sentences explaining what you checked, fixed, or added."
        }
        Return ONLY valid JSON.
        """

        let userText = "Note Title: \(title)\nCurrent Note:\n\(body)\n\nInstruction: \(instruction)"
        let contents: [[String: Any]] = [["role": "user", "parts": [["text": userText]]]]

        if let res: NoteAssistResult = await callGemini(system: system, contents: contents, temperature: 0.4, apiKey: apiKey) {
            return res
        }

        return NoteAssistResult(
            revisedTitle: title,
            revisedBody: body,
            feedback: "Add your Gemini API key in Settings (⚙️) to let the AI check or write inside your notes."
        )
    }

    // MARK: - 2. Tap / Hold Word Inspector

    func lookupWord(
        word: String,
        contextSentence: String,
        targetLevel: GermanLevel,
        existingVocab: [VocabWord],
        apiKey: String
    ) async -> VocabWord {
        let cleanWord = word.trimmingCharacters(in: CharacterSet.punctuationCharacters.union(.whitespacesAndNewlines))
        let vocabSample = existingVocab.prefix(10).map(\.displayGerman).joined(separator: ", ")

        let system = """
        You are a precise German dictionary & tutor for a \(targetLevel.badgeText) learner.
        Analyze the German word "\(cleanWord)" (from context: "\(contextSentence)").
        Try to reuse words from the learner's existing vocabulary [\(vocabSample)] in the example sentences when natural.

        Return ONLY a strict JSON object:
        {
          "german": "Base form (infinitive for verbs, singular noun without article)",
          "article": "der | die | das | empty string if not a noun",
          "english": "Clear English meaning",
          "part_of_speech": "Noun | Verb | Adjective | Adverb | Phrase",
          "pronunciation": "Simple phonetic guide for English speakers (e.g. fehr-SHTEH-en)",
          "present_example": "Natural \(targetLevel.rawValue) German sentence in Präsens (Present tense)",
          "past_example": "Natural \(targetLevel.rawValue) German sentence in Perfekt (Past tense)",
          "future_example": "Natural \(targetLevel.rawValue) German sentence in Futur I (Future tense)"
        }
        Return ONLY valid JSON.
        """

        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Explain: \(cleanWord)"]]]]
        if let decoded: VocabWord = await callGemini(system: system, contents: contents, temperature: 0.2, apiKey: apiKey) {
            return decoded
        }

        return VocabWord(
            german: cleanWord,
            article: "",
            english: "Add your Gemini API key in Settings (⚙️) for instant AI meanings & tense examples.",
            partOfSpeech: "Word",
            pronunciation: cleanWord,
            presentExample: contextSentence,
            pastExample: "",
            futureExample: ""
        )
    }

    // MARK: - 3. Daily Intensive Lesson (5 New Words + Existing Vocab in Past/Present/Future)

    func generateDailyLesson(
        targetLevel: GermanLevel,
        pace: StudyPace,
        existingVocab: [VocabWord],
        apiKey: String
    ) async -> DailyLesson {
        let vocabList = existingVocab.prefix(15).map(\.displayGerman).joined(separator: ", ")
        let todayKey = Self.todayDateKey()

        let system = """
        You are an intensive German course designer creating today's lesson for a \(targetLevel.badgeText) learner (\(pace.rawValue)).
        Learner's existing vocabulary: [\(vocabList)].

        Choose 5 NEW, high-utility \(targetLevel.rawValue) German words (NOT already in the existing vocabulary list).
        For EACH new word, write Present (Präsens), Past (Perfekt), and Future (Futur I) example sentences that naturally weave in words from the learner's existing vocabulary whenever possible.

        Return ONLY a strict JSON object:
        {
          "date_key": "\(todayKey)",
          "title": "Short engaging lesson title (e.g. Alltag & Termine — Day Focus)",
          "focus_summary": "1-sentence summary of what the learner will master today.",
          "words": [
            {
              "german": "base word (without article)",
              "article": "der | die | das | empty string",
              "english": "English meaning",
              "part_of_speech": "Noun | Verb | Adjective | Phrase",
              "pronunciation": "Simple phonetic guide",
              "present_example": "German sentence in Präsens",
              "past_example": "German sentence in Perfekt",
              "future_example": "German sentence in Futur I"
            }
          ],
          "practice_prompt": "A friendly German starter prompt the user can send to the Coach to practice today's 5 words."
        }
        Return ONLY valid JSON.
        """

        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Generate today's \(targetLevel.rawValue) intensive lesson."]]]]
        if var lesson: DailyLesson = await callGemini(system: system, contents: contents, temperature: 0.7, apiKey: apiKey) {
            lesson.dateKey = todayKey
            return lesson
        }

        return DailyLesson(
            dateKey: todayKey,
            title: "\(targetLevel.rawValue) Daily Starter Lesson",
            focusSummary: "Core everyday \(targetLevel.rawValue) vocabulary with Present, Past (Perfekt), and Future sentences.",
            words: GermanCurriculum.starterVocabulary(for: targetLevel),
            practicePrompt: "Lass uns die neuen Wörter von heute im Präsens und Perfekt üben!"
        )
    }

    // MARK: - 4. Grammar Topic Lesson

    func explainGrammar(
        topic: GrammarTopic,
        existingVocab: [VocabWord],
        apiKey: String
    ) async -> GrammarLessonDetail {
        let vocabList = existingVocab.prefix(12).map(\.displayGerman).joined(separator: ", ")

        let system = """
        You are a clear, practical German grammar teacher for a \(topic.level.badgeText) student.
        Teach the topic: "\(topic.title) — \(topic.subtitle)".
        Reuse the student's saved vocabulary [\(vocabList)] in examples when natural.

        Return ONLY a strict JSON object:
        {
          "title": "\(topic.title)",
          "explanation": "Clear, concise English explanation (2-3 sentences).",
          "key_rules": ["Rule 1", "Rule 2", "Rule 3"],
          "examples": [
            {"german": "German example sentence", "english": "English translation", "note": "Short grammar highlight"}
          ],
          "coach_prompt": "A prompt the student can send to the Coach to practice \(topic.title) interactively."
        }
        Include 4 diverse examples. Return ONLY valid JSON.
        """

        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Teach \(topic.title) for \(topic.level.rawValue)."]]]]
        if let detail: GrammarLessonDetail = await callGemini(system: system, contents: contents, temperature: 0.4, apiKey: apiKey) {
            return detail
        }

        return GrammarLessonDetail(
            title: topic.title,
            explanation: "Add your Gemini API key in Settings (⚙️) to generate interactive grammar lessons tailored to your saved vocabulary.",
            keyRules: ["Focus on verb position and tense agreement.", "Practice aloud with the Coach."],
            examples: [
                GrammarExample(german: "Ich habe heute viel Deutsch gelernt.", english: "I learned a lot of German today.", note: "Perfekt: haben + Partizip II")
            ],
            coachPrompt: "Kannst du mit mir \(topic.title) üben?"
        )
    }

    // MARK: - 5. Written Test Generation & Grading

    func generateWrittenTest(
        targetLevel: GermanLevel,
        vocabulary: [VocabWord],
        apiKey: String
    ) async -> WrittenTest {
        let vocabList = vocabulary.prefix(12).map(\.displayGerman).joined(separator: ", ")

        let system = """
        Create a short, authentic \(targetLevel.rawValue) German Written Test (4 questions) for a \(targetLevel.badgeText) student.
        Incorporate words from their vocabulary [\(vocabList)] when helpful.
        Mix: 1 fill-in-the-blank, 1 rewrite into Perfekt (past tense), 1 English-to-German translation, 1 short 2-sentence answer.

        Return ONLY a strict JSON object:
        {
          "title": "\(targetLevel.rawValue) Written Practice Test",
          "questions": [
            {"id": 1, "instruction": "Clear English task instruction", "prompt_german": "German sentence or prompt", "hint": "Short helpful hint"}
          ]
        }
        Return ONLY valid JSON.
        """

        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Generate a 4-question \(targetLevel.rawValue) written test."]]]]
        if let test: WrittenTest = await callGemini(system: system, contents: contents, temperature: 0.6, apiKey: apiKey) {
            return test
        }

        return WrittenTest(
            title: "\(targetLevel.rawValue) Written Practice",
            questions: [
                WrittenTestQuestion(id: 1, instruction: "Rewrite in Perfekt (Past Tense):", promptGerman: "Ich kaufe im Supermarkt ein.", hint: "Use 'haben' + eingekauft"),
                WrittenTestQuestion(id: 2, instruction: "Translate into German:", promptGerman: "I have an appointment tomorrow.", hint: "der Termin")
            ]
        )
    }

    func gradeWrittenTest(
        test: WrittenTest,
        answers: [Int: String],
        targetLevel: GermanLevel,
        apiKey: String
    ) async -> TestGradeResult {
        let qaText = test.questions.map { q in
            "Q\(q.id) (\(q.instruction) | \(q.promptGerman)) -> Student Answer: \"\(answers[q.id] ?? "")\""
        }.joined(separator: "\n")

        let system = """
        You are an encouraging \(targetLevel.rawValue) German examiner grading a student's written test.
        Grade fairly for \(targetLevel.rawValue) level.

        Return ONLY a strict JSON object:
        {
          "score_percent": 0 to 100 integer,
          "summary": "1-2 encouraging sentences summarizing strengths and what to review.",
          "items": [
            {"id": 1, "is_correct": true or false, "correction": "Model correct German answer", "explanation": "Short clear explanation"}
          ]
        }
        Return ONLY valid JSON.
        """

        let contents: [[String: Any]] = [["role": "user", "parts": [["text": qaText]]]]
        if let grade: TestGradeResult = await callGemini(system: system, contents: contents, temperature: 0.2, apiKey: apiKey) {
            return grade
        }

        return TestGradeResult(
            scorePercent: 0,
            summary: "Add your Gemini API key in Settings (⚙️) to get AI grading and exact German corrections.",
            items: []
        )
    }

    // MARK: - 6. Listening Test Generation (Spoken via de-DE AVSpeechSynthesizer)

    func generateListeningTest(
        targetLevel: GermanLevel,
        vocabulary: [VocabWord],
        apiKey: String
    ) async -> ListeningTest {
        let vocabList = vocabulary.prefix(12).map(\.displayGerman).joined(separator: ", ")

        let system = """
        Create an authentic \(targetLevel.rawValue) German Listening Comprehension Test (Hörverstehen) for a \(targetLevel.badgeText) student.
        Write a natural 4-6 sentence German audio script (e.g., voicemail, train announcement, or daily plan) weaving in words from [\(vocabList)] when natural.
        Then write 3 multiple-choice comprehension questions (each with 3 options and `correct_index` 0, 1, or 2).

        Return ONLY a strict JSON object:
        {
          "title": "Short title (e.g. Hörverstehen: Ein Tag in der Stadt)",
          "audio_script_german": "Clear natural German passage (4-6 sentences).",
          "english_summary": "English translation of the script (shown only after the user submits).",
          "questions": [
            {"id": 1, "question": "Clear question in English or simple German", "options": ["Option A", "Option B", "Option C"], "correct_index": 0}
          ]
        }
        Return ONLY valid JSON.
        """

        let contents: [[String: Any]] = [["role": "user", "parts": [["text": "Generate a \(targetLevel.rawValue) listening comprehension test."]]]]
        if let test: ListeningTest = await callGemini(system: system, contents: contents, temperature: 0.7, apiKey: apiKey) {
            return test
        }

        return ListeningTest(
            title: "Hörverstehen: Mein Termin",
            audioScriptGerman: "Hallo! Ich bin heute leider etwas spät. Ich habe um zehn Uhr einen Termin beim Arzt. Danach kaufe ich noch Brot und Obst im Supermarkt ein. Am Abend rufe ich dich an!",
            englishSummary: "Hello! Unfortunately I am a bit late today. I have a doctor's appointment at 10 o'clock. Afterward I'll buy bread and fruit at the supermarket. In the evening I'll call you!",
            questions: [
                ListeningQuestion(id: 1, question: "When is the doctor's appointment?", options: ["At 9:00", "At 10:00", "At 12:00"], correctIndex: 1),
                ListeningQuestion(id: 2, question: "What will the speaker do after the appointment?", options: ["Go shopping", "Go to work", "Take the train"], correctIndex: 0),
                ListeningQuestion(id: 3, question: "When will the speaker call?", options: ["In the morning", "At noon", "In the evening"], correctIndex: 2)
            ]
        )
    }

    // MARK: - Core Gemini 2.5 Flash Request Helper

    private func callGemini<T: Decodable>(
        system: String,
        contents: [[String: Any]],
        temperature: Double,
        apiKey: String
    ) async -> T? {
        let cleanKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanKey.isEmpty,
              let url = URL(
                  string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(cleanKey)"
              ) else {
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 22
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "system_instruction": ["parts": [["text": system]]],
            "contents": contents,
            "generationConfig": [
                "temperature": temperature,
                "responseMimeType": "application/json",
                "thinkingConfig": ["thinkingBudget": 0]
            ]
        ]

        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let candidates = root["candidates"] as? [[String: Any]],
                  let content = candidates.first?["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let rawText = parts.first?["text"] as? String else {
                return nil
            }

            let cleaned = rawText
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard let jsonData = cleaned.data(using: .utf8) else { return nil }
            return try JSONDecoder().decode(T.self, from: jsonData)
        } catch {
            return nil
        }
    }

    static func todayDateKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
}
