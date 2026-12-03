# iOS Agent Shortcuts & Cross-App Voice Assistant

![SwiftUI](https://img.shields.io/badge/iOS-SwiftUI_%2B_AppIntents-0A84FF?style=flat-square&logo=apple&logoColor=white)
![FastAPI](https://img.shields.io/badge/Backend-FastAPI-009688?style=flat-square&logo=fastapi&logoColor=white)
![LangGraph](https://img.shields.io/badge/Orchestration-LangGraph-1C3C3C?style=flat-square)
![Python](https://img.shields.io/badge/Python-3.10+-3776AB?style=flat-square&logo=python&logoColor=white)

A voice and button-triggered cross-app AI assistant for iOS that connects native Apple platform capabilities (**AppIntents**, **EventKit**, **MessageUI**) to a **FastAPI + LangGraph** backend orchestrator with explicit user permissions and OS-compliant sandboxing.

---

## Architecture

```mermaid
flowchart LR
    U["User Trigger\n(Siri / Action Button / Back Tap)"] --> IOS["iOS App\n(SwiftUI + AppIntents)"]
    IOS --> API["FastAPI Backend\n(app.py / models.py)"]
    API --> LG["LangGraph Orchestrator\n(agent.py)"]
    LG --> PLAN["Structured Action Plan\n(JSON)"]
    PLAN --> IOS
    IOS --> EK["EventKit\n(Reminders & Calendar)"]
    IOS --> MSG["MessageUI / Shortcuts\n(Messages, Notes, Camera)"]
```

---

## Key Capabilities

- **Natural-Language Shortcuts:** Trigger custom agent workflows via Siri phrase, iOS Action Button, Back Tap, or the in-app interface (e.g., *"Message Sami: give me 30 min, I'll call back"*, *"Save this to Reminders"*, *"Write this in my Notes"*).
- **FastAPI + LangGraph Backend:** Translates natural-language requests into structured, validated action plans with persistent state storage (`storage.py`) and automated backend tests (`test_backend.py`).
- **Privacy & iOS Sandbox Compliance:** Respects Apple's security model by using official system frameworks (`EventKit`, `AppIntents`, `MessageUI`, Apple Shortcuts) with explicit user consent rather than covert background access.
- **Automated iOS Build & TestFlight Setup:** Includes `project.yml`, `ExportOptions.plist`, `TESTFLIGHT_SETUP.md`, and CI configuration under `ios/ci/`.

---

## Repository Structure

```text
ios-agent-shortcuts/
├── backend/
│   ├── app.py              # FastAPI REST endpoints
│   ├── agent.py            # LangGraph agent orchestrator
│   ├── models.py           # Pydantic request/response schemas
│   ├── storage.py          # State and shortcut persistence
│   ├── test_backend.py     # Automated backend tests
│   └── requirements.txt    # Python dependencies
├── ios/
│   ├── ShortcutsAI/        # SwiftUI + AppIntents + EventKit source
│   ├── ci/                 # iOS build and signing scripts
│   ├── project.yml         # XcodeGen project specification
│   └── TESTFLIGHT_SETUP.md # TestFlight deployment guide
├── frontend/
│   └── index.html          # Lightweight web test client
└── PLAN.md                 # Architecture and platform design notes
```

---

## Quickstart (Backend)

```bash
cd backend
pip install -r requirements.txt
uvicorn app:app --reload
```

Run backend tests:

```bash
cd backend
pytest test_backend.py
```

For iOS build and TestFlight distribution instructions, see [`ios/TESTFLIGHT_SETUP.md`](ios/TESTFLIGHT_SETUP.md) and [`PLAN.md`](PLAN.md).
