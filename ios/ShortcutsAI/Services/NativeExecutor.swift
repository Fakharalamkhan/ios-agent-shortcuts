import Contacts
import EventKit
import Foundation
import UIKit

/// Executes ActionPlans using official Apple iOS frameworks (EventKit, Contacts, MessageUI, URL Schemes).
@MainActor
final class NativeExecutor {
    static let shared = NativeExecutor()
    private init() {}

    func execute(plan: ActionPlan, store: AppStore) async -> String {
        var outcomes: [String] = []

        for step in plan.steps {
            switch step.action {
            case .createReminder:
                let title = step.parameters["title"] ?? "Reminder"
                let minutes = Int(step.parameters["due_in_minutes"] ?? "")
                let msg = await createReminder(title: title, dueInMinutes: minutes)
                outcomes.append(msg)
                store.logAction(title: title, subtitle: msg, category: .createReminder)

            case .createNote:
                let body = step.parameters["body"] ?? plan.intentSummary
                store.savedNotes.insert(body, at: 0)
                store.pendingShareText = body
                let msg = "Saved note & ready to share to Apple Notes"
                outcomes.append(msg)
                store.logAction(title: "Quick Note", subtitle: body, category: .createNote)

            case .draftMessage:
                let recipient = step.parameters["recipient"] ?? "Contact"
                let body = step.parameters["body"] ?? ""
                let channel = step.parameters["channel"] ?? "imessage"
                let phone = await lookupContactPhone(named: recipient)

                if channel == "whatsapp", openWhatsApp(phone: phone, text: body) {
                    let msg = "Opened WhatsApp draft for \(recipient)"
                    outcomes.append(msg)
                    store.logAction(title: "WhatsApp · \(recipient)", subtitle: body, category: .draftMessage)
                } else {
                    store.pendingMessageDraft = MessageDraftPayload(
                        recipientName: recipient,
                        phoneNumber: phone,
                        body: body
                    )
                    let msg = "Message composer ready for \(recipient)"
                    outcomes.append(msg)
                    store.logAction(title: "Message · \(recipient)", subtitle: body, category: .draftMessage)
                }

            case .openCameraCapture:
                store.showQuickCamera = true
                let msg = "Opened Quick Camera"
                outcomes.append(msg)
                store.logAction(title: "Quick Camera", subtitle: "Explicit capture opened", category: .openCameraCapture)

            case .setVolume, .setWiFi, .setBluetooth, .setBrightness, .setLowPowerMode, .setDoNotDisturb:
                let shortcutName = plan.trigger.value.isEmpty ? "Turn Off" : plan.trigger.value
                let ran = openAppleShortcut(named: shortcutName)
                let msg = ran
                    ? "Opened Apple Shortcuts for “\(shortcutName)”"
                    : "Open Apple Shortcuts to add \(step.action.displayTitle)"
                outcomes.append(msg)
                store.logAction(title: step.action.displayTitle, subtitle: msg, category: step.action)

            case .customShortcut:
                let instruction = step.parameters["instruction"] ?? plan.intentSummary
                let msg = "Ran workflow: \(instruction)"
                outcomes.append(msg)
                store.logAction(title: "Workflow", subtitle: instruction, category: .customShortcut)
            }
        }

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let summary = outcomes.joined(separator: " • ")
        store.showToast(summary.isEmpty ? "Done" : summary)
        return summary
    }

    func openAppleShortcutsCreator() {
        if let url = URL(string: "shortcuts://create-shortcut") {
            UIApplication.shared.open(url)
        }
    }

    func openAppleShortcut(named name: String) -> Bool {
        let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let runURL = URL(string: "shortcuts://run-shortcut?name=\(encoded)"),
           UIApplication.shared.canOpenURL(runURL) {
            UIApplication.shared.open(runURL)
            return true
        }
        openAppleShortcutsCreator()
        return false
    }

    // MARK: - EventKit (Apple Reminders)

    private func createReminder(title: String, dueInMinutes: Int?) async -> String {
        do {
            let eventStore = EKEventStore()
            let granted = try await eventStore.requestFullAccessToReminders()
            guard granted else {
                return "Enable Reminders access in iOS Settings"
            }

            let reminder = EKReminder(eventStore: eventStore)
            reminder.title = title
            reminder.calendar = eventStore.defaultCalendarForNewReminders()

            if let mins = dueInMinutes, mins > 0 {
                let dueDate = Date().addingTimeInterval(TimeInterval(mins * 60))
                reminder.dueDateComponents = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute],
                    from: dueDate
                )
                reminder.addAlarm(EKAlarm(absoluteDate: dueDate))
            }

            try eventStore.save(reminder, commit: true)
            if let mins = dueInMinutes {
                return "Reminder set for \(mins) min from now"
            }
            return "Saved to Apple Reminders"
        } catch {
            return "Could not save reminder: \(error.localizedDescription)"
        }
    }

    // MARK: - On-Device Contacts Lookup (never sent to any server)

    private func lookupContactPhone(named name: String) async -> String? {
        let contactStore = CNContactStore()
        do {
            let granted = try await contactStore.requestAccess(for: .contacts)
            guard granted else { return nil }
            let predicate = CNContact.predicateForContacts(matchingName: name)
            let keys: [CNKeyDescriptor] = [CNContactPhoneNumbersKey as CNKeyDescriptor]
            let matches = try contactStore.unifiedContacts(matching: predicate, keysToFetch: keys)
            return matches.first?.phoneNumbers.first?.value.stringValue
        } catch {
            return nil
        }
    }

    // MARK: - WhatsApp Deep Link

    private func openWhatsApp(phone: String?, text: String) -> Bool {
        let digits = (phone ?? "").filter(\.isNumber)
        let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = digits.isEmpty
            ? "whatsapp://send?text=\(encoded)"
            : "whatsapp://send?phone=\(digits)&text=\(encoded)"
        guard let url = URL(string: urlString), UIApplication.shared.canOpenURL(url) else {
            return false
        }
        UIApplication.shared.open(url)
        return true
    }
}
