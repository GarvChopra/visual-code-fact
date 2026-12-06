#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p /logs/verifier

cd /app
cp "${SCRIPT_DIR}/test_feature.py" /app/tests/test_harbor_feature.py

python3 - "${SCRIPT_DIR}/fail_to_pass.json" "${SCRIPT_DIR}/pass_to_pass.json" <<'PYEOF'
import json
import pathlib
import subprocess
import sys

f2p_path = pathlib.Path(sys.argv[1])
p2p_path = pathlib.Path(sys.argv[2])
reward_path = pathlib.Path("/logs/verifier/reward.txt")

fail_to_pass = json.loads(f2p_path.read_text())
pass_to_pass = json.loads(p2p_path.read_text())

# 1. Run all existing regression tests; any failure forces reward = 0.0
reg_cmd = ["pytest", "-q", *pass_to_pass]
reg_proc = subprocess.run(reg_cmd, cwd="/app")
if reg_proc.returncode != 0:
    reward_path.write_text("0.0\n")
    sys.exit(0)

# 2. Evaluate feature tests individually to compute exact passing share
passed = 0
total = len(fail_to_pass)
for nodeid in fail_to_pass:
    proc = subprocess.run(["pytest", "-q", nodeid], cwd="/app")
    if proc.returncode == 0:
        passed += 1

reward = 1.0 if (total > 0 and passed == total) else (passed / total if total > 0 else 0.0)
reward_path.write_text(f"{reward:.4f}".rstrip("0").rstrip(".") + ("\n" if reward not in (0.0, 1.0) else ""))
if reward == 0.0:
    reward_path.write_text("0.0\n")
elif reward == 1.0:
    reward_path.write_text("1.0\n")
PYEOF