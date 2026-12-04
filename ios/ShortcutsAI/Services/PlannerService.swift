import Foundation
import NaturalLanguage

/// Hybrid Planner:
/// 1. Direct Gemini 2.5 Flash (when user adds their Gemini API key in Settings — no backend required).
/// 2. Optional FastAPI + LangGraph Backend (when Backend HTTPS URL is configured for Gemini or Claude).
/// 3. Instant On-Device AI / NaturalLanguage engine (always-available offline fallback).
final class PlannerService: Sendable {
    static let shared = PlannerService()
    private init() {}

    private static let geminiSystemPrompt = """
    You are an iOS Shortcuts & Cross-App Action Planner.
    Convert the user's natural language request into a strict JSON object with this exact schema:
    {
      "intent_summary": "short human-readable summary",
      "shortcut_name": "Clean 2-4 word shortcut name (e.g. Turn Off Mode, Message Sami)",
      "trigger": {"type": "voice_phrase|button_double_press|action_button|back_tap|manual", "value": "string"},
      "steps": [
        {
          "action": "create_reminder|create_note|draft_message|open_app|open_camera_capture|set_volume|set_wifi|set_bluetooth|set_brightness|set_low_power_mode|set_do_not_disturb|custom_shortcut",
          "parameters": {"key": "value"},
          "ios_framework": "string",
          "requires_confirmation": true or false
        }
      ],
      "requires_confirmation": true or false,
      "privacy_notes": []
    }
    Rules:
    - Split multi-step requests into separate steps (e.g. volume zero + wifi off + bluetooth off = 3 steps: set_volume level="0", set_wifi state="off", set_bluetooth state="off").
    - For draft_message: parameters MUST have "recipient", "body", "channel" ("imessage" or "whatsapp"), requires_confirmation = true.
    - For open_app: parameters MUST have "app" (e.g. "whatsapp", "instagram", "youtube", "spotify", "maps", "calendar", "notes", "mail", "phone", "facetime", "settings", "shortcuts").
    - For create_reminder: parameters MUST have "title" and optional "due_in_minutes" (numeric string).
    - For create_note: parameters MUST have "body".
    - For set_volume / set_brightness: parameters MUST have "level" (0-100 string).
    - For set_wifi / set_bluetooth / set_low_power_mode / set_do_not_disturb: parameters MUST have "state" ("on" or "off").
    - For open_camera_capture: never covert/silent; add a privacy_note if user asked for silent/secret photo.
    - Return ONLY valid JSON, no markdown code fences.
    """

    func plan(
        prompt: String,
        mode: EngineMode,
        backendURL: String,
        geminiAPIKey: String = ""
    ) async -> ActionPlan {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ActionPlan(
                intentSummary: "Empty request",
                trigger: TriggerSpec(),
                steps: [],
                requiresConfirmation: false,
                privacyNotes: [],
                engineLabel: "On-Device"
            )
        }

        // 1. Direct Gemini 2.5 Flash if user entered a Gemini API key in Settings
        let cleanKey = geminiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if mode == .cloudGemini && !cleanKey.isEmpty {
            if let geminiPlan = await fetchDirectGeminiPlan(prompt: trimmed, apiKey: cleanKey) {
                var labeled = geminiPlan
                labeled.engineLabel = "Gemini 2.5 Flash"
                return labeled
            }
        }

        // 2. Optional FastAPI + LangGraph backend if URL is configured
        if mode != .onDeviceAI,
           let url = URL(string: backendURL.trimmingCharacters(in: .whitespacesAndNewlines))?
            .appendingPathComponent("agent/plan") {
            if let remotePlan = await fetchCloudPlan(prompt: trimmed, provider: mode.backendProviderParam, url: url) {
                var labeled = remotePlan
                labeled.engineLabel = mode.shortLabel
                return labeled
            }
        }

        // 3. Always-available On-Device AI / NaturalLanguage engine
        return planOnDevice(prompt: trimmed)
    }

    // MARK: - Friendly Conversational Chat (Multi-turn Gemini 2.5 Flash + Proactive Shortcut Suggestions)

    func chat(
        history: [ChatMessage],
        userMessage: String,
        userName: String,
        role: UserRole,
        mode: EngineMode,
        backendURL: String,
        geminiAPIKey: String
    ) async -> ChatAgentReply {
        let trimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanKey = geminiAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)

        if mode == .cloudGemini && !cleanKey.isEmpty {
            if let reply = await fetchConversationalGemini(
                history: history,
                userMessage: trimmed,
                userName: userName,
                role: role,
                apiKey: cleanKey
            ) {
                return reply
            }
        }

        // Friendly offline / fallback conversational handling
        let lower = trimmed.lowercased()
        let isGreeting = ["hi", "hello", "hey", "how are you", "good morning", "good evening", "thanks", "thank you"]
            .contains { lower == $0 || lower.hasPrefix("\($0) ") || lower.hasPrefix("\($0)!") }

        if isGreeting && trimmed.split(separator: " ").count <= 6 {
            let name = userName.isEmpty ? "" : " \(userName)"
            return ChatAgentReply(
                reply: "Hey\(name)! I'm doing great and ready to help. Tell me anything you'd like to get done, or ask me to automate a routine for you.",
                plan: nil,
                suggestedShortcut: nil
            )
        }

        let plan = await plan(prompt: trimmed, mode: mode, backendURL: backendURL, geminiAPIKey: geminiAPIKey)
        let suggestion: SuggestedShortcut? = plan.steps.isEmpty ? nil : SuggestedShortcut(
            name: String(trimmed.prefix(26)),
            prompt: trimmed,
            reason: "Run this workflow in 1 tap next time.",
            triggerType: plan.trigger.type
        )
        return ChatAgentReply(
            reply: "Got it — I've prepared \(plan.steps.count) \(plan.steps.count == 1 ? "step" : "steps") for you below.",
            plan: plan,
            suggestedShortcut: suggestion
        )
    }

    private func fetchConversationalGemini(
        history: [ChatMessage],
        userMessage: String,
        userName: String,
        role: UserRole,
        apiKey: String
    ) async -> ChatAgentReply? {
        guard let url = URL(
            string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)"
        ) else { return nil }

        let nameNote = userName.isEmpty ? "the user" : userName
        let systemPrompt = """
        You are Shortcuts AI — a warm, friendly, intelligent personal iOS assistant talking to \(nameNote) (role: \(role.rawValue)).
        Be natural, concise, helpful, and conversational — never robotic.

        Return ONLY a strict JSON object with this schema:
        {
          "reply": "Your friendly, natural response to the user (1-3 sentences).",
          "plan": null OR {
            "intent_summary": "short summary",
            "shortcut_name": "Clean 2-4 word shortcut name (e.g. Turn Off Mode, Quick Reminder)",
            "trigger": {"type": "voice_phrase|button_double_press|action_button|back_tap|manual", "value": "string"},
            "steps": [
              {
                "action": "create_reminder|create_note|draft_message|open_app|open_camera_capture|set_volume|set_wifi|set_bluetooth|set_brightness|set_low_power_mode|set_do_not_disturb|custom_shortcut",
                "parameters": {"key": "value"},
                "ios_framework": "string",
                "requires_confirmation": true or false
              }
            ],
            "requires_confirmation": true or false,
            "privacy_notes": []
          },
          "suggested_shortcut": null OR {
            "name": "Short clean title (2-4 words)",
            "prompt": "Clean natural-language command to recreate this shortcut",
            "reason": "One short friendly sentence explaining why this shortcut helps next time",
            "trigger_type": "voice_phrase|action_button|back_tap|manual"
          }
        }

        Rules:
        - If the user is just chatting, greeting, or asking a general question: set "plan": null. You may still optionally suggest a helpful shortcut if it fits the conversation naturally, otherwise set "suggested_shortcut": null.
        - If the user asks to DO something (message, remind, note, camera, volume/wifi/bluetooth/brightness/low power/do not disturb, or create a shortcut): populate "plan" with exact structured steps AND propose a smart, reusable "suggested_shortcut" for next time!
        - For system actions (set_volume/set_wifi/set_bluetooth/set_brightness/set_low_power_mode/set_do_not_disturb), split each into its own step and add a brief privacy_note explaining that tapping 'Open Apple Shortcuts' saves it for Siri & Back Tap.
        - Return ONLY valid JSON, no markdown fences.
        """

        var contents: [[String: Any]] = history.suffix(8).map { msg in
            [
                "role": msg.isUser ? "user" : "model",
                "parts": [["text": msg.text]]
            ]
        }
        contents.append([
            "role": "user",
            "parts": [["text": userMessage]]
        ])

        let payload: [String: Any] = [
            "system_instruction": ["parts": [["text": systemPrompt]]],
            "contents": contents,
            "generationConfig": [
                "temperature": 0.6,
                "responseMimeType": "application/json"
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 18
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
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
            var decoded = try JSONDecoder().decode(ChatAgentReply.self, from: jsonData)
            if decoded.plan != nil {
                decoded.plan?.engineLabel = "Gemini 2.5 Flash"
            }
            return decoded
        } catch {
            return nil
        }
    }

    // MARK: - Direct Gemini 2.5 Flash (AI Studio)

    private func fetchDirectGeminiPlan(prompt: String, apiKey: String) async -> ActionPlan? {
        guard let url = URL(
            string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)"
        ) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "system_instruction": ["parts": [["text": Self.geminiSystemPrompt]]],
            "contents": [["role": "user", "parts": [["text": prompt]]]],
            "generationConfig": [
                "temperature": 0.1,
                "responseMimeType": "application/json"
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
            return try JSONDecoder().decode(ActionPlan.self, from: jsonData)
        } catch {
            return nil
        }
    }

    // MARK: - Optional FastAPI Backend Client

    private func fetchCloudPlan(prompt: String, provider: String, url: URL) async -> ActionPlan? {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: String] = ["prompt": prompt, "provider": provider]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            return try JSONDecoder().decode(ActionPlan.self, from: data)
        } catch {
            return nil
        }
    }

    // MARK: - On-Device NLP Planner (NaturalLanguage + System Controls)

    func planOnDevice(prompt: String) -> ActionPlan {
        let lower = prompt.lowercased()
        let trigger = extractTrigger(from: lower)
        var steps: [ActionStep] = []
        var privacyNotes: [String] = []

        // 1. System controls (Volume, Wi-Fi, Bluetooth, Brightness, Low Power, Do Not Disturb)
        if lower.contains("volume") || lower.contains("volum") || lower.contains("mute") {
            let level = extractPercentage(from: lower, defaultOff: lower.contains("zero") || lower.contains("mute") || lower.contains("off") || lower.contains("0"))
            steps.append(
                ActionStep(
                    action: .setVolume,
                    parameters: ["level": String(level)],
                    iosFramework: "Apple Shortcuts (Set Volume)",
                    requiresConfirmation: false
                )
            )
        }

        if lower.contains("wi-fi") || lower.contains("wifi") {
            let state = (lower.contains("wifi on") || lower.contains("wi-fi on") || lower.contains("turn on wifi")) ? "on" : "off"
            steps.append(
                ActionStep(
                    action: .setWiFi,
                    parameters: ["state": state],
                    iosFramework: "Apple Shortcuts (Set Wi-Fi)",
                    requiresConfirmation: false
                )
            )
        }

        if lower.contains("bluetooth") || lower.contains("bloototh") {
            let state = (lower.contains("bluetooth on") || lower.contains("turn on bluetooth")) ? "on" : "off"
            steps.append(
                ActionStep(
                    action: .setBluetooth,
                    parameters: ["state": state],
                    iosFramework: "Apple Shortcuts (Set Bluetooth)",
                    requiresConfirmation: false
                )
            )
        }

        if lower.contains("brightness") {
            let level = extractPercentage(from: lower, defaultOff: lower.contains("zero") || lower.contains("low") || lower.contains("dim"))
            steps.append(
                ActionStep(
                    action: .setBrightness,
                    parameters: ["level": String(level)],
                    iosFramework: "Apple Shortcuts (Set Brightness)",
                    requiresConfirmation: false
                )
            )
        }

        if lower.contains("low power") || lower.contains("battery saver") {
            let state = lower.contains("off") ? "off" : "on"
            steps.append(
                ActionStep(
                    action: .setLowPowerMode,
                    parameters: ["state": state],
                    iosFramework: "Apple Shortcuts (Low Power Mode)",
                    requiresConfirmation: false
                )
            )
        }

        if lower.contains("do not disturb") || lower.contains("dnd") || lower.contains("focus mode") {
            let state = lower.contains("off") ? "off" : "on"
            steps.append(
                ActionStep(
                    action: .setDoNotDisturb,
                    parameters: ["state": state],
                    iosFramework: "Apple Shortcuts (Set Focus)",
                    requiresConfirmation: false
                )
            )
        }

        // 2. Open another app directly (e.g. "open whatsapp", "open maps", "open youtube")
        let knownApps = ["whatsapp", "instagram", "youtube", "spotify", "maps", "calendar", "mail", "facetime", "settings", "shortcuts"]
        if lower.contains("open ") || lower.contains("launch ") {
            if let matchedApp = knownApps.first(where: { lower.contains($0) }) {
                steps.append(
                    ActionStep(
                        action: .openApp,
                        parameters: ["app": matchedApp],
                        iosFramework: "URL Scheme",
                        requiresConfirmation: false
                    )
                )
            }
        }

        // 3. Message drafting
        let wantsMessage = lower.contains("message") || lower.contains("text ") || lower.contains("tell ") || (lower.contains("whatsapp") && !lower.hasPrefix("open whatsapp"))
        if wantsMessage {
            let recipient = extractPersonName(from: prompt) ?? extractRecipientRegex(from: prompt) ?? "Contact"
            let body = extractMessageBody(from: prompt, recipient: recipient)
            steps.append(
                ActionStep(
                    action: .draftMessage,
                    parameters: [
                        "recipient": recipient,
                        "body": body.isEmpty ? "Hi, I'll get back to you shortly." : body,
                        "channel": lower.contains("whatsapp") ? "whatsapp" : "imessage"
                    ],
                    iosFramework: lower.contains("whatsapp") ? "WhatsApp" : "MessageUI",
                    requiresConfirmation: true
                )
            )
        }

        // 3. Reminder creation
        if lower.contains("remind") || lower.contains("reminder") {
            let minutes = extractMinutes(from: lower)
            var params: [String: String] = ["title": cleanReminderTitle(from: prompt)]
            if let m = minutes {
                params["due_in_minutes"] = String(m)
            }
            steps.append(
                ActionStep(
                    action: .createReminder,
                    parameters: params,
                    iosFramework: "EventKit (EKReminder)",
                    requiresConfirmation: false
                )
            )
        }

        // 4. Notes creation
        if lower.contains("note") || lower.contains("write this") || lower.contains("jot down") {
            let body = extractNoteBody(from: prompt)
            steps.append(
                ActionStep(
                    action: .createNote,
                    parameters: ["body": body],
                    iosFramework: "In-App Notes + Share Sheet",
                    requiresConfirmation: false
                )
            )
        }

        // 5. Camera quick capture + App Store privacy guardrail
        if lower.contains("picture") || lower.contains("photo") || lower.contains("camera") || lower.contains("selfie") {
            if lower.contains("silent") || lower.contains("secret") || lower.contains("hidden") {
                privacyNotes.append(
                    "iOS privacy rules prohibit silent background camera capture. Converted to an explicit quick-capture camera sheet."
                )
            }
            steps.append(
                ActionStep(
                    action: .openCameraCapture,
                    parameters: ["mode": "quick_capture", "explicit_ui": "true"],
                    iosFramework: "AVFoundation / Camera",
                    requiresConfirmation: true
                )
            )
        }

        if steps.contains(where: { $0.action.isAppleShortcutsSystemAction }) {
            privacyNotes.append(
                "iOS requires Apple's Shortcuts app to change Wi-Fi, Bluetooth, or Volume. Tap 'Open Apple Shortcuts' to save it so Siri & Back Tap can run it."
            )
        }

        if steps.isEmpty {
            steps.append(
                ActionStep(
                    action: .customShortcut,
                    parameters: ["instruction": prompt],
                    iosFramework: "AppIntents",
                    requiresConfirmation: false
                )
            )
        }

        return ActionPlan(
            intentSummary: "\(steps.count) action(s) planned on-device for \(trigger.type.displayName)",
            trigger: trigger,
            steps: steps,
            requiresConfirmation: steps.contains { $0.requiresConfirmation },
            privacyNotes: privacyNotes,
            engineLabel: "On-Device AI"
        )
    }

    private func extractPercentage(from lower: String, defaultOff: Bool) -> Int {
        if defaultOff { return 0 }
        let pattern = #"(\d{1,3})\s*%?"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
           let range = Range(match.range(at: 1), in: lower),
           let value = Int(lower[range]) {
            return min(max(value, 0), 100)
        }
        return 50
    }

    private func extractTrigger(from lower: String) -> TriggerSpec {
        if lower.contains("two time") || lower.contains("double press") || lower.contains("double tap") {
            return TriggerSpec(type: .buttonDoublePress, value: "double_press")
        }
        if lower.contains("back tap") {
            return TriggerSpec(type: .backTap, value: "double_back_tap")
        }
        if lower.contains("action button") {
            return TriggerSpec(type: .actionButton, value: "action_button")
        }
        if let range = lower.range(of: #"(?:when i say|say)\s+(?:hey\s+)?(?:siri\s+)?['\"]?([a-z0-9 _-]{2,24})"#, options: .regularExpression) {
            let raw = String(lower[range])
                .replacingOccurrences(of: "when i say", with: "")
                .replacingOccurrences(of: "hey siri", with: "")
                .replacingOccurrences(of: "siri", with: "")
                .replacingOccurrences(of: "say", with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: " '\""))
            let phrase = raw.components(separatedBy: " ").prefix(2).joined(separator: " ")
            if !phrase.isEmpty {
                return TriggerSpec(type: .voicePhrase, value: phrase)
            }
        }
        return TriggerSpec(type: .manual, value: "")
    }

    private func extractPersonName(from prompt: String) -> String? {
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = prompt
        var found: String?
        tagger.enumerateTags(in: prompt.startIndex..<prompt.endIndex, unit: .word, scheme: .nameType, options: [.omitWhitespace, .omitPunctuation, .joinNames]) { tag, range in
            if tag == .personalName {
                found = String(prompt[range])
                return false
            }
            return true
        }
        return found
    }

    private func extractRecipientRegex(from prompt: String) -> String? {
        let pattern = #"(?:message|text|tell|whatsapp)\s+(?:to\s+)?([A-Za-z]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: prompt, range: NSRange(prompt.startIndex..., in: prompt)),
              let range = Range(match.range(at: 1), in: prompt) else { return nil }
        return String(prompt[range])
    }

    private func extractMessageBody(from prompt: String, recipient: String) -> String {
        if let idx = prompt.range(of: recipient, options: .caseInsensitive)?.upperBound {
            var tail = String(prompt[idx...]).trimmingCharacters(in: CharacterSet(charactersIn: " :,-"))
            for prefix in ["saying ", "say ", "that ", "ask him ", "ask her ", "to "] {
                if tail.lowercased().hasPrefix(prefix) {
                    tail = String(tail.dropFirst(prefix.count))
                }
            }
            if let cut = tail.range(of: #"\band\s+(?:remind|save|write|add)\b"#, options: [.regularExpression, .caseInsensitive]) {
                tail = String(tail[..<cut.lowerBound])
            }
            return tail.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return prompt
    }

    private func extractMinutes(from lower: String) -> Int? {
        let pattern = #"(\d+)\s*(?:min|mins|minute|minutes|m\b)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
              let range = Range(match.range(at: 1), in: lower) else { return nil }
        return Int(lower[range])
    }

    private func cleanReminderTitle(from prompt: String) -> String {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Shortcuts AI Reminder" : trimmed
    }

    private func extractNoteBody(from prompt: String) -> String {
        let pattern = #"(?:notes?|write this(?:\s+in\s+my\s+notes)?)\s*[:\-]?\s*(.+)"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: prompt, range: NSRange(prompt.startIndex..., in: prompt)),
           let range = Range(match.range(at: 1), in: prompt) {
            return String(prompt[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return prompt.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
