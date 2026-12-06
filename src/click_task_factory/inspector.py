"""Clones and inspects pallets/click at the verified baseline commit."""

from __future__ import annotations

import ast
import pathlib
import subprocess
from dataclasses import dataclass, field
from typing import Dict, List


@dataclass
class RepoSnapshot:
    repo_path: pathlib.Path
    commit_sha: str
    modules: Dict[str, List[str]] = field(default_factory=dict)


def ensure_baseline_checkout(
    repo_url: str,
    base_commit: str,
    target_dir: pathlib.Path,
) -> RepoSnapshot:
    """Clones or resets the target repository at the exact 40-char baseline commit."""
    if len(base_commit) != 40:
        raise ValueError(f"base_commit must be a full 40-character SHA, got: {base_commit!r}")

    if not (target_dir / ".git").exists():
        target_dir.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", repo_url, str(target_dir)], check=True)

    subprocess.run(["git", "-C", str(target_dir), "fetch", "--all", "--tags"], check=False)
    subprocess.run(["git", "-C", str(target_dir), "checkout", "--force", base_commit], check=True)
    head = subprocess.check_output(
        ["git", "-C", str(target_dir), "rev-parse", "HEAD"], text=True
    ).strip()
    if head != base_commit:
        raise RuntimeError(f"HEAD mismatch: expected {base_commit}, got {head}")

    modules: Dict[str, List[str]] = {}
    click_src = target_dir / "src" / "click"
    for py_file in sorted(click_src.glob("*.py")):
        tree = ast.parse(py_file.read_text(encoding="utf-8"))
        symbols = [
            node.name
            for node in tree.body
            if isinstance(node, (ast.ClassDef, ast.FunctionDef))
        ]
        modules[py_file.name] = symbols

    return RepoSnapshot(repo_path=target_dir, commit_sha=head, modules=modules)