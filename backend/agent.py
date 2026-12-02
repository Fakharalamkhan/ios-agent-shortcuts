"""LangGraph agent that converts natural-language requests into iOS ActionPlans.

Supports:
1. Optional Cloud LLM (Gemini via GEMINI_API_KEY or Claude via ANTHROPIC_API_KEY)
   for complex multi-step workflows.
2. Fast deterministic fallback parser (zero-cost, offline-ready, always available).
"""

from __future__ import annotations

import json
import os
import re
import urllib.request
from typing import TypedDict

from langgraph.graph import END, START, StateGraph

from models import ActionPlan, ActionStep, ActionType, TriggerSpec, TriggerType

SYSTEM_PROMPT = """You are an iOS Shortcuts & Cross-App Action Planner.
Convert the user's natural language request into a strict JSON object with this schema:
{
  "trigger": {"type": "voice_phrase|button_double_press|action_button|back_tap|manual", "value": "string"},
  "steps": [
    {
      "action": "create_reminder|create_note|draft_message|open_camera_capture|custom_shortcut",
      "parameters": {"key": "value"},
      "ios_framework": "EventKit (EKReminder) | MessageUI / URL Scheme | AppIntents / Apple Shortcuts | AVFoundation / Apple Shortcuts | AppIntents",
      "requires_confirmation": true or false
    }
  ]
}
Rules:
- For draft_message, parameters must include "recipient" and "body", and requires_confirmation MUST be true.
- For create_reminder, parameters must include "title" and optional "due_in_minutes" (int or null).
- For create_note, parameters must include "body".
- For open_camera_capture, parameters must include "mode": "quick_capture", "explicit_ui": true, and requires_confirmation MUST be true (never covert/silent).
- Return ONLY valid JSON, no markdown fences."""


class AgentState(TypedDict):
    prompt: str
    provider: str
    trigger: TriggerSpec
    steps: list[ActionStep]
    privacy_notes: list[str]
    engine_used: str


def available_providers() -> list[str]:
    providers = ["rules"]
    if os.getenv("GEMINI_API_KEY"):
        providers.append("gemini")
    if os.getenv("ANTHROPIC_API_KEY"):
        providers.append("claude")
    return providers


def _extract_json_block(text: str) -> dict | None:
    cleaned = text.strip()
    if cleaned.startswith("```"):
        cleaned = re.sub(r"^```(?:json)?\s*|\s*```$", "", cleaned, flags=re.DOTALL)
    try:
        return json.loads(cleaned)
    except json.JSONDecodeError:
        match = re.search(r"\{.*\}", cleaned, flags=re.DOTALL)
        if not match:
            return None
        try:
            return json.loads(match.group(0))
        except json.JSONDecodeError:
            return None


def _call_gemini(prompt: str) -> dict | None:
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return None
    model = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
    payload = {
        "system_instruction": {"parts": [{"text": SYSTEM_PROMPT}]},
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.1, "responseMimeType": "application/json"},
    }
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=12) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        text = data["candidates"][0]["content"]["parts"][0]["text"]
        return _extract_json_block(text)
    except Exception:
        return None


def _call_claude(prompt: str) -> dict | None:
    api_key = os.getenv("ANTHROPIC_API_KEY")
    if not api_key:
        return None
    model = os.getenv("CLAUDE_MODEL", "claude-3-5-sonnet-latest")
    url = "https://api.anthropic.com/v1/messages"
    payload = {
        "model": model,
        "max_tokens": 600,
        "temperature": 0.1,
        "system": SYSTEM_PROMPT,
        "messages": [{"role": "user", "content": prompt}],
    }
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "x-api-key": api_key,
            "anthropic-version": "2023-06-01",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=12) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        text = data["content"][0]["text"]
        return _extract_json_block(text)
    except Exception:
        return None


def _parse_llm_payload(raw: dict) -> tuple[TriggerSpec, list[ActionStep]] | None:
    try:
        trig_raw = raw.get("trigger", {})
        trigger = TriggerSpec(
            type=TriggerType(trig_raw.get("type", "manual")),
            value=str(trig_raw.get("value", "")),
        )
        steps: list[ActionStep] = []
        for s in raw.get("steps", []):
            action = ActionType(s["action"])
            steps.append(
                ActionStep(
                    action=action,
                    parameters=dict(s.get("parameters", {})),
                    ios_framework=str(s.get("ios_framework", "AppIntents")),
                    requires_confirmation=bool(
                        s.get("requires_confirmation", action in {ActionType.DRAFT_MESSAGE, ActionType.OPEN_CAMERA_CAPTURE})
                    ),
                )
            )
        if not steps:
            return None
        return trigger, steps
    except Exception:
        return None


def _extract_trigger(prompt: str) -> TriggerSpec:
    low = prompt.lower()
    if any(k in low for k in ("two time", "two times", "double press", "double-press", "double tap")):
        return TriggerSpec(type=TriggerType.BUTTON_DOUBLE_PRESS, value="double_press")
    if "back tap" in low:
        return TriggerSpec(type=TriggerType.BACK_TAP, value="double_back_tap")
    if "action button" in low:
        return TriggerSpec(type=TriggerType.ACTION_BUTTON, value="action_button")

    m = re.search(r"(?:when i say|say)\s+['\"]?([a-zA-Z0-9 _-]{2,30})['\"]?", low)
    if m:
        phrase = re.split(r"\b(?:you|should|then|please|take|click|open|send|save)\b", m.group(1))[0].strip()
        if phrase:
            return TriggerSpec(type=TriggerType.VOICE_PHRASE, value=phrase)

    return TriggerSpec(type=TriggerType.MANUAL, value="")


def _plan_with_rules(prompt: str) -> list[ActionStep]:
    low = prompt.lower()
    steps: list[ActionStep] = []

    msg_match = re.search(
        r"(?:send(?:\s+this)?\s+message\s+to|message|text)\s+([a-zA-Z]+)\s*(?:and\s+)?(?:ask\s+him|ask\s+her|saying|say|:)?\s*(.+)?",
        prompt,
        re.IGNORECASE,
    )
    if msg_match:
        recipient = msg_match.group(1).strip()
        raw_body = (msg_match.group(2) or "").strip()
        body = re.split(
            r"\b(?:and\s+(?:save|write|add|create|remind))\b",
            raw_body,
            maxsplit=1,
            flags=re.IGNORECASE,
        )[0].strip()
        steps.append(
            ActionStep(
                action=ActionType.DRAFT_MESSAGE,
                parameters={"recipient": recipient, "body": body or "Hi, I will get back to you shortly."},
                ios_framework="MessageUI / URL Scheme",
                requires_confirmation=True,
            )
        )

    if any(k in low for k in ("reminder", "reminders", "remind me")):
        minutes_match = re.search(r"(\d+)\s*(?:min|minute|minutes)", low)
        due_minutes = int(minutes_match.group(1)) if minutes_match else None
        steps.append(
            ActionStep(
                action=ActionType.CREATE_REMINDER,
                parameters={"title": prompt.strip(), "due_in_minutes": due_minutes},
                ios_framework="EventKit (EKReminder)",
                requires_confirmation=False,
            )
        )

    if any(k in low for k in ("note", "notes", "write this")):
        note_match = re.search(r"(?:notes?|write this(?:\s+in\s+my\s+notes)?)\s*[:\-]?\s*(.+)", prompt, re.IGNORECASE)
        note_body = note_match.group(1).strip() if note_match else prompt.strip()
        steps.append(
            ActionStep(
                action=ActionType.CREATE_NOTE,
                parameters={"body": note_body},
                ios_framework="AppIntents / Apple Shortcuts",
                requires_confirmation=False,
            )
        )

    if any(k in low for k in ("picture", "photo", "camera", "selfie")):
        steps.append(
            ActionStep(
                action=ActionType.OPEN_CAMERA_CAPTURE,
                parameters={"mode": "quick_capture", "explicit_ui": True},
                ios_framework="AVFoundation / Apple Shortcuts",
                requires_confirmation=True,
            )
        )

    if not steps:
        steps.append(
            ActionStep(
                action=ActionType.CUSTOM_SHORTCUT,
                parameters={"instruction": prompt.strip()},
                ios_framework="AppIntents",
                requires_confirmation=False,
            )
        )

    return steps


def parse_and_plan_node(state: AgentState) -> dict:
    prompt = state["prompt"]
    provider = (state.get("provider") or "auto").lower()

    llm_raw = None
    engine_used = "rules"

    if provider == "gemini":
        llm_raw = _call_gemini(prompt)
        engine_used = "gemini" if llm_raw else "rules"
    elif provider == "claude":
        llm_raw = _call_claude(prompt)
        engine_used = "claude" if llm_raw else "rules"
    elif provider == "auto":
        if os.getenv("GEMINI_API_KEY"):
            llm_raw = _call_gemini(prompt)
            engine_used = "gemini" if llm_raw else "rules"
        if llm_raw is None and os.getenv("ANTHROPIC_API_KEY"):
            llm_raw = _call_claude(prompt)
            engine_used = "claude" if llm_raw else "rules"

    if llm_raw:
        parsed = _parse_llm_payload(llm_raw)
        if parsed:
            trigger, steps = parsed
            return {"trigger": trigger, "steps": steps, "engine_used": engine_used}

    return {
        "trigger": _extract_trigger(prompt),
        "steps": _plan_with_rules(prompt),
        "engine_used": "rules",
    }


def privacy_guardrail_node(state: AgentState) -> dict:
    low = state["prompt"].lower()
    notes: list[str] = []
    if any(k in low for k in ("silent", "silently", "secret", "secrete", "hidden")) and any(
        k in low for k in ("picture", "photo", "camera")
    ):
        notes.append(
            "iOS privacy & App Store guidelines prohibit silent/covert background camera capture; "
            "converted to an explicit user-confirmed quick-capture action."
        )
    return {"privacy_notes": notes}


def _build_graph():
    graph = StateGraph(AgentState)
    graph.add_node("parse_and_plan", parse_and_plan_node)
    graph.add_node("privacy_guardrails", privacy_guardrail_node)

    graph.add_edge(START, "parse_and_plan")
    graph.add_edge("parse_and_plan", "privacy_guardrails")
    graph.add_edge("privacy_guardrails", END)
    return graph.compile()


_AGENT_GRAPH = _build_graph()


def run_planner(prompt: str, provider: str = "auto") -> ActionPlan:
    """Execute the LangGraph planner and return a validated ActionPlan."""
    result = _AGENT_GRAPH.invoke(
        {
            "prompt": prompt,
            "provider": provider,
            "trigger": TriggerSpec(),
            "steps": [],
            "privacy_notes": [],
            "engine_used": "rules",
        }
    )
    steps: list[ActionStep] = result["steps"]
    return ActionPlan(
        intent_summary=f"{len(steps)} action(s) planned via {result['engine_used']} for trigger '{result['trigger'].type.value}'",
        trigger=result["trigger"],
        steps=steps,
        requires_confirmation=any(s.requires_confirmation for s in steps),
        privacy_notes=result["privacy_notes"],
    )
