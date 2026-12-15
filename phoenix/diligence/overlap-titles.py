#!/usr/bin/env python3
"""Pass 1 of the backlog review: for every fix in PRS.md not yet posted, is the issue
still open, has anyone else a PR for it, and does an upstream commit name it?"""
import json, re, subprocess, time, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
rows = [l for l in (ROOT / "phoenix/PRS.md").read_text().splitlines() if l.startswith("| [")]
def gh(*a):
    for _ in range(4):
        r = subprocess.run(["gh", *a], capture_output=True, text=True)
        if r.returncode == 0: return r.stdout
        time.sleep(5)
    return None
def git(*a): return subprocess.run(["git", "-C", str(ROOT), *a], capture_output=True, text=True).stdout
out = []
for l in rows:
    cells = [c.strip() for c in l.strip("|").split("|")]
    name, issues, branch, state = cells[0], cells[1], cells[2], cells[-1]
    if re.search(r"posted|merged|done|in review", state, re.I): continue
    slug = re.search(r"`(fix/[^`]+)`", branch); slug = slug.group(1) if slug else "?"
    tip = re.search(r"\(`([0-9a-f]{7,})`", branch); tip = tip.group(1) if tip else None
    nums = re.findall(r"#(\d{3,4})", issues)
    title = re.sub(r"\]\(.*", "", name.lstrip("["))
    notes = []
    for n in nums:
        st = gh("issue", "view", n, "-R", "FirebirdSQL/firebird", "--json", "state,closedAt,stateReason")
        if st:
            j = json.loads(st)
            if j["state"] != "OPEN": notes.append(f"#{n} {j['state']} {j.get('stateReason','')} {(j.get('closedAt') or '')[:10]}")
        prs = gh("search", "prs", "--repo", "FirebirdSQL/firebird", f"{n}", "--json", "number,author,state,title", "--limit", "20")
        if prs:
            for p in json.loads(prs):
                if p["author"]["login"] == "andrevanzuydam": continue
                if re.search(rf"(#|GH-|gh-){n}\b", p["title"]) or str(n) in p["title"]:
                    notes.append(f"PR #{p['number']} by {p['author']['login']} {p['state']}: {p['title'][:60]}")
        base = git("merge-base", tip, "upstream/master").strip() if tip else ""
        if base:
            hits = git("log", "--oneline", f"{base}..upstream/master", f"--grep=#{n}\\b", "-E")
            for h in hits.splitlines(): notes.append(f"master commit {h[:80]}")
    behind = git("rev-list", "--count", f"{git('merge-base', tip, 'upstream/master').strip()}..upstream/master").strip() if tip else "?"
    out.append((title, ",".join("#"+n for n in nums) or "-", slug, tip or "?", behind, "; ".join(notes) or "clear"))
    print(f"{title[:55]:55} {','.join(nums):14} behind {behind:>4}  {'; '.join(notes) or 'clear'}", flush=True)
Path(__file__).with_name("overlap-latest.json").write_text(json.dumps(out, indent=1))
