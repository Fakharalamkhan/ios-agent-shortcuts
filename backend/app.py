"""FastAPI server for iOS Agent Shortcuts (cache-only in-memory mode + Apple-style UI)."""

from datetime import datetime, timezone
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse

from agent import available_providers, run_planner
from models import ActionPlan, PlanRequest, ShortcutCreateRequest, ShortcutRecord

FRONTEND_INDEX = Path(__file__).resolve().parent.parent / "frontend" / "index.html"


class InMemoryShortcutStore:
    """In-memory cache for shortcuts (no database persistence)."""

    def __init__(self) -> None:
        self._items: dict[int, ShortcutRecord] = {}
        self._next_id = 1

    def create(self, name: str, plan: ActionPlan) -> ShortcutRecord:
        rec = ShortcutRecord(
            id=self._next_id,
            name=name,
            trigger_type=plan.trigger.type,
            trigger_value=plan.trigger.value,
            plan=plan,
            created_at=datetime.now(timezone.utc).isoformat(),
        )
        self._items[self._next_id] = rec
        self._next_id += 1
        return rec

    def list_all(self) -> list[ShortcutRecord]:
        return list(reversed(self._items.values()))

    def get(self, shortcut_id: int) -> ShortcutRecord | None:
        return self._items.get(shortcut_id)

    def delete(self, shortcut_id: int) -> bool:
        return self._items.pop(shortcut_id, None) is not None


store = InMemoryShortcutStore()

app = FastAPI(
    title="iOS Agent Shortcuts Backend",
    version="0.3.0",
    description="Hybrid LangGraph + Gemini/Claude action planner for iOS Shortcuts AI (stateless cache mode).",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/", include_in_schema=False)
def serve_ui() -> FileResponse:
    return FileResponse(FRONTEND_INDEX)


@app.get("/health")
def health() -> dict[str, object]:
    return {"status": "ok", "providers": available_providers()}


@app.post("/agent/plan", response_model=ActionPlan)
def plan_action(req: PlanRequest) -> ActionPlan:
    return run_planner(req.prompt, provider=req.provider)


@app.post("/shortcuts", response_model=ShortcutRecord, status_code=201)
def create_shortcut(req: ShortcutCreateRequest) -> ShortcutRecord:
    plan = run_planner(req.prompt, provider=req.provider)
    return store.create(req.name, plan)


@app.get("/shortcuts", response_model=list[ShortcutRecord])
def list_shortcuts() -> list[ShortcutRecord]:
    return store.list_all()


@app.post("/shortcuts/{shortcut_id}/run", response_model=ActionPlan)
def run_shortcut(shortcut_id: int) -> ActionPlan:
    record = store.get(shortcut_id)
    if not record:
        raise HTTPException(status_code=404, detail="Shortcut not found")
    return record.plan


@app.delete("/shortcuts/{shortcut_id}")
def delete_shortcut(shortcut_id: int) -> dict[str, bool]:
    deleted = store.delete(shortcut_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Shortcut not found")
    return {"deleted": True}
