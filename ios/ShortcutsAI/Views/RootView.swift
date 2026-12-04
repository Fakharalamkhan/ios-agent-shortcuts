import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    @State private var onboardingStep: Int = 1
    @State private var draftRole: UserRole = .worker
    @State private var draftName: String = ""
    @State private var draftTrigger: TriggerType = .voicePhrase

    var body: some View {
        ZStack {
            if !store.hasCompletedOnboarding {
                if onboardingStep == 1 {
                    OnboardingRoleView(selectedRole: $draftRole) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            onboardingStep = 2
                        }
                    }
                } else {
                    OnboardingSetupView(
                        firstName: $draftName,
                        selectedTrigger: $draftTrigger,
                        selectedRole: draftRole,
                        onBack: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                onboardingStep = 1
                            }
                        },
                        onFinish: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                store.completeOnboarding(name: draftName, role: draftRole, trigger: draftTrigger)
                            }
                        }
                    )
                }
            } else {
                ZStack(alignment: .bottom) {
                    AmbientGlassBackground(warmCenter: store.selectedTab == .agent && store.agentInputMode == .voice)

                    Group {
                        switch store.selectedTab {
                        case .home:
                            HomeView()
                        case .agent:
                            AgentView()
                        case .shortcuts:
                            ShortcutsRemindersView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    FloatingDock(selectedTab: $store.selectedTab)
                        .padding(.bottom, 12)
                }
            }

            // Toast notification banner
            if let toast = store.toastMessage {
                VStack {
                    Text(toast)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            ZStack {
                                Capsule().fill(.ultraThinMaterial)
                                Capsule().fill(Color(hex: 0x141526).opacity(0.88))
                            }
                        )
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
                        .padding(.top, 8)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if UserDefaults.standard.bool(forKey: "shortcutsai.launchVoice") {
                UserDefaults.standard.set(false, forKey: "shortcutsai.launchVoice")
                if store.hasCompletedOnboarding {
                    store.selectedTab = .agent
                    store.agentInputMode = .voice
                }
            }
        }
        .sheet(item: $store.pendingMessageDraft) { payload in
            MessageComposerView(payload: payload)
                .ignoresSafeArea()
        }
        .sheet(isPresented: Binding(
            get: { store.pendingShareText != nil },
            set: { if !$0 { store.pendingShareText = nil } }
        )) {
            if let text = store.pendingShareText {
                ShareSheetView(items: [text])
            }
        }
        .fullScreenCover(isPresented: $store.showQuickCamera) {
            QuickCameraView()
                .ignoresSafeArea()
        }
    }
}
