"""Feature specification synthesizer and 5-variation blueprint catalog for pallets/click."""

from __future__ import annotations

import importlib.resources
import os
from dataclasses import dataclass
from typing import List


@dataclass(frozen=True)
class FeatureTaskBlueprint:
    task_id: str
    difficulty: str
    tags: List[str]
    target_Subsystem: str
    patch_filename: str


BLUEPRINTS: List[FeatureTaskBlueprint] = [
    FeatureTaskBlueprint(
        task_id="click-duration-param-type",
        difficulty="medium",
        tags=["python", "click", "types", "duration", "feature"],
        target_Subsystem="click.types (Custom ParamType & Range Validation)",
        patch_filename="patch1.patch",
    ),
    FeatureTaskBlueprint(
        task_id="click-table-formatter",
        difficulty="medium",
        tags=["python", "click", "formatting", "table", "feature"],
        target_Subsystem="click.formatting (HelpFormatter Multi-Column Layout)",
        patch_filename="patch2.patch",
    ),
    FeatureTaskBlueprint(
        task_id="click-aliases-group",
        difficulty="medium",
        tags=["python", "click", "group", "aliases", "subcommands"],
        target_Subsystem="click.core.Group (Command Routing & Prefix Resolution)",
        patch_filename="patch3.patch",
    ),
    FeatureTaskBlueprint(
        task_id="click-mutually-exclusive-options",
        difficulty="medium",
        tags=["python", "click", "options", "validation", "constraints"],
        target_Subsystem="click.core.Option (Cross-Parameter Parse Validation)",
        patch_filename="patch4.patch",
    ),
    FeatureTaskBlueprint(
        task_id="click-json-manifest",
        difficulty="medium",
        tags=["python", "click", "introspection", "manifest", "json"],
        target_Subsystem="click.core.BaseCommand (Recursive Schema Serialization)",
        patch_filename="patch5.patch",
    ),
]


def load_bundled_patch(patch_filename: str) -> str:
    pkg = importlib.resources.files("click_task_factory").joinpath("patches", patch_filename)
    return pkg.read_text(encoding="utf-8")


def active_synthesis_mode() -> str:
    return "llm-assisted" if os.environ.get("OPENAI_API_KEY") else "deterministic-ast"