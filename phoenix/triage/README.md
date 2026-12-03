# Issue triage

We work through open upstream issues from oldest to newest. Each one gets checked against the current Firebird 6 snapshot, and the result lands in [LOG.md](LOG.md).

## Branches

- **`phoenix`** holds the shared tools (`run.sh`, `fb.py`) and the index, `LOG.md`.
- **`triage/<n>`** is cut from `phoenix` for each issue we touch. It adds one folder, `phoenix/triage/issues/<n>/`, with the script (`repro.sql`, `repro.sh` or `repro.py`), its output (`repro.out`) and the draft comment (`DRAFT.md`) or, where we don't comment, `NOTES.md`.
- **`fix/<n>`** is cut from `master` when an issue gets a code fix, so it can go upstream as it is.

## What happens to each issue

- **A bug with a reproduction** will be run on the snapshot. If it still fails, the draft confirms it with the smallest script that shows it. If it doesn't, the draft says which build it passed on, so a maintainer can close it.
- **A bug without a reproduction** will get one built from the description if that's possible; otherwise it's marked as needing information and left alone.
- **A feature request** will be checked against the docs, the release notes and the source. If it has shipped, the draft names the version and the syntax. If it hasn't, we don't comment - design talk belongs on firebird-devel, not in a twenty-year-old ticket.

## Rules for drafts

- Two or three sentences of summary first, written plainly.
- The build tested: `6.0.0.2535-d361290` (SuperServer, macOS arm64) unless the draft says otherwise.
- The script and its output underneath.
- A line saying AI helped with the check and a person reviewed it.
- Nothing is posted until Andre has read it.

## Running a script against the snapshot

```bash
phoenix/bench/scripts/fb6.sh start
phoenix/triage/run.sh phoenix/triage/issues/<n>/repro.sql     # SQL through isql
phoenix/triage/issues/<n>/repro.sh                            # shell (gbak, gsec, gpre)
(cd phoenix/bench && uv run python ../triage/issues/<n>/repro.py)   # Python driver
```
