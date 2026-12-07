#!/usr/bin/env python3
"""Upstream gate step 5 over every fix: the metrics client and Carbonah lint on each
fix's changed C/C++ files, base against tip, in scratch folders (nothing lands in the tree).

Reports per fix: LOC, total and worst complexity, offenders that are new or worse with
the fix, and Carbonah findings before and after. Writes metrics-<date>.json.
"""
import json, re, subprocess, sys, tempfile, datetime, pathlib

REPO = pathlib.Path(__file__).resolve().parents[2]
EXT = (".cpp", ".c", ".h", ".hpp", ".cc")

def sh(*a):
    return subprocess.run(a, cwd=REPO, capture_output=True, text=True)

def snapshot(rev, files, d):
    d.mkdir(parents=True)
    for f in files:
        r = sh("git", "show", f"{rev}:{f}")
        if r.returncode == 0:
            (d / f.replace("/", "__")).write_text(r.stdout)

def measure(d):
    if not any(d.iterdir()):
        return None
    m = subprocess.run(["tina4", "metrics", "--path", str(d), "--no-history", "--json"], capture_output=True, text=True)
    try:
        j = json.loads(m.stdout)
    except json.JSONDecodeError:
        return {"error": m.stderr[-300:]}
    c = subprocess.run(["carbonah", "lint", str(d), "--output", "json"], capture_output=True, text=True)
    try:
        cj = json.loads(c.stdout)
        findings = cj.get("findings", cj) if isinstance(cj, dict) else cj
        carbon = [f"{x.get('code') or x.get('rule')}: {x.get('file','').split('/')[-1]} {x.get('message','')[:80]}" for x in findings]
    except (json.JSONDecodeError, AttributeError):
        carbon = ["unreadable: " + (c.stdout or c.stderr)[:200]]
    fm = j["file_metrics"]
    # offender identity without line numbers: kind, file and (for complexity) the function; value = score
    offs = {}
    for o in j["offenders"]:
        if o["kind"] == "duplication":
            continue
        fn = o["detail"].split(" - ")[0] if o["kind"] == "complexity" else ""
        offs[f'{o["kind"]}|{o["file"]}|{fn}'] = o.get("score", 0)
    dup = j["summary"].get("duplicate_lines", 0)
    return {"loc": sum(f["loc"] for f in fm), "complexity": sum(f["complexity"] for f in fm),
            "worst": max((f["complexity"] for f in j["most_complex_functions"]), default=0),
            "parse_health": min((f.get("parse_health", 1) for f in fm), default=1),
            "offenders": offs, "duplicate_lines": dup, "carbonah": carbon}

def main():
    gate = json.loads(sorted((REPO / "phoenix/diligence").glob("gate-*.json"))[-1].read_text())
    if len(sys.argv) > 1:
        gate = [g for g in gate if any(a in g["branch"] for a in sys.argv[1:])]
    out = []
    for i, g in enumerate(gate, 1):
        files = [f for f in g.get("files", []) if f.endswith(EXT)]
        print(f"[{i}/{len(gate)}] {g['branch']} ({len(files)} C/C++ files)", flush=True)
        rec = {"branch": g["branch"], "files": files}
        if files:
            with tempfile.TemporaryDirectory() as t:
                t = pathlib.Path(t)
                snapshot(g["base"], files, t / "base"); snapshot(g["tip"], files, t / "fix")
                b, f = measure(t / "base"), measure(t / "fix")
            rec["base"], rec["fix"] = b, f
            if b and f and "error" not in b and "error" not in f:
                bo, fo = b["offenders"], f["offenders"]
                rec["new_or_worse_offenders"] = sorted(f"{k} {bo.get(k, '-')}->{v}" for k, v in fo.items()
                                                       if v > bo.get(k, -1) and not k.startswith(("large_file", "too_many_functions", "low_maintainability", "no_test_reference")) or (k not in bo))
                rec["gone_offenders"] = sorted(k for k in bo if k not in fo)
                rec["new_carbonah"] = sorted(set(f["carbonah"]) - set(b["carbonah"]))
                rec["delta"] = {k: f[k] - b[k] for k in ("loc", "complexity", "worst", "duplicate_lines")}
            elif f and not b:
                rec["new_files_only"] = True
                rec["new_or_worse_offenders"] = f.get("offenders", [])
                rec["new_carbonah"] = f.get("carbonah", [])
        out.append(rec)
    day = datetime.date.today().isoformat()
    (REPO / f"phoenix/diligence/metrics-{day}.json").write_text(json.dumps(out, indent=1))
    print(f"wrote metrics-{day}.json ({len(out)} fixes)")

if __name__ == "__main__":
    main()
