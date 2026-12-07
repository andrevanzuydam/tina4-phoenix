#!/usr/bin/env python3
"""The triaged issues that could be closed: upstream fixed them or they no longer
reproduce, and they're still open. For each: our close-out comment (posted? link),
anything said on the issue since, and whether firebird-qa has a test.

    python3 phoenix/diligence/closeable.py      -> closeable-<date>.md and .json
"""
import json, re, subprocess, datetime, pathlib

REPO = pathlib.Path(__file__).resolve().parents[2]
HERE = pathlib.Path(__file__).parent
ME = "andrevanzuydam"
gaps = (HERE / f"qa-gaps-{datetime.date.today().isoformat()}.md").read_text()
covered = set(re.findall(r"^- #(\d+):", gaps, re.M))
gate = json.loads(sorted(HERE.glob("gate-*.json"))[-1].read_text())
ours = {i for g in gate for i in g.get("issues", [])}
rows = []
for line in (REPO / "phoenix/triage/LOG.md").read_text().splitlines():
    m = re.match(r"\| \[#(\d+)\]\([^)]*\) ([^|]*)\|", line)
    k = re.search(r"\*\*(Fixed|Can't reproduce)\b", line)
    if m and k and m.group(1) not in ours:
        rows.append((m.group(1), m.group(2).strip(), k.group(1), line))
out = []
for n, title, kind, line in rows:
    r = subprocess.run(["gh", "issue", "view", n, "--repo", "FirebirdSQL/firebird", "--json", "state,comments,labels"],
                       capture_output=True, text=True)
    if r.returncode:
        continue
    j = json.loads(r.stdout)
    if j["state"] != "OPEN":
        continue
    cs = j["comments"]
    mine = [c for c in cs if c["author"]["login"] == ME]
    after = [c for c in cs if mine and c["createdAt"] > mine[0]["createdAt"] and c["author"]["login"] != ME]
    out.append({"n": n, "title": title, "kind": kind, "qa_test": n in covered,
                "our_comment": mine[0]["url"] if mine else None, "our_date": mine[0]["createdAt"][:10] if mine else None,
                "replies": [f'{c["author"]["login"]} {c["createdAt"][:10]}: {c["body"][:140]}'.replace("\n", " ") for c in after],
                "labels": [l["name"] for l in j.get("labels", [])]})
day = datetime.date.today().isoformat()
(HERE / f"closeable-{day}.json").write_text(json.dumps(out, indent=1))
posted = [o for o in out if o["our_comment"]]
replied = [o for o in posted if o["replies"]]
lines = [f"# Issues that could be closed - {day}", "",
         f"{len(out)} triaged issues are still open although upstream fixed them or they no longer reproduce. "
         f"Our close-out comment is posted on {len(posted)}, {len(replied)} of those have a reply since; "
         f"{sum(1 for o in out if not o['qa_test'])} have no firebird-qa test.", "",
         "| Issue | Triage | Our comment | Replies since | firebird-qa test |", "|---|---|---|---|---|"]
for o in out:
    lines.append(f"| [#{o['n']}](https://github.com/FirebirdSQL/firebird/issues/{o['n']}) {o['title'][:55]} | {o['kind']} | "
                 f"{('[' + o['our_date'] + '](' + o['our_comment'] + ')') if o['our_comment'] else 'not posted'} | "
                 f"{len(o['replies']) or ''} | {'yes' if o['qa_test'] else '**no**'} |")
if replied:
    lines += ["", "## Replies since our comment", ""] + [f"- #{o['n']}: " + " / ".join(o["replies"])[:400] for o in replied]
(HERE / f"closeable-{day}.md").write_text("\n".join(lines) + "\n")
print(lines[2])
