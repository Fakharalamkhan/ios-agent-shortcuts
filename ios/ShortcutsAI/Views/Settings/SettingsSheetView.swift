import SwiftUI

/// Settings Sheet (⚙️ gear) — Profile, Hybrid AI Engine (On-Device / Gemini / Claude), iOS Trigger Guide & Wipe Data.
struct SettingsSheetView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset: Bool = false

    private let rowBg = Color(hex: 0x141526).opacity(0.84)

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackground()

                Form {
                    Section("Profile (On-Device Only)") {
                        TextField("First name", text: $store.firstName)
                        Picker("Role", selection: $store.role) {
                            ForEach(UserRole.allCases) { r in
                                Text(r.rawValue).tag(r)
                            }
                        }
                    }
                    .listRowBackground(rowBg)

                    Section("AI Planner Engine") {
                        Picker("Mode", selection: $store.engineMode) {
                            ForEach(EngineMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }

                        if store.engineMode == .cloudGemini {
                            SecureField("Gemini API Key (Direct — no server needed)", text: $store.geminiAPIKey)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }

                        if store.engineMode != .onDeviceAI {
                            TextField("Optional Backend URL (e.g. https://your-api.onrender.com)", text: $store.backendURL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                        }

                        Text("Paste your Gemini API key above to run Gemini 2.5 Flash directly from your iPhone (stored locally only), or stay on On-Device AI for instant offline mode.")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                    }
                    .listRowBackground(rowBg)

                    Section("iOS Trigger Setup") {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Siri: Say \"Hey Siri, Ask Shortcuts AI\"", systemImage: "mic.fill")
                            Label("Action Button: Settings → Action Button → Shortcut → Ask Shortcuts AI", systemImage: "button.horizontal.top.press.fill")
                            Label("Back Tap: Settings → Accessibility → Touch → Back Tap → Double Tap → Ask Shortcuts AI", systemImage: "hand.tap.fill")
                        }
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.vertical, 4)

                        Button {
                            NativeExecutor.shared.openAppleShortcutsCreator()
                        } label: {
                            Label("Open Apple Shortcuts App", systemImage: "square.grid.2x2.fill")
                        }

                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label("Open iPhone Settings", systemImage: "gear")
                        }
                    }
                    .listRowBackground(rowBg)

                    Section("Privacy") {
                        Button(role: .destructive) {
                            confirmReset = true
                        } label: {
                            Label("Reset All Local Data", systemImage: "trash.fill")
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
            .alert("Reset all local data?", isPresented: $confirmReset) {
                Button("Reset", role: .destructive) {
                    store.resetAllData()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This clears your name, role, saved shortcuts, and session history from this iPhone.")
            }
        }
        .tint(GlassTheme.lavenderGlow)
        .preferredColorScheme(.dark)
    }
}
