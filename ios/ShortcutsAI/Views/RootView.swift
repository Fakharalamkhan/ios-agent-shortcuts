import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    @State private var onboardingStep: Int = 1
    @State private var draftLevel: GermanLevel = .a2
    @State private var draftName: String = ""
    @State private var draftPace: StudyPace = .daily
    @State private var draftApiKey: String = ""

    var body: some View {
        ZStack {
            if !store.hasCompletedOnboarding {
                if onboardingStep == 1 {
                    OnboardingRoleView(selectedLevel: $draftLevel) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            onboardingStep = 2
                        }
                    }
                } else {
                    OnboardingSetupView(
                        firstName: $draftName,
                        selectedPace: $draftPace,
                        apiKey: $draftApiKey,
                        selectedLevel: draftLevel,
                        onBack: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                onboardingStep = 1
                            }
                        },
                        onFinish: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                store.completeOnboarding(
                                    name: draftName,
                                    level: draftLevel,
                                    pace: draftPace,
                                    apiKey: draftApiKey
                                )
                            }
                        }
                    )
                }
            } else {
                ZStack {
                    AmbientGlassBackground(warmCenter: store.selectedTab == .coach && store.coachMode == .voice)

                    Group {
                        switch store.selectedTab {
                        case .coach:
                            CoachView()
                        case .vocabulary:
                            VocabularyView()
                        case .notes:
                            NotesView()
                        case .prep:
                            PrepView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // True bottom navbar: reserves safe area cleanly so ScrollViews and TextFields NEVER overlap it
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    FloatingDock(selectedTab: $store.selectedTab)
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
                                Capsule().fill(Color(hex: 0x141526).opacity(0.90))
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
        .sheet(item: $store.selectedWordForInspection) { wordCtx in
            WordInspectorSheet(context: wordCtx)
                .environmentObject(store)
        }
    }
}
