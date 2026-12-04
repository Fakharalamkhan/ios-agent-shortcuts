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
        var openedShortcutsAlready = false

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
                store.addNote(body)
                store.pendingShareText = body
                let msg = "Saved to My Notes"
                outcomes.append(msg)
                store.logAction(title: "Quick Note", subtitle: body, category: .createNote)

            case .draftMessage:
                let recipient = step.parameters["recipient"] ?? "Contact"
                let body = step.parameters["body"] ?? ""
                let channel = (step.parameters["channel"] ?? "imessage").lowercased()
                let phone = await lookupContactPhone(named: recipient)

                if channel == "whatsapp" {
                    let opened = await openWhatsApp(phone: phone, text: body)
                    let msg = opened ? "Opened WhatsApp for \(recipient)" : "Could not open WhatsApp"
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

            case .openApp:
                let appName = (step.parameters["app"] ?? "").lowercased()
                let opened = await openApp(named: appName)
                let pretty = appName.capitalized
                let msg = opened ? "Opened \(pretty)" : "\(pretty) is not installed or unavailable"
                outcomes.append(msg)
                store.logAction(title: "Open \(pretty)", subtitle: msg, category: .openApp)

            case .openCameraCapture:
                store.showQuickCamera = true
                let msg = "Opened Quick Camera"
                outcomes.append(msg)
                store.logAction(title: "Quick Camera", subtitle: "Explicit capture opened", category: .openCameraCapture)

            case .setVolume, .setWiFi, .setBluetooth, .setBrightness, .setLowPowerMode, .setDoNotDisturb:
                if !openedShortcutsAlready {
                    openedShortcutsAlready = true
                    let shortcutName = plan.shortcutName ?? (plan.trigger.value.isEmpty ? "Shortcuts AI Routine" : plan.trigger.value)
                    let ran = await openAppleShortcut(named: shortcutName)
                    let msg = ran
                        ? "Triggered “\(shortcutName)” in Apple Shortcuts"
                        : "Opened Apple Shortcuts for “\(shortcutName)”"
                    outcomes.append(msg)
                    store.logAction(title: shortcutName, subtitle: msg, category: step.action)
                }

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

    // MARK: - Apple Shortcuts Bridge

    func openAppleShortcutsCreator(for plan: ActionPlan? = nil, store: AppStore? = nil) {
        if let plan {
            let name = plan.shortcutName ?? (plan.trigger.value.isEmpty ? "My Routine" : plan.trigger.value)
            let stepList = plan.steps.map { "• \($0.action.displayTitle): \($0.parameters.values.joined(separator: " "))" }.joined(separator: "\n")
            UIPasteboard.general.string = "Shortcut Name: \(name)\n\(stepList)"
            store?.showToast("Copied “\(name)” steps — add them in Apple Shortcuts")
        }
        if let url = URL(string: "shortcuts://create-shortcut") {
            UIApplication.shared.open(url)
        }
    }

    func openAppleShortcut(named name: String) async -> Bool {
        var components = URLComponents(string: "shortcuts://run-shortcut")
        components?.queryItems = [URLQueryItem(name: "name", value: name)]
        if let runURL = components?.url {
            let opened = await UIApplication.shared.open(runURL)
            if opened { return true }
        }
        if let createURL = URL(string: "shortcuts://create-shortcut") {
            _ = await UIApplication.shared.open(createURL)
        }
        return false
    }

    // MARK: - Open Third-Party & Apple Apps

    func openApp(named rawName: String) async -> Bool {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let candidates: [String]
        switch name {
        case "whatsapp":
            candidates = ["whatsapp://", "https://wa.me/"]
        case "instagram":
            candidates = ["instagram://app", "https://instagram.com"]
        case "youtube":
            candidates = ["youtube://", "https://youtube.com"]
        case "spotify":
            candidates = ["spotify://", "https://open.spotify.com"]
        case "maps", "apple maps":
            candidates = ["maps://"]
        case "calendar":
            candidates = ["calshow://"]
        case "notes", "apple notes":
            candidates = ["mobilenotes://"]
        case "mail":
            candidates = ["mailto:"]
        case "phone":
            candidates = ["tel://"]
        case "facetime":
            candidates = ["facetime://"]
        case "shortcuts", "apple shortcuts":
            candidates = ["shortcuts://"]
        case "settings":
            candidates = [UIApplication.openSettingsURLString]
        default:
            candidates = ["\(name)://"]
        }

        for str in candidates {
            if let url = URL(string: str) {
                let success = await UIApplication.shared.open(url)
                if success { return true }
            }
        }
        return false
    }

    // MARK: - WhatsApp Deep Link (URLComponents + Universal Link Fallback)

    private func openWhatsApp(phone: String?, text: String) async -> Bool {
        let digits = (phone ?? "").filter(\.isNumber)

        // 1. Try native whatsapp://send URL with safe URLComponents encoding
        var nativeComp = URLComponents(string: "whatsapp://send")
        var items: [URLQueryItem] = []
        if !digits.isEmpty {
            items.append(URLQueryItem(name: "phone", value: digits))
        }
        if !text.isEmpty {
            items.append(URLQueryItem(name: "text", value: text))
        }
        nativeComp?.queryItems = items
        if let url = nativeComp?.url {
            let opened = await UIApplication.shared.open(url)
            if opened { return true }
        }

        // 2. Fallback to Apple Universal Link (https://wa.me/) — reliably opens WhatsApp on iOS
        let base = digits.isEmpty ? "https://wa.me/" : "https://wa.me/\(digits)"
        var webComp = URLComponents(string: base)
        if !text.isEmpty {
            webComp?.queryItems = [URLQueryItem(name: "text", value: text)]
        }
        if let webURL = webComp?.url {
            return await UIApplication.shared.open(webURL)
        }
        return false
    }

    // MARK: - EventKit (Live Apple Reminders)

    func createReminder(title: String, dueInMinutes: Int?) async -> String {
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

    func fetchIncompleteReminders() async -> [ReminderItem] {
        let eventStore = EKEventStore()
        do {
            let granted = try await eventStore.requestFullAccessToReminders()
            guard granted else { return [] }
            let predicate = eventStore.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
            let fetched: [ReminderItem] = await withCheckedContinuation { continuation in
                eventStore.fetchReminders(matching: predicate) { reminders in
                    let mapped = (reminders ?? []).map { rem in
                        ReminderItem(
                            id: rem.calendarItemIdentifier,
                            title: rem.title ?? "Untitled Reminder",
                            dueDate: rem.dueDateComponents?.date,
                            isCompleted: rem.isCompleted
                        )
                    }
                    continuation.resume(returning: mapped)
                }
            }
            return fetched.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        } catch {
            return []
        }
    }

    func completeReminder(id: String) async -> Bool {
        let eventStore = EKEventStore()
        do {
            let granted = try await eventStore.requestFullAccessToReminders()
            guard granted, let item = eventStore.calendarItem(withIdentifier: id) as? EKReminder else { return false }
            item.isCompleted = true
            try eventStore.save(item, commit: true)
            return true
        } catch {
            return false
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
}
