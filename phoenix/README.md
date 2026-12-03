# tina4-phoenix

A playground fork of [Firebird](https://github.com/FirebirdSQL/firebird). We try new ideas here, measure them, and only take the ones that hold up to the Firebird project as small, discussed contributions. It isn't a product fork, and it won't drift away from upstream on purpose.

## Why it exists

Firebird 6 already brings schemas (namespaces), tablespaces (separate files for tables and indexes) and a shared metadata cache. What's left of the original idea - namespace read/write segments, high concurrency, a small footprint - is narrower than it first looked, so we test it here before anybody writes a line of engine code for real.

The open questions are tracked in [NOTES.md](NOTES.md). Terms are explained in [GLOSSARY.md](GLOSSARY.md).

## Branches

- **`master`** mirrors upstream `master` and is never committed to directly. Sync it with `git fetch upstream && git push origin upstream/master:master`.
- **`phoenix`** is the default branch: upstream plus this `phoenix/` folder for notes, the benchmark and the triage log.
- **`exp/<idea>`** holds one experiment each, cut from `phoenix`.
- **`fix/<issue>`** is cut from `master` with none of the playground files on it, so it can go upstream as a pull request (PR) without cleaning.

## Working with upstream

The Firebird maintainers will act on AI-assisted work, but they've been blunt about long AI-written text. So every contribution from here follows the same rules:

- Say that AI helped, and a named person takes responsibility for the result.
- Open with a short summary in plain words; the evidence goes underneath it.
- Keep reproductions minimal and PRs small.
- Raise anything bigger than a bug fix on the firebird-devel list before opening a PR.
- A few strong issues beat a flood of them.
- Nothing is posted upstream until Andre has read it.

## Layout

- [`bench/`](bench) - Firebird 6 snapshot and Postgres 19 servers plus the writer-scaling benchmark
- [`triage/`](triage) - working through open upstream issues, oldest first
- [`NOTES.md`](NOTES.md) - research log, findings and the plan
- [`GLOSSARY.md`](GLOSSARY.md) - terms
