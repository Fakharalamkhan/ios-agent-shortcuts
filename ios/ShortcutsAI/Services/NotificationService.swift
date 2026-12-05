import Foundation
import UserNotifications

/// Schedules local daily repeating German practice reminders on the iPhone.
@MainActor
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    private let reminderPrefix = "german.daily.reminder."

    func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Schedules 7 rotating weekday reminders at the chosen hour & minute so every day feels fresh.
    @discardableResult
    func scheduleDailyReminder(hour: Int, minute: Int, level: GermanLevel, name: String) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let status = await authorizationStatus()
        var granted = (status == .authorized || status == .provisional)
        if status == .notDetermined {
            granted = await requestAuthorization()
        }
        guard granted else { return false }

        cancelDailyReminder()

        let greeting = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Hey" : "Hallo \(name)"
        let messages: [(String, String)] = [
            ("Zeit für Deutsch! 🇩🇪", "\(greeting)! 5 minutes of \(level.rawValue) speaking with your Coach keeps your streak alive."),
            ("Kurze Sprechübung 🎙️", "\(greeting), try a quick roleplay or 3 sentences in Perfekt today!"),
            ("Tägliches Schreiben ✍️", "Write 3 short German sentences in Prep or your Tagebuch note today."),
            ("Wortschatz-Check 📚", "Review 5 saved words and use 2 of them in a sentence drill."),
            ("Deutsch-Pause ☕", "\(greeting)! Speak one minute of \(level.rawValue) German — your Coach will correct you gently."),
            ("Wochenend-Deutsch 🌟", "Try a quick Listening test or review your Mistake Log for 3 minutes."),
            ("Neuer Tag, neues Deutsch 🚀", "\(greeting), grab today's 5-word Intensive Lesson in Prep!")
        ]

        for weekday in 1...7 {
            let content = UNMutableNotificationContent()
            let pair = messages[(weekday - 1) % messages.count]
            content.title = pair.0
            content.body = pair.1
            content.sound = .default

            var comps = DateComponents()
            comps.weekday = weekday
            comps.hour = hour
            comps.minute = minute

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(
                identifier: "\(reminderPrefix)\(weekday)",
                content: content,
                trigger: trigger
            )
            try? await center.add(req)
        }

        return true
    }

    func cancelDailyReminder() {
        let ids = (1...7).map { "\(reminderPrefix)\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }
}
