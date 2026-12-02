"""Pydantic schemas for the iOS Agent Shortcuts backend."""

from enum import Enum
from typing import Any

from pydantic import BaseModel, Field


class TriggerType(str, Enum):
    VOICE_PHRASE = "voice_phrase"
    BUTTON_DOUBLE_PRESS = "button_double_press"
    ACTION_BUTTON = "action_button"
    BACK_TAP = "back_tap"
    MANUAL = "manual"


class ActionType(str, Enum):
    CREATE_REMINDER = "create_reminder"
    CREATE_NOTE = "create_note"
    DRAFT_MESSAGE = "draft_message"
    OPEN_CAMERA_CAPTURE = "open_camera_capture"
    CUSTOM_SHORTCUT = "custom_shortcut"


class TriggerSpec(BaseModel):
    type: TriggerType = TriggerType.MANUAL
    value: str = ""


class ActionStep(BaseModel):
    action: ActionType
    parameters: dict[str, Any] = Field(default_factory=dict)
    ios_framework: str
    requires_confirmation: bool = False


class ActionPlan(BaseModel):
    intent_summary: str
    trigger: TriggerSpec
    steps: list[ActionStep]
    requires_confirmation: bool = False
    privacy_notes: list[str] = Field(default_factory=list)


class PlanRequest(BaseModel):
    prompt: str = Field(..., min_length=1, description="Natural language user request")
    provider: str = Field(
        default="auto",
        description="Preferred planner engine: 'auto', 'gemini', 'claude', or 'rules'",
    )


class ShortcutCreateRequest(BaseModel):
    name: str = Field(..., min_length=1)
    prompt: str = Field(..., min_length=1)
    provider: str = Field(default="auto")


class ShortcutRecord(BaseModel):
    id: int
    name: str
    trigger_type: TriggerType
    trigger_value: str
    plan: ActionPlan
    created_at: str
