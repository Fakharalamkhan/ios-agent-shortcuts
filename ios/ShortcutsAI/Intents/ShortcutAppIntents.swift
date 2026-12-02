import AppIntents
import EventKit
import Foundation

/// App Intent exposed to Siri, Action Button, Back Tap, Spotlight, and Apple Shortcuts.
struct RunAgentCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Run Shortcuts AI Command"
    static var description = IntentDescription("Plan and run a natural-language shortcut via Shortcuts AI.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Command")
    var command: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let plan = PlannerService.shared.planOnDevice(prompt: command)

        // Reminders can execute directly in the background via EventKit
        if let reminderStep = plan.steps.first(where: { $0.action == .createReminder }) {
            let store = EKEventStore()
            let granted = try await store.requestFullAccessToReminders()
            if granted {
                let rem = EKReminder(eventStore: store)
                rem.title = reminderStep.parameters["title"] ?? command
                rem.calendar = store.defaultCalendarForNewReminders()
                if let mins = Int(reminderStep.parameters["due_in_minutes"] ?? ""), mins > 0 {
                    let due = Date().addingTimeInterval(TimeInterval(mins * 60))
                    rem.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
                    rem.addAlarm(EKAlarm(absoluteDate: due))
                }
                try store.save(rem, commit: true)
                return .result(dialog: "Saved reminder: \(rem.title ?? command).")
            }
        }

        return .result(dialog: "Planned \(plan.steps.count) action(s). Open Shortcuts AI to confirm.")
    }
}

/// Opens Shortcuts AI directly into Voice Mode (ideal for Action Button or Back Tap).
struct OpenVoiceAgentIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask Shortcuts AI by Voice"
    static var description = IntentDescription("Opens Shortcuts AI straight into Voice listening mode.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(true, forKey: "shortcutsai.launchVoice")
        return .result()
    }
}

struct ShortcutsAIAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenVoiceAgentIntent(),
            phrases: [
                "Ask \(.applicationName)",
                "Start voice in \(.applicationName)",
                "Run my shortcut with \(.applicationName)"
            ],
            shortTitle: "Ask Shortcuts AI",
            systemImageName: "mic.fill"
        )
        AppShortcut(
            intent: RunAgentCommandIntent(),
            phrases: [
                "Run a command in \(.applicationName)"
            ],
            shortTitle: "Run AI Command",
            systemImageName: "wand.and.stars"
        )
    }
}
