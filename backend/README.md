# Phase 1 — iOS Agent Shortcuts Backend (FastAPI + LangGraph)

## 1. Run Automated Tests
```powershell
cd D:\jobs\projects\ios-agent-shortcuts\backend
pytest -v
```

## 2. Start the Local API Server
```powershell
cd D:\jobs\projects\ios-agent-shortcuts\backend
uvicorn app:app --reload
```

## 3. Test Interactively in Browser (Swagger UI)
Once the server is running, open:
- **http://127.0.0.1:8000/docs**

Try `POST /agent/plan` with prompts like:
- `"Send message to Sami: give me 30min I will call back and save in reminders"`
- `"When I say secret silently click picture"`
- `"If I press two times this button write this in my notes: buy milk"`
