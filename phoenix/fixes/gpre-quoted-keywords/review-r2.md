# Review r2 - gpre quoted keywords (issue 791)

Fresh independent reviewer, 2026-12-09, given only the diff at `ffeafd3e1f` (`upstream/master..HEAD -- src`), the issue, `test.sh`, `epp-sweep.sh` and the draft firebird-qa test `gh_791_test.py`, with the engines `g791-m` (master `52d10d4ff8`) and `g791-fix` to run. Its work files were in the session scratchpad and aren't kept.

**Verdict: merge after fixes**

## What it measured

- test.sh, embedded: master 18 pass / 28 fail, fix 46 pass, 1 known. epp-sweep: build flags byte-identical through gpre and gpre_boot; dialect 3 only fewer errors.
- 35 probes of its own. Improvements: `UPDATE W SET S = 'USER'` and DDL `DEFAULT 'USER'` compiled to `blr_user_name` on master, now text; `'('` as a literal now works; no `-sql_dialect` switch with a dialect 3 database (the issue's own case), `-e`, dialect 2 `'COUNT'`. Byte-identical: `';'`, `'||'`, `'*'`, an introducer `_ISO8859_1 'NULL'`, GDML STORE/WITH literals, quoted cursor `"SELECT"`, `FROM "DATABASE"`, a literal that names a relation, all of dialect 1.
- Dropping the `MSC_match` guard is safe: homonyms behind a keyword head carry no collision chain.

## Findings

| # | Class | Where | Finding |
|---|---|---|---|
| G1 | should-fix | `gpre.cpp:2200` | A single-quoted token that names a context or relation still resolves to it in dialect 3: `FOR X IN T WITH X.S = 'X'` and `'X'` as a char literal inside `FOR X` fail with "expected dot after context variable", on both builds. Look up only `tok_dblquoted` in dialects 2/3 (dialect 1 never looks any quoted token up), or list them as known. |
| G2 | nit (pre-existing) | `par.cpp` | Dialect 2: a C string naming a relation loops forever on "Ambiguous use of double quotes in dialect 2" (master too, for `"W"`, `"ORDER"`); with the patch `"DATABASE"` joins them when a table DATABASE exists. Its own issue. |
| G3 | note | - | Pre-existing, unchanged: `gpre_meta.epp` with `-sql_dialect 3` loops at line 1347; `DELETE FROM W "ORDER"` fails when a relation ORDER exists (`sql.cpp:2620`); `CHARACTER SET "NONE"` rejected. COBOL/Ada not built here. |
| G4 | should-fix | `test.sh` | Add dialect 2, no `-sql_dialect` with a dialect 3 database, `UPDATE ... 'USER'`, DDL `DEFAULT 'USER'`, `'('`, and the single-quoted context cases. Nits: header says clang; default server is local. |
| G5 | nit | `epp-sweep.sh` | A run stopped by the 60 s alarm still gets diffed; mark exit 142 inconclusive. |
| G6 | should-fix | `gh_791_test.py:73-74` | DSN: with no host this builds `/3050:<path>`. Use `host/port:path`, `host:path` or the bare path (the `fp_helpers.svc_mngr` pattern). |
| G7 | should-fix | `gh_791_test.py:81` | No timeout on `subprocess.run`; gpre can loop forever. |
| G8 | should-fix | `gh_791_test.py:78-80` | Skip when gpre isn't installed instead of FileNotFoundError; `act.bin_dir` is cleaner. |
| G9 | nit | `gh_791_test.py` | Credentials fine; Windows path inside `COMPILETIME '...'` fine; it doesn't check that `"COUNT"` compiled as the field (no error is enough to go red). |
| G10 | nit | `gpre.cpp:2205-2208` | The comment reads as bug history; one line for the rule plus the chain fact. The old comment above still says "Don not lookup" and "If the dialect is 1" though dialect 2 looks up too. |
