# iOS Agent Shortcuts & Cross-App Assistant (`ios-agent-shortcuts`)

## 1. Concept
An Apple (iOS) app backed by an AI agent orchestrator where users can:
1. **Create custom voice/button-triggered shortcuts** in natural language (e.g., Action Button, Back Tap, Siri phrase, or in-app trigger).
2. **Delegate cross-app tasks** to an AI agent:
   - *"Message Sami: give me 30 min, I'll call back."*
   - *"Write this in my Notes."*
   - *"Save this to Reminders."*

## 2. iOS Platform & Privacy Reality Check
- **Background/Silent Camera**: iOS blocks silent background camera capture and App Store Review rejects covert recording. Compliant alternative: trigger a quick-capture flow via **Apple Shortcuts / Camera** with explicit permission and indicator.
- **Cross-App Control**: iOS apps are sandboxed, so cross-app coordination works cleanly via official Apple APIs:
  - **`EventKit`**: Direct native creation/reading of **Apple Reminders** and **Calendar** events.
  - **`AppIntents` + Apple Shortcuts**: Expose your app to **Siri**, **Action Button**, **Back Tap**, and chain with Apple Notes / Camera / Messages actions.
  - **`MessageUI` / URL Schemes**: Pre-fill **iMessage/SMS** (`MFMessageComposeViewController`), **WhatsApp** (`whatsapp://send`), or **Mail** with user confirmation before sending.

## 3. Architecture
```
[iOS App (SwiftUI + AppIntents + EventKit)]
        │  HTTPS / JSON (Voice/Text Request + Context)
        ▼
[Backend Agent Orchestrator (Python + FastAPI + LangGraph)]
        ├── Intent & Trigger Parser (extracts trigger + multi-step actions)
        ├── Tool Router (Reminders, Notes, Message Draft, Shortcut Recipe)
        ├── LangSmith Tracing & Evals
        └── Returns Structured Action Plan -> iOS executes native APIs / Shortcuts
```

## 4. Phased Build Plan
### Phase 1 — Agent Backend MVP (Python + FastAPI + LangGraph)
- [x] Define JSON schema for `ActionPlan` (`trigger`, `steps[]`, `requires_confirmation`).
- [x] Build LangGraph agent with tools: `create_reminder`, `create_note`, `draft_message`, `build_shortcut_recipe`.
- [x] Add human-in-the-loop confirmation flag for external actions (e.g., sending messages).
- [x] Expose `POST /agent/plan` and `POST /shortcuts` endpoints in FastAPI + unit tests (6/6 passing).
- [x] Add optional Cloud LLM planning (`GEMINI_API_KEY` / `ANTHROPIC_API_KEY`) with automatic rule-engine fallback + `Dockerfile`.

### Phase 2 — iOS App MVP (SwiftUI + AppIntents + EventKit)
- [x] Configure XcodeGen (`ios/project.yml`), `Info.plist` usage descriptions, `PrivacyInfo.xcprivacy`, and GitHub Actions TestFlight CI.
- [x] Build all 7 purple-glass screens: 2 Onboarding pages (`01/02`, `02/02`), Home, Voice (robot mascot + `SFSpeechRecognizer`), Create Shortcut, Chat, and Settings sheet.
- [x] On-Device AI (`NaturalLanguage` + structured planner) + optional Cloud Gemini/Claude mode.
- [x] `EventKit` Reminders, on-device `Contacts` lookup, `MessageUI`/WhatsApp draft handoff, Quick Notes + Share Sheet, and compliant Quick Camera.
- [x] `AppIntents` + `AppShortcutsProvider` for **Siri**, **Action Button**, and **Back Tap**.
- [ ] Add GitHub Secrets (`APPLE_TEAM_ID`, `ASC_API_KEY_*`) and run the TestFlight workflow.

### Phase 3 — Saved Shortcuts & Multi-Step Workflows
- [ ] Persist user-created shortcuts (trigger -> workflow) in SQLite / Postgres.
- [ ] Support chained cross-app workflows (e.g., *"Remind me in 30 min AND draft a message to Sami"*).
