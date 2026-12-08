#!/usr/bin/env python3
"""Upstream gate, steps 2 and the cheap half of 3, over every fix in PRS.md.

For each fix row: is there an upstream PR for its issues (open or closed), what state
the issues are in and whether anybody commented since we triaged, does the branch
still merge clean on upstream/master, and has upstream touched the same files since
the branch's base. Writes gate-<date>.json and gate-<date>.md beside this script.
"""
import json, re, subprocess, sys, time, datetime, pathlib

REPO = pathlib.Path(__file__).resolve().parents[2]
UP = "FirebirdSQL/firebird"
OURS = "andrevanzuydam"

def sh(*a, check=True):
    r = subprocess.run(a, cwd=REPO, capture_output=True, text=True)
    if check and r.returncode:
        raise RuntimeError(f"{a}: {r.stderr.strip()}")
    return r.stdout.strip()

def gh_json(*a):
    for attempt in range(5):
        r = subprocess.run(["gh", *a], capture_output=True, text=True)
        if r.returncode == 0:
            return json.loads(r.stdout or "null")
        if "rate limit" in r.stderr.lower():
            time.sleep(30 * (attempt + 1)); continue
        return {"error": r.stderr.strip()[:200]}
    return {"error": "rate limited"}

def rows():
    for line in (REPO / "phoenix/PRS.md").read_text().splitlines():
        m = re.search(r"`(fix/[^`]+)`", line)
        if not line.startswith("|") or not m:
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        issues = sorted(set(re.findall(r"#(\d{3,5})", cells[1])))
        name = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", cells[0])
        yield {"fix": name, "branch": m.group(1), "issues": issues,
               "state": re.sub(r"\*", "", cells[-1])[:160], "upstream_pr_cell": cells[-2][:120]}

def check(row):
    b = row["branch"]
    ref = f"origin/{b}"
    out = dict(row)
    try:
        tip = sh("git", "rev-parse", ref)
    except RuntimeError:
        out["error"] = "branch not on origin"; return out
    base = sh("git", "merge-base", ref, "upstream/master")
    files = sh("git", "diff", "--name-only", f"{base}..{tip}").splitlines()
    stat = sh("git", "diff", "--shortstat", f"{base}..{tip}")
    out.update(tip=tip[:10], base=base[:10], files=files, shortstat=stat,
               commits=int(sh("git", "rev-list", "--count", f"{base}..{tip}")))
    mt = subprocess.run(["git", "merge-tree", "--write-tree", "upstream/master", tip],
                        cwd=REPO, capture_output=True, text=True)
    out["merges_clean"] = mt.returncode == 0
    if mt.returncode:
        out["conflicts"] = [l.split("\t")[-1] for l in mt.stdout.splitlines()[1:] if "\t" in l][:10]
    touched = sh("git", "log", "--format=%h %s", f"{base}..upstream/master", "--", *files) if files else ""
    out["upstream_touched_same_files"] = touched.splitlines()[:8]
    # upstream PRs naming the issues, by anybody
    prs = {}
    for n in row["issues"]:
        res = gh_json("pr", "list", "--repo", UP, "--state", "all", "--search", f"{n} in:title,body",
                      "--json", "number,title,body,state,author,url", "--limit", "20")
        time.sleep(2.2)
        if isinstance(res, list):
            for p in res:
                if re.search(rf"(#|issues/|GH-|CORE-){n}\b", p["title"] + " " + (p.get("body") or ""), re.I):
                    prs[p["number"]] = {"n": p["number"], "state": p["state"], "author": p["author"]["login"],
                                        "title": p["title"][:110], "ours": p["author"]["login"] == OURS}
        else:
            out.setdefault("errors", []).append(f"pr search #{n}: {res.get('error')}")
    out["upstream_prs"] = sorted(prs.values(), key=lambda p: p["n"])
    issues = []
    for n in row["issues"]:
        res = gh_json("issue", "view", n, "--repo", UP, "--json", "state,stateReason,title,comments,closedAt")
        if isinstance(res, dict) and "error" not in res:
            cs = res.get("comments", [])
            last = cs[-1] if cs else None
            issues.append({"n": n, "state": res["state"], "reason": res.get("stateReason"),
                           "title": res["title"][:100], "comments": len(cs),
                           "last_comment": f'{last["author"]["login"]} {last["createdAt"][:10]}' if last else None,
                           "others_since_12_01": sum(1 for c in cs if c["createdAt"] >= "2026-12-01" and c["author"]["login"] != OURS)})
        else:
            issues.append({"n": n, "error": str(res)[:120]})
    out["issue_state"] = issues
    return out

def main():
    sh("git", "fetch", "-q", "origin")
    sh("git", "fetch", "-q", "upstream", "master")
    todo = list(rows())
    if len(sys.argv) > 1:
        todo = [r for r in todo if any(a in r["branch"] for a in sys.argv[1:])]
    results = []
    for i, r in enumerate(todo, 1):
        print(f"[{i}/{len(todo)}] {r['branch']}", flush=True)
        results.append(check(r))
    day = datetime.date.today().isoformat()
    here = pathlib.Path(__file__).parent
    (here / f"gate-{day}.json").write_text(json.dumps(results, indent=1))
    print(f"wrote gate-{day}.json ({len(results)} fixes)")

if __name__ == "__main__":
    main()
