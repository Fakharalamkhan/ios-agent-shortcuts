import AVFoundation
import SwiftUI

/// Settings Sheet (⚙️) — German Level, Daily Study Reminders, Apple Premium Voice Picker, Gemini API Key & Reset.
struct SettingsSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset: Bool = false
    @State private var reminderStatusText: String? = nil

    private let rowBg = Color(hex: 0x141526).opacity(0.86)

    private var reminderDateBinding: Binding<Date> {
        Binding(
            get: {
                var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                comps.hour = store.reminderHour
                comps.minute = store.reminderMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                store.reminderHour = comps.hour ?? 19
                store.reminderMinute = comps.minute ?? 0
                if store.dailyReminderEnabled {
                    Task { await syncReminder() }
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                Form {
                    Section("German Learning Profile") {
                        TextField("First name", text: $store.firstName)
                        Picker("Target Level", selection: $store.targetLevel) {
                            ForEach(GermanLevel.allCases) { level in
                                Text(level.badgeText).tag(level)
                            }
                        }
                        Picker("Daily Pace", selection: $store.studyPace) {
                            ForEach(StudyPace.allCases) { pace in
                                Text(pace.rawValue).tag(pace)
                            }
                        }
                    }
                    .listRowBackground(rowBg)

                    Section("Daily Study Reminder") {
                        Toggle("Remind Me Every Day", isOn: Binding(
                            get: { store.dailyReminderEnabled },
                            set: { enabled in
                                store.dailyReminderEnabled = enabled
                                Task { await syncReminder() }
                            }
                        ))

                        if store.dailyReminderEnabled {
                            DatePicker(
                                "Reminder Time",
                                selection: reminderDateBinding,
                                displayedComponents: .hourAndMinute
                            )
                        }

                        if let status = reminderStatusText {
                            Text(status)
                                .font(.caption)
                                .foregroundStyle(GlassTheme.warmChampagne)
                        } else {
                            Text("Sends a friendly daily German practice notification on your iPhone (rotating speaking, writing & vocab prompts).")
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                        }
                    }
                    .listRowBackground(rowBg)

                    Section("German Coach Voice") {
                        let installedVoices = GermanVoiceService.shared.availableGermanVoices()

                        Picker("Apple German Voice", selection: $store.selectedAppleVoiceId) {
                            Text("Auto (Best Installed)").tag("")
                            ForEach(installedVoices, id: \.identifier) { v in
                                Text("\(v.name) (\(GermanVoiceService.qualityLabel(for: v.quality)))")
                                    .tag(v.identifier)
                            }
                        }

                        Button {
                            let sample = "Hallo \(store.firstName.isEmpty ? "" : store.firstName)! Wie geht es dir heute? Lass uns zusammen Deutsch üben."
                            GermanVoiceService.shared.speak(sample, slow: store.slowVoiceDefault)
                        } label: {
                            Label("Test German Voice", systemImage: "speaker.wave.2.fill")
                        }

                        Toggle("Slow German Voice by Default", isOn: $store.slowVoiceDefault)
                        Toggle("Show English Translations in Chat", isOn: $store.showEnglishTranslations)

                        Text("Tip for ultra-natural free voice: iPhone Settings → Accessibility → Spoken Content → Voices → German → download “Anna (Premium)” or “Viktor (Premium)”, then select it here.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)

                        Toggle("Use Gemini Neural Voice (Limited Quota)", isOn: $store.useNeuralVoice)
                        if store.useNeuralVoice {
                            Picker("Gemini Voice", selection: $store.coachVoiceName) {
                                ForEach(CoachVoiceOption.allCases) { opt in
                                    Text(opt.label).tag(opt.rawValue)
                                }
                            }
                        }
                    }
                    .listRowBackground(rowBg)

                    Section("Gemini AI Coach") {
                        SecureField("Gemini API Key (gemini-2.5-flash)", text: $store.geminiAPIKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Text("Stored privately on your iPhone. Powers live German chat, word meanings, intensive lessons, grammar, and exam grading.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    .listRowBackground(rowBg)

                    Section("Privacy") {
                        Button(role: .destructive) {
                            confirmReset = true
                        } label: {
                            Label("Reset Learning Progress", systemImage: "trash.fill")
                        }
                    }
                    .listRowBackground(rowBg)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .alert("Reset learning data?", isPresented: $confirmReset) {
                Button("Reset", role: .destructive) {
                    store.resetAllData()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This clears your vocabulary, daily lesson, and German level progress (your Gemini API key is kept).")
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
    }

    private func syncReminder() async {
        if store.dailyReminderEnabled {
            let ok = await NotificationService.shared.scheduleDailyReminder(
                hour: store.reminderHour,
                minute: store.reminderMinute,
                level: store.targetLevel,
                name: store.firstName
            )
            if ok {
                let timeStr = String(format: "%02d:%02d", store.reminderHour, store.reminderMinute)
                reminderStatusText = "Daily reminder scheduled for \(timeStr) ✓"
            } else {
                store.dailyReminderEnabled = false
                reminderStatusText = "Notifications are blocked. Enable them in iPhone Settings → Notifications."
            }
        } else {
            NotificationService.shared.cancelDailyReminder()
            reminderStatusText = "Daily reminder turned off."
        }
    }
}
