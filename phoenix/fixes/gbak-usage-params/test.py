"""Tests for gbak's usage text naming each switch's parameter (#4332).

    uv run --project phoenix/bench python phoenix/fixes/gbak-usage-params/test.py <engine root>

Runs the tree's own gbak with an unknown switch (which prints the usage) and checks each switch line.
Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
USAGE = subprocess.run([str(ROOT / "bin/gbak"), "-?"], capture_output=True, text=True, env=ENV)
TEXT = USAGE.stdout + USAGE.stderr

# switch as printed, parameter it must show (from gbak's own argument parsing in burp.cpp)
CASES = [
    ("-BU(FFERS)", "<n>"), ("-P(AGE_SIZE)", "<n>"), ("-FA(CTOR)", "<n>"), ("-PAR(ALLEL)", "<n>"),
    ("-PAS(SWORD)", "<password>"), ("-USER", "<name>"), ("-RO(LE)", "<role>"),
    ("-SE(RVICE)", "<service>"), ("-FE(TCH_PASSWORD)", "<file>"),
    ("-FIX_FSS_D(ATA)", "<charset>"), ("-FIX_FSS_M(ETADATA)", "<charset>"),
    ("-CRYPT", "<plugin>"), ("-KEYHOLDER", "<plugin>"), ("-KEYNAME", "<name>"),
    ("-SKIP_D(ATA)", "<regexp>"), ("-INCLUDE(_DATA)", "<regexp>"),
    ("-SKIP_SCHEMA_D(ATA)", "<regexp>"), ("-INCLUDE_SCHEMA_D(ATA)", "<regexp>"),
    # controls - already show theirs
    ("-MO(DE)", "<access>"), ("-VERBI(NT)", "<n>"), ("-Y", "<path>"), ("-REPLICA", "<mode>"),
]
# switches without a parameter must not gain one
NO_PARAM = ["-B(ACKUP_DATABASE)", "-E(XPAND)", "-G(ARBAGE_COLLECT)", "-I(NACTIVE)", "-V(ERIFY)", "-Z"]


def line_for(switch):
    for line in TEXT.splitlines():
        if line.strip().startswith(switch + " ") or line.strip() == switch:
            return line
    return ""


def main():
    failed = 0
    for switch, param in CASES:
        line = line_for(switch)
        ok = bool(re.match(rf"\s*{re.escape(switch)}\s+{re.escape(param)}\s", line))
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {switch:<24} {line.strip()[:80]!r}")
    for switch in NO_PARAM:
        line = line_for(switch)
        ok = bool(line) and "<" not in line.split(switch, 1)[1].split()[0]
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {switch:<24} {line.strip()[:80]!r}")
    total = len(CASES) + len(NO_PARAM)
    print(f"{total - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
