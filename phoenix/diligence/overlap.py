#!/usr/bin/env python3
"""Which open upstream PRs touch the same files - and the same functions - as our fixes?

The issue-number search misses PRs that name no issue or spell it differently
(#9265 fixed #5558's squeeze_acl() without naming it; #6844 says "GH-6843").
This compares what the code touches instead:

    python3 phoenix/diligence/overlap.py [slug ...]

For every open PR on FirebirdSQL/firebird it fetches the changed files and the
function names in its hunk headers, then lists, per fix, the PRs that share a
file and - stronger - a function. Writes overlap-<date>.json beside this script.
"""
import json, re, subprocess, sys, datetime, pathlib

REPO = pathlib.Path(__file__).resolve().parents[2]
HERE = pathlib.Path(__file__).parent
UP = "FirebirdSQL/firebird"

def sh(*a):
    return subprocess.run(a, cwd=REPO, capture_output=True, text=True).stdout

def funcs(diff):
    """Function names from hunk headers: '@@ ... @@ static int squeeze_acl(Acl& ...'."""
    out = set()
    for h in re.findall(r"^@@[^@]*@@ ?(.*)$", diff, re.M):
        m = re.search(r"([A-Za-z_][\w:~]*)\s*\(", h)
        if m:
            out.add(m.group(1).split("::")[-1])
    return out

def main():
    prs = json.loads(sh("gh", "pr", "list", "--repo", UP, "--state", "open", "--limit", "300",
                        "--json", "number,title,author,createdAt"))
    index = []
    for p in prs:
        d = sh("gh", "pr", "diff", str(p["number"]), "--repo", UP)
        files = set(re.findall(r"^\+\+\+ b/(\S+)", d, re.M))
        index.append({"n": p["number"], "title": p["title"][:90], "author": p["author"]["login"],
                      "created": p["createdAt"][:10], "files": sorted(files), "funcs": sorted(funcs(d))})
    gate = json.loads(sorted(HERE.glob("gate-*.json"))[-1].read_text())
    if len(sys.argv) > 1:
        gate = [g for g in gate if any(a in g["branch"] for a in sys.argv[1:])]
    out = []
    for g in gate:
        if g.get("error"):
            continue
        ours = set(g["files"])
        mine = funcs(sh("git", "diff", f"{g['base']}..origin/{g['branch']}"))
        hits = []
        for p in index:
            shared = ours & set(p["files"])
            if not shared:
                continue
            same_fn = sorted(mine & set(p["funcs"]))
            hits.append({**{k: p[k] for k in ("n", "title", "author", "created")},
                         "files": sorted(shared), "same_functions": same_fn})
        hits.sort(key=lambda h: (-len(h["same_functions"]), h["n"]))
        out.append({"branch": g["branch"], "issues": g["issues"], "overlaps": hits})
    day = datetime.date.today().isoformat()
    (HERE / f"overlap-{day}.json").write_text(json.dumps(out, indent=1))
    for o in out:
        strong = [h for h in o["overlaps"] if h["same_functions"]]
        if strong:
            print(o["branch"], "|", "; ".join(f'#{h["n"]} {h["author"]} {h["same_functions"]}' for h in strong[:4]))
    print(f"wrote overlap-{day}.json: {len(index)} open PRs, {len(out)} fixes")

if __name__ == "__main__":
    main()
