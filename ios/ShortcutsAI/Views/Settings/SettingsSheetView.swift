import SwiftUI

/// Settings Sheet (⚙️) — German Level, Study Pace, Gemini API Key, Voice Speed, Translations & Reset.
struct SettingsSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset: Bool = false

    private let rowBg = Color(hex: 0x141526).opacity(0.86)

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

                    Section("Gemini AI Coach") {
                        SecureField("Gemini API Key (gemini-2.5-flash)", text: $store.geminiAPIKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Text("Stored privately on your iPhone. Powers live German chat, word meanings, intensive lessons, grammar, and exam grading.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    .listRowBackground(rowBg)

                    Section("Voice & Display") {
                        Toggle("Gemini Neural Human Voice", isOn: $store.useNeuralVoice)
                        if store.useNeuralVoice {
                            Picker("Coach Voice", selection: $store.coachVoiceName) {
                                ForEach(CoachVoiceOption.allCases) { opt in
                                    Text(opt.label).tag(opt.rawValue)
                                }
                            }
                            Button {
                                GermanVoiceService.shared.speak("Hallo \(store.firstName.isEmpty ? "" : store.firstName)! Wie geht es dir heute?", slow: store.slowVoiceDefault)
                            } label: {
                                Label("Test Coach Voice", systemImage: "speaker.wave.2.fill")
                            }
                        }
                        Toggle("Slow German Voice by Default", isOn: $store.slowVoiceDefault)
                        Toggle("Show English Translations in Chat", isOn: $store.showEnglishTranslations)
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
}
