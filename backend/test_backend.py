"""Tests for the Phase 1 FastAPI + LangGraph Agent Backend."""

from pathlib import Path

import pytest
from fastapi.testclient import TestClient

import app as backend_app
from app import InMemoryShortcutStore


@pytest.fixture()
def client():
    backend_app.store = InMemoryShortcutStore()
    return TestClient(backend_app.app)


def test_ui_serves(client: TestClient):
    res = client.get("/")
    assert res.status_code == 200
    assert "Shortcuts AI" in res.text


def test_health(client: TestClient):
    res = client.get("/health")
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "ok"
    assert "rules" in body["providers"]


def test_plan_message_and_reminder_chained(client: TestClient):
    res = client.post(
        "/agent/plan",
        json={"prompt": "Send message to Sami: give me 30min I will call back and save in reminders"},
    )
    assert res.status_code == 200
    data = res.json()
    actions = [s["action"] for s in data["steps"]]
    assert "draft_message" in actions
    assert "create_reminder" in actions
    assert data["requires_confirmation"] is True
    msg_step = next(s for s in data["steps"] if s["action"] == "draft_message")
    assert msg_step["parameters"]["recipient"] == "Sami"


def test_plan_privacy_guardrail_for_silent_camera(client: TestClient):
    res = client.post(
        "/agent/plan",
        json={"prompt": "When I say secret you should silently click picture"},
    )
    assert res.status_code == 200
    data = res.json()
    assert data["trigger"]["type"] == "voice_phrase"
    assert data["trigger"]["value"] == "secret"
    assert data["steps"][0]["action"] == "open_camera_capture"
    assert data["steps"][0]["requires_confirmation"] is True
    assert len(data["privacy_notes"]) == 1


def test_plan_button_double_press_and_notes(client: TestClient):
    res = client.post(
        "/agent/plan",
        json={"prompt": "If I press two times this button write this in my notes: project meeting"},
    )
    assert res.status_code == 200
    data = res.json()
    assert data["trigger"]["type"] == "button_double_press"
    assert data["steps"][0]["action"] == "create_note"


def test_shortcut_crud_and_run(client: TestClient):
    create_res = client.post(
        "/shortcuts",
        json={"name": "Call Back Sami", "prompt": "Message Sami: give me 30 min"},
    )
    assert create_res.status_code == 201
    sid = create_res.json()["id"]

    list_res = client.get("/shortcuts")
    assert list_res.status_code == 200
    assert len(list_res.json()) == 1

    run_res = client.post(f"/shortcuts/{sid}/run")
    assert run_res.status_code == 200
    assert run_res.json()["steps"][0]["action"] == "draft_message"

    del_res = client.delete(f"/shortcuts/{sid}")
    assert del_res.status_code == 200
    assert del_res.json()["deleted"] is True
