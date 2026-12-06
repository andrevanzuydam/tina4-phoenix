"""Tests that nbackup's header names its authors without the dead e-mail addresses (#6470).

    uv run --project phoenix/bench python phoenix/fixes/nbackup-header-email/test.py <engine root>

Runs the tree's own nbackup with no options and reads the header it prints. The header gave
skidder@bssys.com, which no longer takes mail, and sean@broadviewsoftware.com from the same era.
The names and the credit lines stay. Exit code = failed cases.
"""
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}

out = subprocess.run([str(ROOT / "bin/nbackup")], capture_output=True, text=True, env=ENV)
text = out.stdout + out.stderr
CASES = [
    ("6470-no-bssys-address", "bssys.com" not in text),
    ("no-broadview-address", "broadviewsoftware.com" not in text),
    # unchanged
    ("names-kept", "Sean Leyne" in text and "Nickolay Samofatov" in text),
    ("funding-line-kept", "grant from BroadView Software" in text),
    ("usage-still-printed", "Usage: nbackup <options>" in text),
]
failed = 0
for name, ok in CASES:
    failed += not ok
    print(f"{'ok  ' if ok else 'FAIL'} {name}")
print(f"{len(CASES) - failed}/{len(CASES)} passed")
sys.exit(failed)
