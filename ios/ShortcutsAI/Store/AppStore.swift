import Foundation
import SwiftUI

enum MainTab: Int, CaseIterable {
    case home = 0
    case voice = 1
    case create = 2
    case chat = 3
}

/// On-device store. Zero account/login; shortcuts & profile stay on-device in UserDefaults.
/// Recent actions and chat messages are session-only and clear when the app closes.
@MainActor
final class AppStore: ObservableObject {
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarded) }
    }
    @Published var firstName: String {
        didSet { UserDefaults.standard.set(firstName, forKey: Keys.firstName) }
    }
    @Published var role: UserRole {
        didSet { UserDefaults.standard.set(role.rawValue, forKey: Keys.role) }
    }
    @Published var defaultTrigger: TriggerType {
        didSet { UserDefaults.standard.set(defaultTrigger.rawValue, forKey: Keys.defaultTrigger) }
    }
    @Published var engineMode: EngineMode {
        didSet { UserDefaults.standard.set(engineMode.rawValue, forKey: Keys.engineMode) }
    }
    @Published var backendURL: String {
        didSet { UserDefaults.standard.set(backendURL, forKey: Keys.backendURL) }
    }
    @Published var geminiAPIKey: String {
        didSet { UserDefaults.standard.set(geminiAPIKey, forKey: Keys.geminiAPIKey) }
    }
    @Published var shortcuts: [SavedShortcut] {
        didSet { persistShortcuts() }
    }

    // Session-only state (never persisted to disk or server)
    @Published var selectedTab: MainTab = .home
    @Published var recentActions: [RecentAction] = []
    @Published var savedNotes: [String] = []
    @Published var chatMessages: [ChatMessage] = [
        ChatMessage(
            isUser: false,
            text: "Hey! Tell me what you want to do — like \"Message Sami: give me 30 min and remind me to call back\" — or ask me to build a shortcut."
        )
    ]

    // Active native presentation triggers
    @Published var pendingMessageDraft: MessageDraftPayload?
    @Published var pendingShareText: String?
    @Published var showQuickCamera: Bool = false
    @Published var toastMessage: String?

    private enum Keys {
        static let onboarded = "shortcutsai.onboarded"
        static let firstName = "shortcutsai.firstName"
        static let role = "shortcutsai.role"
        static let defaultTrigger = "shortcutsai.defaultTrigger"
        static let engineMode = "shortcutsai.engineMode"
        static let backendURL = "shortcutsai.backendURL"
        static let geminiAPIKey = "shortcutsai.geminiAPIKey"
        static let shortcuts = "shortcutsai.shortcuts"
    }

    init() {
        let ud = UserDefaults.standard
        self.hasCompletedOnboarding = ud.bool(forKey: Keys.onboarded)
        self.firstName = ud.string(forKey: Keys.firstName) ?? ""
        self.role = UserRole(rawValue: ud.string(forKey: Keys.role) ?? "") ?? .worker
        self.defaultTrigger = TriggerType(rawValue: ud.string(forKey: Keys.defaultTrigger) ?? "") ?? .voicePhrase
        self.engineMode = EngineMode(rawValue: ud.string(forKey: Keys.engineMode) ?? "") ?? .onDeviceAI
        self.backendURL = ud.string(forKey: Keys.backendURL) ?? ""
        self.geminiAPIKey = ud.string(forKey: Keys.geminiAPIKey) ?? ""

        if let data = ud.data(forKey: Keys.shortcuts),
           let decoded = try? JSONDecoder().decode([SavedShortcut].self, from: data) {
            self.shortcuts = decoded
        } else {
            self.shortcuts = []
        }
    }

    func completeOnboarding(name: String, role: UserRole, trigger: TriggerType) {
        self.firstName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.role = role
        self.defaultTrigger = trigger
        if self.shortcuts.isEmpty {
            self.shortcuts = StarterShortcutsFactory.starters(for: role)
        }
        self.hasCompletedOnboarding = true
    }

    func addShortcut(_ shortcut: SavedShortcut) {
        shortcuts.insert(shortcut, at: 0)
        showToast("Saved \"\(shortcut.name)\"")
    }

    func deleteShortcut(_ id: UUID) {
        shortcuts.removeAll { $0.id == id }
    }

    func logAction(title: String, subtitle: String, category: ActionType) {
        recentActions.insert(RecentAction(title: title, subtitle: subtitle, category: category), at: 0)
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(for: .seconds(2.8))
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }

    func resetAllData() {
        let ud = UserDefaults.standard
        [Keys.onboarded, Keys.firstName, Keys.role, Keys.defaultTrigger, Keys.engineMode, Keys.backendURL, Keys.geminiAPIKey, Keys.shortcuts]
            .forEach { ud.removeObject(forKey: $0) }
        hasCompletedOnboarding = false
        firstName = ""
        role = .worker
        defaultTrigger = .voicePhrase
        engineMode = .onDeviceAI
        backendURL = ""
        geminiAPIKey = ""
        shortcuts = []
        recentActions = []
        savedNotes = []
        selectedTab = .home
    }

    private func persistShortcuts() {
        if let encoded = try? JSONEncoder().encode(shortcuts) {
            UserDefaults.standard.set(encoded, forKey: Keys.shortcuts)
        }
    }
}

struct MessageDraftPayload: Identifiable {
    let id = UUID()
    let recipientName: String
    let phoneNumber: String?
    let body: String
}
