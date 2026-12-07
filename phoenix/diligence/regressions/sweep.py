#!/usr/bin/env python3
"""Regression sweep: run every phoenix/fixes/<slug>/test.py on 5.0.4 and on master, and flag the cases
that pass on 5.0 and fail on master - candidates for a 6.0 regression.

    python3 phoenix/diligence/regressions/sweep.py [slug ...]

Engines: R504 (a copy of a 5.0.4 build) and MASTER (phoenix-slots/m, today's upstream base). Each test.py
prints `ok   <case>` / `FAIL <case>` lines (our convention) and takes the engine root. A test made for a
6.0-only feature fails on 5.0 for the wrong reason - those show as "5.0 fails", not as regressions.
Writes sweep-<date>.json and sweep-<date>.md beside this script.
"""
import json, re, subprocess, sys, datetime, pathlib

REPO = pathlib.Path(__file__).resolve().parents[3]
ENGINES = {"5.0.4": "/Users/mac/projects/phoenix-engines/r504",
           "master": "/Users/mac/projects/phoenix-slots/m/gen/Release/firebird"}
HERE = pathlib.Path(__file__).parent

def run(test, root):
    env = {k: v for k, v in __import__("os").environ.items() if k != "FIREBIRD_BOOT_BUILD"}
    try:
        r = subprocess.run(["uv", "run", "-q", "--project", str(REPO / "phoenix/bench"), "python", str(test), root],
                           cwd=REPO, capture_output=True, text=True, timeout=600, env=env)
        out = r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        return {"error": "timeout"}
    cases = {}
    for line in out.splitlines():
        m = re.match(r"^(ok|FAIL)\s+([^:]+?)(?::|$)", line.strip())
        if m:
            cases[m.group(2).strip()] = m.group(1)
    return {"cases": cases, "tail": out[-400:] if not cases else ""}

def main():
    tests = sorted((REPO / "phoenix/fixes").glob("*/test.py"))
    if len(sys.argv) > 1:
        tests = [t for t in tests if t.parent.name in sys.argv[1:]]
    results = []
    for i, t in enumerate(tests, 1):
        print(f"[{i}/{len(tests)}] {t.parent.name}", flush=True)
        res = {name: run(t, root) for name, root in ENGINES.items()}
        a, b = res["5.0.4"].get("cases", {}), res["master"].get("cases", {})
        regress = sorted(c for c in a if a[c] == "ok" and b.get(c) == "FAIL")
        results.append({"slug": t.parent.name, "regressions": regress,
                        "only_50_fails": sorted(c for c in b if b[c] == "ok" and a.get(c) == "FAIL"),
                        "both_fail": sorted(c for c in a if a[c] == "FAIL" and b.get(c) == "FAIL"),
                        "errors": {k: v.get("error") or (v.get("tail") and "no cases parsed") for k, v in res.items()
                                   if v.get("error") or not v.get("cases")}})
    day = datetime.date.today().isoformat()
    (HERE / f"sweep-{day}.json").write_text(json.dumps(results, indent=1))
    lines = [f"# Regression sweep - {day}", "", "Every `phoenix/fixes/*/test.py` on 5.0.4 and on master `427c899009`. **Regression candidate** = a case that passes on 5.0.4 and fails on master. Each candidate still needs confirming (is the case about a 6.0 change by design?) and a bisect before it's reported.", "",
             "| Fix | Regression candidates (5.0 ok, master FAIL) | Fails on both (the bug) | Errors |", "|---|---|---|---|"]
    for r in results:
        lines.append(f"| `{r['slug']}` | {', '.join(r['regressions']) or ''} | {len(r['both_fail'])} | {'; '.join(f'{k}: {v}' for k, v in r['errors'].items())} |")
    (HERE / f"sweep-{day}.md").write_text("\n".join(lines) + "\n")
    cand = [r for r in results if r["regressions"]]
    print(f"done: {len(results)} fixes, {len(cand)} with regression candidates: " + ", ".join(r["slug"] for r in cand))

if __name__ == "__main__":
    main()
