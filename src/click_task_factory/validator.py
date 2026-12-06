"""Harbor v0.25.x NOP & Oracle validation harness and structural verifier."""

from __future__ import annotations

import json
import pathlib
import shutil
import subprocess
import tomllib
from typing import Any, Dict, List


REQUIRED_PATHS = [
    "instruction.md",
    "task.toml",
    "environment/Dockerfile",
    "solution/solve.sh",
    "solution/solution.patch",
    "tests/test.sh",
    "tests/test_feature.py",
    "tests/fail_to_pass.json",
    "tests/pass_to_pass.json",
]


def verify_task_structure(task_dir: pathlib.Path) -> Dict[str, Any]:
    missing = [rel for rel in REQUIRED_PATHS if not (task_dir / rel).exists()]
    if missing:
        raise FileNotFoundError(f"{task_dir.name} missing required Harbor files: {missing}")

    cfg = tomllib.loads((task_dir / "task.toml").read_text(encoding="utf-8"))
    meta = cfg.get("metadata", {})
    base_commit = meta.get("base_commit", "")
    if len(base_commit) != 40:
        raise ValueError(f"{task_dir.name}: base_commit must be 40 chars, got {base_commit!r}")

    f2p = json.loads((task_dir / "tests" / "fail_to_pass.json").read_text(encoding="utf-8"))
    p2p = json.loads((task_dir / "tests" / "pass_to_pass.json").read_text(encoding="utf-8"))
    if not f2p or not p2p:
        raise ValueError(f"{task_dir.name}: fail_to_pass.json and pass_to_pass.json must be non-empty")

    return {
        "task_id": task_dir.name,
        "base_commit": base_commit,
        "fail_to_pass_count": len(f2p),
        "pass_to_pass_count": len(p2p),
        "structure_valid": True,
    }


def run_harbor_matrix(task_dir: pathlib.Path, out_dir: pathlib.Path) -> Dict[str, Any]:
    """Executes Harbor v0.25.x nop (expected 0.0) and oracle (expected 1.0) checks."""
    if shutil.which("harbor") is None:
        raise RuntimeError("harbor CLI (pip install 'harbor==0.25.*') is not on PATH.")

    results: Dict[str, Any] = {"task_id": task_dir.name}
    for agent, expected in [("nop", 0.0), ("oracle", 1.0)]:
        agent_out = out_dir / task_dir.name / agent
        agent_out.mkdir(parents=True, exist_ok=True)
        cmd = [
            "harbor",
            "run",
            "-p",
            str(task_dir),
            "-a",
            agent,
            "-k",
            "1",
            "-o",
            str(agent_out),
            "--no-delete",
            "-y",
        ]
        proc = subprocess.run(cmd, capture_output=True, text=True)
        results[agent] = {
            "returncode": proc.returncode,
            "expected_reward": expected,
        }
    return results


def validate_all(tasks_root: pathlib.Path, run_docker: bool = False, out_dir: pathlib.Path | None = None) -> List[Dict[str, Any]]:
    summaries = []
    for task_dir in sorted(p for p in tasks_root.iterdir() if p.is_dir()):
        info = verify_task_structure(task_dir)
        if run_docker:
            info["harbor"] = run_harbor_matrix(task_dir, out_dir or pathlib.Path("harbor_runs"))
        summaries.append(info)
    return summaries