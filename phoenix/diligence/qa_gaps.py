#!/usr/bin/env python3
"""Triaged issues that upstream has fixed (or that no longer reproduce) and that
firebird-qa has no test for - candidates for a firebird-qa test of our own.

    python3 phoenix/diligence/qa_gaps.py

Reads phoenix/triage/LOG.md for rows marked Fixed / Can't reproduce, looks up each
issue's old tracker number ([CORExxxx] in its title), and checks firebird-qa for
tests/**/gh_<n>_test.py, core_<m>_test.py, or a test whose ID/ISSUE header names it.
Writes qa-gaps-<date>.md beside this script.
"""
import json, re, subprocess, datetime, pathlib

REPO = pathlib.Path(__file__).resolve().parents[2]
QA = pathlib.Path.home() / "projects/firebird-qa/tests"
rows = []
for line in (REPO / "phoenix/triage/LOG.md").read_text().splitlines():
    # The batch tables don't share a column layout: find the issue and the verdict anywhere in the row.
    m = re.match(r"\| \[#(\d+)\]\([^)]*\) ([^|]*)\|", line)
    k = re.search(r"\*\*(Fixed|Can't reproduce)\b", line)
    if m and k:
        rows.append((m.group(1), m.group(2).strip(), k.group(1), ""))
# One pass over firebird-qa: names and header mentions
names, mentions = set(), {}
for f in QA.rglob("*_test.py"):
    names.add(f.stem)
    head = f.read_text(errors="ignore")[:1500]
    for n in re.findall(r"issues/(\d+)", head):
        mentions.setdefault(n, []).append(str(f.relative_to(QA.parent)))
    for n in re.findall(r"CORE-?(\d+)", head):
        mentions.setdefault("CORE" + n, []).append(str(f.relative_to(QA.parent)))
out = []
for n, title, kind, note in rows:
    r = subprocess.run(["gh", "issue", "view", n, "--repo", "FirebirdSQL/firebird", "--json", "title,state"],
                       capture_output=True, text=True)
    info = json.loads(r.stdout) if r.returncode == 0 else {}
    core = re.search(r"CORE-?(\d+)", info.get("title", ""))
    have = [f"gh_{n}_test"] if f"gh_{n}_test" in names else []
    if core and f"core_{core.group(1)}_test" in names:
        have.append(f"core_{core.group(1)}_test")
    have += mentions.get(n, []) + (mentions.get("CORE" + core.group(1), []) if core else [])
    out.append((n, title, kind, info.get("state", "?"), core.group(1) if core else "", sorted(set(have)), note))
# Issues we fixed ourselves get their firebird-qa test through the gate - leave them out here.
gate = json.loads(sorted((REPO / "phoenix/diligence").glob("gate-*.json"))[-1].read_text())
ours = {i for g in gate for i in g.get("issues", [])}
out = [o for o in out if o[0] not in ours]
gaps = [o for o in out if not o[5]]
day = datetime.date.today().isoformat()
lines = [f"# firebird-qa gaps - {day}", "",
         f"{len(out)} triaged issues are fixed upstream or no longer reproduce; {len(gaps)} have no firebird-qa test we can find "
         "(by file name gh_<n>/core_<m>, or a test header naming the issue). Each is a candidate for a test built from our triage script.", "",
         "| Issue | Title | Triage | Issue state | Old tracker |", "|---|---|---|---|---|"]
for n, title, kind, state, core, have, note in gaps:
    lines.append(f"| [#{n}](https://github.com/FirebirdSQL/firebird/issues/{n}) | {title[:70]} | {kind} | {state} | {('CORE-' + core) if core else '-'} |")
lines += ["", "## Already covered", ""] + [f"- #{n}: {', '.join(have)}" for n, _, _, _, _, have, _ in out if have]
(REPO / f"phoenix/diligence/qa-gaps-{day}.md").write_text("\n".join(lines) + "\n")
print(f"{len(out)} fixed/can't-reproduce issues, {len(gaps)} without a firebird-qa test")
