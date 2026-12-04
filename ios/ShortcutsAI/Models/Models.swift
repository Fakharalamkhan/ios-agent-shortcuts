import Foundation

enum UserRole: String, CaseIterable, Codable, Identifiable {
    case student = "Student"
    case worker = "Worker"
    case freelancer = "Freelancer"
    case other = "Other"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .student: return "graduationcap.fill"
        case .worker: return "briefcase.fill"
        case .freelancer: return "laptopcomputer"
        case .other: return "sparkles"
        }
    }

    var tagline: String {
        switch self {
        case .student: return "Classes, lecture notes & study reminders"
        case .worker: return "Meetings, quick replies & follow-ups"
        case .freelancer: return "Client pings, invoices & work logs"
        case .other: return "Everyday reminders, notes & messages"
        }
    }

    var accentHex: UInt {
        switch self {
        case .student: return 0x8F7BFF
        case .worker: return 0xFFB86C
        case .freelancer: return 0x64D2FF
        case .other: return 0xFF8FB1
        }
    }
}

enum EngineMode: String, CaseIterable, Codable, Identifiable {
    case onDeviceAI = "On-Device AI"
    case cloudGemini = "Gemini Cloud"
    case cloudClaude = "Claude Cloud"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .onDeviceAI: return "On-Device AI"
        case .cloudGemini: return "Gemini · Cloud"
        case .cloudClaude: return "Claude · Cloud"
        }
    }

    var backendProviderParam: String {
        switch self {
        case .onDeviceAI: return "rules"
        case .cloudGemini: return "gemini"
        case .cloudClaude: return "claude"
        }
    }
}

enum TriggerType: String, CaseIterable, Codable, Identifiable {
    case voicePhrase = "voice_phrase"
    case actionButton = "action_button"
    case backTap = "back_tap"
    case buttonDoublePress = "button_double_press"
    case manual = "manual"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .voicePhrase: return "Siri Phrase"
        case .actionButton: return "Action Button"
        case .backTap: return "Back Tap ×2"
        case .buttonDoublePress: return "Double Tap"
        case .manual: return "1-Tap"
        }
    }

    var symbol: String {
        switch self {
        case .voicePhrase: return "mic.fill"
        case .actionButton: return "button.horizontal.top.press.fill"
        case .backTap: return "hand.tap.fill"
        case .buttonDoublePress: return "hand.point.up.left.fill"
        case .manual: return "bolt.fill"
        }
    }
}

enum ActionType: String, Codable, CaseIterable {
    case createReminder = "create_reminder"
    case createNote = "create_note"
    case draftMessage = "draft_message"
    case openApp = "open_app"
    case openCameraCapture = "open_camera_capture"
    case setVolume = "set_volume"
    case setWiFi = "set_wifi"
    case setBluetooth = "set_bluetooth"
    case setBrightness = "set_brightness"
    case setLowPowerMode = "set_low_power_mode"
    case setDoNotDisturb = "set_do_not_disturb"
    case customShortcut = "custom_shortcut"

    var isAppleShortcutsSystemAction: Bool {
        switch self {
        case .setVolume, .setWiFi, .setBluetooth, .setBrightness, .setLowPowerMode, .setDoNotDisturb:
            return true
        default:
            return false
        }
    }

    var displayTitle: String {
        switch self {
        case .createReminder: return "Apple Reminder"
        case .createNote: return "Quick Note"
        case .draftMessage: return "Draft Message"
        case .openApp: return "Open App"
        case .openCameraCapture: return "Quick Camera"
        case .setVolume: return "Set Volume"
        case .setWiFi: return "Set Wi-Fi"
        case .setBluetooth: return "Set Bluetooth"
        case .setBrightness: return "Set Brightness"
        case .setLowPowerMode: return "Low Power Mode"
        case .setDoNotDisturb: return "Do Not Disturb"
        case .customShortcut: return "Custom Workflow"
        }
    }

    var symbol: String {
        switch self {
        case .createReminder: return "bell.badge.fill"
        case .createNote: return "note.text"
        case .draftMessage: return "message.fill"
        case .openApp: return "arrow.up.forward.app.fill"
        case .openCameraCapture: return "camera.fill"
        case .setVolume: return "speaker.wave.2.fill"
        case .setWiFi: return "wifi"
        case .setBluetooth: return "dot.radiowaves.left.and.right"
        case .setBrightness: return "sun.max.fill"
        case .setLowPowerMode: return "battery.25percent"
        case .setDoNotDisturb: return "moon.fill"
        case .customShortcut: return "wand.and.stars"
        }
    }
}

struct TriggerSpec: Codable, Equatable {
    var type: TriggerType = .manual
    var value: String = ""
}

struct ActionStep: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var action: ActionType
    var parameters: [String: String]
    var iosFramework: String
    var requiresConfirmation: Bool

    enum CodingKeys: String, CodingKey {
        case action, parameters
        case iosFramework = "ios_framework"
        case requiresConfirmation = "requires_confirmation"
    }

    init(
        id: UUID = UUID(),
        action: ActionType,
        parameters: [String: String] = [:],
        iosFramework: String,
        requiresConfirmation: Bool = false
    ) {
        self.id = id
        self.action = action
        self.parameters = parameters
        self.iosFramework = iosFramework
        self.requiresConfirmation = requiresConfirmation
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.action = try container.decode(ActionType.self, forKey: .action)
        self.iosFramework = try container.decodeIfPresent(String.self, forKey: .iosFramework) ?? "AppIntents"
        self.requiresConfirmation = try container.decodeIfPresent(Bool.self, forKey: .requiresConfirmation) ?? false

        // Decode heterogeneous JSON parameters safely into Strings
        if let rawDict = try? container.decode([String: AnyCodableValue].self, forKey: .parameters) {
            self.parameters = rawDict.mapValues { $0.stringValue }
        } else {
            self.parameters = [:]
        }
    }
}

enum AnyCodableValue: Codable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case null

    var stringValue: String {
        switch self {
        case .string(let s): return s
        case .int(let i): return String(i)
        case .double(let d): return String(d)
        case .bool(let b): return b ? "true" : "false"
        case .null: return ""
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { self = .string(s) }
        else if let i = try? c.decode(Int.self) { self = .int(i) }
        else if let d = try? c.decode(Double.self) { self = .double(d) }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else { self = .null }
    }
}

struct ActionPlan: Codable, Equatable {
    var intentSummary: String
    var shortcutName: String?
    var trigger: TriggerSpec
    var steps: [ActionStep]
    var requiresConfirmation: Bool
    var privacyNotes: [String]
    var engineLabel: String?

    enum CodingKeys: String, CodingKey {
        case intentSummary = "intent_summary"
        case shortcutName = "shortcut_name"
        case trigger, steps
        case requiresConfirmation = "requires_confirmation"
        case privacyNotes = "privacy_notes"
        case engineLabel = "engine_label"
    }
}

struct SavedNote: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var body: String
    var createdAt: Date = Date()
}

struct ReminderItem: Identifiable, Equatable {
    let id: String
    let title: String
    let dueDate: Date?
    let isCompleted: Bool
}

struct SavedShortcut: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var prompt: String
    var trigger: TriggerSpec
    var plan: ActionPlan
    var symbol: String
    var createdAt: Date = Date()
}

struct RecentAction: Identifiable, Equatable {
    let id: UUID = UUID()
    let title: String
    let subtitle: String
    let category: ActionType
    let timestamp: Date = Date()
}

struct SuggestedShortcut: Codable, Equatable {
    var name: String
    var prompt: String
    var reason: String
    var triggerType: TriggerType = .manual

    enum CodingKeys: String, CodingKey {
        case name, prompt, reason
        case triggerType = "trigger_type"
    }

    init(name: String, prompt: String, reason: String, triggerType: TriggerType = .manual) {
        self.name = name
        self.prompt = prompt
        self.reason = reason
        self.triggerType = triggerType
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try c.decode(String.self, forKey: .name)
        self.prompt = try c.decode(String.self, forKey: .prompt)
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason) ?? ""
        self.triggerType = (try? c.decode(TriggerType.self, forKey: .triggerType)) ?? .manual
    }
}

struct ChatAgentReply: Codable {
    var reply: String
    var plan: ActionPlan?
    var suggestedShortcut: SuggestedShortcut?

    enum CodingKeys: String, CodingKey {
        case reply, plan
        case suggestedShortcut = "suggested_shortcut"
    }
}

struct ChatMessage: Identifiable, Equatable {
    let id: UUID = UUID()
    let isUser: Bool
    let text: String
    var originalPrompt: String?
    var plan: ActionPlan?
    var suggestedShortcut: SuggestedShortcut?
    var suggestionSaved: Bool = false
    var planSaved: Bool = false
    var executedStatus: String?
    let timestamp: Date = Date()
}

enum StarterShortcutsFactory {
    static func starters(for role: UserRole) -> [SavedShortcut] {
        switch role {
        case .student:
            return [
                makeShortcut(
                    name: "Class in 10 min",
                    prompt: "Remind me in 10 minutes that class is starting",
                    trigger: TriggerSpec(type: .actionButton, value: "action_button"),
                    step: ActionStep(action: .createReminder, parameters: ["title": "Class starts in 10 min", "due_in_minutes": "10"], iosFramework: "EventKit (EKReminder)"),
                    symbol: "bell.badge.fill"
                ),
                makeShortcut(
                    name: "Save Lecture Note",
                    prompt: "Write this in my notes: Key lecture takeaway",
                    trigger: TriggerSpec(type: .backTap, value: "double_back_tap"),
                    step: ActionStep(action: .createNote, parameters: ["body": "Lecture takeaway — tap to edit"], iosFramework: "In-App Notes + Share Sheet"),
                    symbol: "note.text"
                ),
                makeShortcut(
                    name: "Tell Group I'm Late",
                    prompt: "Message Study Group: Running 10 min late, start without me",
                    trigger: TriggerSpec(type: .voicePhrase, value: "running late"),
                    step: ActionStep(action: .draftMessage, parameters: ["recipient": "Study Group", "body": "Running 10 min late, start without me!"], iosFramework: "MessageUI", requiresConfirmation: true),
                    symbol: "message.fill"
                ),
                makeShortcut(
                    name: "Quick Board Snap",
                    prompt: "Open quick camera capture",
                    trigger: TriggerSpec(type: .manual, value: ""),
                    step: ActionStep(action: .openCameraCapture, parameters: ["mode": "quick_capture", "explicit_ui": "true"], iosFramework: "AVFoundation", requiresConfirmation: true),
                    symbol: "camera.fill"
                )
            ]
        case .worker:
            return [
                makeShortcut(
                    name: "Running Late Reply",
                    prompt: "Draft a message saying I'll be there in 15 minutes",
                    trigger: TriggerSpec(type: .voicePhrase, value: "running late"),
                    step: ActionStep(action: .draftMessage, parameters: ["recipient": "Contact", "body": "Running 15 minutes behind — I'll be there shortly."], iosFramework: "MessageUI", requiresConfirmation: true),
                    symbol: "message.fill"
                ),
                makeShortcut(
                    name: "Meeting Reminder",
                    prompt: "Remind me in 15 minutes to join the team sync",
                    trigger: TriggerSpec(type: .actionButton, value: "action_button"),
                    step: ActionStep(action: .createReminder, parameters: ["title": "Join team sync", "due_in_minutes": "15"], iosFramework: "EventKit (EKReminder)"),
                    symbol: "calendar.badge.clock"
                ),
                makeShortcut(
                    name: "Quick Meeting Note",
                    prompt: "Write this in my notes: Action items from meeting",
                    trigger: TriggerSpec(type: .backTap, value: "double_back_tap"),
                    step: ActionStep(action: .createNote, parameters: ["body": "Meeting action items"], iosFramework: "In-App Notes + Share Sheet"),
                    symbol: "doc.text.fill"
                )
            ]
        case .freelancer:
            return [
                makeShortcut(
                    name: "Client Follow-Up",
                    prompt: "Message Client: Just checking in on the proposal",
                    trigger: TriggerSpec(type: .voicePhrase, value: "client ping"),
                    step: ActionStep(action: .draftMessage, parameters: ["recipient": "Client", "body": "Hi! Just checking in on the latest update."], iosFramework: "MessageUI", requiresConfirmation: true),
                    symbol: "paperplane.fill"
                ),
                makeShortcut(
                    name: "Invoice Reminder",
                    prompt: "Remind me in 60 minutes to send the invoice",
                    trigger: TriggerSpec(type: .actionButton, value: "action_button"),
                    step: ActionStep(action: .createReminder, parameters: ["title": "Send client invoice", "due_in_minutes": "60"], iosFramework: "EventKit (EKReminder)"),
                    symbol: "eurosign.circle.fill"
                ),
                makeShortcut(
                    name: "Log Work Note",
                    prompt: "Write this in my notes: Logged 2 hours on project",
                    trigger: TriggerSpec(type: .backTap, value: "double_back_tap"),
                    step: ActionStep(action: .createNote, parameters: ["body": "Work log entry"], iosFramework: "In-App Notes + Share Sheet"),
                    symbol: "clock.badge.checkmark"
                )
            ]
        case .other:
            return [
                makeShortcut(
                    name: "Quick Note",
                    prompt: "Write this in my notes: Quick thought",
                    trigger: TriggerSpec(type: .backTap, value: "double_back_tap"),
                    step: ActionStep(action: .createNote, parameters: ["body": "Quick thought"], iosFramework: "In-App Notes + Share Sheet"),
                    symbol: "note.text"
                ),
                makeShortcut(
                    name: "Remind Me Later",
                    prompt: "Remind me in 30 minutes",
                    trigger: TriggerSpec(type: .actionButton, value: "action_button"),
                    step: ActionStep(action: .createReminder, parameters: ["title": "Quick reminder", "due_in_minutes": "30"], iosFramework: "EventKit (EKReminder)"),
                    symbol: "bell.fill"
                ),
                makeShortcut(
                    name: "Quick Camera",
                    prompt: "Open quick camera capture",
                    trigger: TriggerSpec(type: .voicePhrase, value: "quick snap"),
                    step: ActionStep(action: .openCameraCapture, parameters: ["mode": "quick_capture", "explicit_ui": "true"], iosFramework: "AVFoundation", requiresConfirmation: true),
                    symbol: "camera.fill"
                )
            ]
        }
    }

    private static func makeShortcut(
        name: String,
        prompt: String,
        trigger: TriggerSpec,
        step: ActionStep,
        symbol: String
    ) -> SavedShortcut {
        SavedShortcut(
            name: name,
            prompt: prompt,
            trigger: trigger,
            plan: ActionPlan(
                intentSummary: name,
                trigger: trigger,
                steps: [step],
                requiresConfirmation: step.requiresConfirmation,
                privacyNotes: [],
                engineLabel: "On-Device"
            ),
            symbol: symbol
        )
    }
}
