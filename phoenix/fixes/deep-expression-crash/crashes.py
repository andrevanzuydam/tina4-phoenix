"""Summarise macOS crash reports from one engine tree: where each stack overflow recursed.

    python3 phoenix/fixes/deep-expression-crash/crashes.py <engine root> [since HH:MM]

Matches reports to the engine by its libEngine14.dylib UUID; prints, per report, the
recursing function (the most frequent frame on the crashed thread) and the frame that
entered the recursion.
"""
import json, subprocess, sys
from collections import Counter
from pathlib import Path

root = Path(sys.argv[1])
since = sys.argv[2] if len(sys.argv) > 2 else ""
uuid = subprocess.run(["dwarfdump", "--uuid", str(root / "plugins/libEngine14.dylib")],
                      capture_output=True, text=True).stdout.split()[1].lower()
seen = Counter()
for f in sorted(Path.home().glob("Library/Logs/DiagnosticReports/firebird-*.ips")):
    head, body = f.read_text().split("\n", 1)
    d = json.loads(body)
    if not any(str(i.get("uuid", "")).lower() == uuid for i in d.get("usedImages", [])):
        continue
    if since and json.loads(head).get("timestamp", "")[11:16] < since:
        continue
    th = next(t for t in d["threads"] if t.get("triggered"))
    names = [fr.get("symbol", "?").replace("(anonymous namespace)::", "").split("(")[0] for fr in th["frames"]]
    top = Counter(names).most_common(1)[0][0]
    entry = next((n for n in names if n != top and names.index(n) > names.index(top)), "?")
    seen[(top, entry)] += 1
for (top, entry), n in seen.most_common():
    print(f"{n:3}  {top}  <- {entry}")
