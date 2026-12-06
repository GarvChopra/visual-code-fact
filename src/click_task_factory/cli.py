"""CLI entrypoint for the pallets/click Harbor v0.25.x Task Factory."""

from __future__ import annotations

import argparse
import json
import pathlib
import shutil
import subprocess

from . import BASE_REPO_URL, VERIFIED_BASE_COMMIT
from .catalog import BLUEPRINTS, active_synthesis_mode, load_bundled_patch
from .inspector import ensure_baseline_checkout
from .validator import validate_all


def cmd_inspect(args: argparse.Namespace) -> None:
    snap = ensure_baseline_checkout(args.repo_url, args.commit, pathlib.Path(args.workdir))
    print(json.dumps({"commit": snap.commit_sha, "modules": snap.modules}, indent=2))


def cmd_generate(args: argparse.Namespace) -> None:
    src_tasks = pathlib.Path(__file__).resolve().parents[2] / "tasks"
    out_dir = pathlib.Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)

    if args.verify_patch_apply:
        snap = ensure_baseline_checkout(args.repo_url, args.commit, pathlib.Path(args.workdir))
        for bp in BLUEPRINTS:
            patch_text = load_bundled_patch(bp.patch_filename)
            subprocess.run(
                ["git", "-C", str(snap.repo_path), "apply", "--check", "-"],
                input=patch_text,
                text=True,
                check=True,
            )

    emitted = []
    for bp in BLUEPRINTS:
        src = src_tasks / bp.task_id
        dst = out_dir / bp.task_id
        if src.resolve() != dst.resolve():
            if dst.exists():
                shutil.rmtree(dst)
            shutil.copytree(src, dst)
        emitted.append({"task_id": bp.task_id, "subsystem": bp.target_Subsystem, "mode": active_synthesis_mode()})

    print(json.dumps({"generated_count": len(emitted), "base_commit": args.commit, "tasks": emitted}, indent=2))


def cmd_validate(args: argparse.Namespace) -> None:
    report = validate_all(
        pathlib.Path(args.tasks_dir),
        run_docker=args.harbor_run,
        out_dir=pathlib.Path(args.out_dir),
    )
    print(json.dumps(report, indent=2))


def main() -> None:
    parser = argparse.ArgumentParser(prog="click-factory", description="Harbor v0.25.x Task Factory for pallets/click")
    sub = parser.add_subparsers(dest="subcommand", required=True)

    p_ins = sub.add_parser("inspect", help="Clone and inspect pallets/click at verified base_commit")
    p_ins.add_argument("--repo-url", default=BASE_REPO_URL)
    p_ins.add_argument("--commit", default=VERIFIED_BASE_COMMIT)
    p_ins.add_argument("--workdir", default=".workspace_cache/click")
    p_ins.set_defaults(func=cmd_inspect)

    p_gen = sub.add_parser("generate", help="Emit all 5 Harbor v0.25.x feature task packages")
    p_gen.add_argument("--repo-url", default=BASE_REPO_URL)
    p_gen.add_argument("--commit", default=VERIFIED_BASE_COMMIT)
    p_gen.add_argument("--workdir", default=".workspace_cache/click")
    p_gen.add_argument("--out", default="tasks")
    p_gen.add_argument("--verify-patch-apply", action="store_true")
    p_gen.set_defaults(func=cmd_generate)

    p_val = sub.add_parser("validate", help="Validate Harbor task packages and optionally run nop/oracle matrix")
    p_val.add_argument("--tasks-dir", default="tasks")
    p_val.add_argument("--harbor-run", action="store_true", help="Execute harbor run -a nop and -a oracle")
    p_val.add_argument("--out-dir", default="harbor_runs")
    p_val.set_defaults(func=cmd_validate)

    parsed = parser.parse_args()
    parsed.func(parsed)


if __name__ == "__main__":
    main()