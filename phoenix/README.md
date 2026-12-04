# tina4-phoenix

A playground fork of [Firebird](https://github.com/FirebirdSQL/firebird). We try new ideas here, measure them, and only take the ones that hold up to the Firebird project as small, discussed contributions. It isn't a product fork, and it won't drift away from upstream on purpose.

## Why it exists

Firebird 6 already brings schemas (namespaces), tablespaces (separate files for tables and indexes) and a shared metadata cache. What's left of the original idea - namespace read/write segments, high concurrency, a small footprint - is narrower than it first looked, so we test it here before anybody writes a line of engine code for real.

The open questions are tracked in [NOTES.md](NOTES.md). Terms are explained in [GLOSSARY.md](GLOSSARY.md).

## Branches

- **`master`** mirrors upstream `master` and is never committed to directly. Sync it with `git fetch upstream && git branch -f master upstream/master && git push origin upstream/master:master`.
- **`phoenix`** is the default branch: upstream plus this `phoenix/` folder for notes, briefs, the build script, the benchmark and the triage log.
- **`triage/<n>`** holds one upstream issue each - its reproduction, output and draft comment - cut from `phoenix`.
- **`fix/<slug>`** holds one fix per root cause, cut from `master` with none of the playground files on it, so it can go upstream as a pull request (PR) without cleaning. Its brief lives in `fixes/<slug>.md`.
- **`next`** will carry `master` plus every fix branch merged, for testing the fixes together while their PRs wait.
- **`exp/<idea>`** holds one experiment each, cut from `phoenix`.

The fork's CI skips `phoenix`, `triage/**` and `exp/**`; a `fix/` branch gets the full upstream build on every platform.

## Working with upstream

The Firebird maintainers will act on AI-assisted work, but they've been blunt about long AI-written text. So every contribution from here follows the same rules:

- Say that AI helped, and a named person takes responsibility for the result.
- Open with a short summary in plain words; the evidence goes underneath it.
- Keep reproductions minimal and PRs small.
- Raise anything bigger than a bug fix on the firebird-devel list before opening a PR.
- A few strong issues beat a flood of them.
- Nothing is posted upstream until Andre has read it.
- No fix code until there's a brief for its root cause, and the tests fail on today's build before the fix goes in.
- One or two of our PRs open upstream at a time.

## Building from source

Run `phoenix/build/macos.sh /Users/mac/projects/tina4-phoenix-master` and Firebird will build in about four minutes, binaries in `gen/Release/firebird`, unit tests run at the end. It follows upstream's macOS recipe; on a newer Xcode vcpkg's libc++ port needs a local workaround, written up in [NOTES.md](NOTES.md) under "First build from source".

## Layout

- [`fixes/`](fixes) - one brief per root cause, read before any fix code
- [`PRS.md`](PRS.md) - every fix on its way upstream, from fork CI to merged; `prs.sh` checks the live state
- [`triage/`](triage) - working through open upstream issues, oldest first
- [`build/`](build) - the macOS build script
- [`bench/`](bench) - Firebird 6 snapshot and Postgres 19 servers plus the writer-scaling benchmark
- [`NOTES.md`](NOTES.md) - research log, findings and the plan
- [`GLOSSARY.md`](GLOSSARY.md) - terms
