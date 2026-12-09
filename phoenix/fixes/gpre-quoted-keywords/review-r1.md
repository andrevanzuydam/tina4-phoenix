# Review r1 - gpre quoted keywords (issue 791)

Independent reviewer, 2026-12-09. Given only the diff (`182205ff3e..6c2136c3f3`), the issue text and `test.sh` / `epp-baseline.sh`, with read access to the merged tree (`0dedc2d758`) and the two Release builds. Its work files were in the session scratchpad and aren't kept.

**Verdict: merge after fixes**

## What it measured

- Root cause right; the scanner is the place. Skipping past keyword homonyms is needed, not just clearing `tok_keyword`, because `sqe.cpp:272` refuses an alias whose symbol is a keyword.
- The bug is wider than the PR says. On master, dialect 3: `INSERT ... VALUES (9, 'NULL')` compiles to `blr_null`, `'USER'` to `blr_user_name` (silently wrong data); `'DATE'`, `'TIME'`, `'TIMESTAMP'` literals fail in SQL and GDML ("conversion error: illegal string literal", `exp.cpp:352`); `VALUES ('VALUE')`, `('COUNT')`, `('MAX')`, `('SELECT')` fail; a C char literal `'{'` at file scope corrupts the generated C. All fixed by the patch.
- 30 cases compared master against patched in dialects 1, 2, 3 and 3 with `-e`: dialect 1 identical; dialects 2 and 3 every difference is master error -> patched ok, or wrong BLR -> right BLR. Nothing that worked on master changed.
- "Keywords come first" holds for the chain head; `NO_WAIT` is in the keyword table twice, so a non-keyword can sit between two keyword entries. The `while` copes.

## Findings

| # | Class | Where | Finding |
|---|---|---|---|
| F1 | should-fix | `msc.cpp:286-289` | The `MSC_match` guard looks like dead code after the scanner change (theory). Add a test that fails without it, or drop it and the include. |
| F2 | should-fix | `test.sh` | Missing: `'NULL'`/`'USER'` read back, `'DATE'`/`'TIME'`/`'TIMESTAMP'`, the `'{'` char literal, GDML in dialect 3, a quoted keyword-named table, dialect 2, `-e`. Four "fails today" cases pass on master (mislabelled). Needs a server on 3056, clang and macOS rpath. |
| F3 | should-fix | `epp-baseline.sh` | The engine `.epp` files are preprocessed without `-sql_dialect`, i.e. dialect 1, where the change is a no-op. Say so. |
| F4 | should-fix (scope) | `par.cpp:133` | `printf("%s\n", "X")` inside `FOR X IN T ... END_FOR` fails in dialect 3 on master and patched ("expected dot after context variable"). Suggests `if (!symbol \|\| isQuoted(tok_type)) return NULL` at the top of `PAR_action`, or name it as a leftover. |
| N1 | nit | `msc.cpp:48` | The new `#include "../gpre/parse.h"` is redundant. |
| N2 | nit | `gpre.cpp:2205-2208` | Comment: say "the head of the chain is the keyword"; mention `'NULL'`/`'USER'`. |
| N3 | nit | - | Style matches the code around it; commit subject follows the convention. |
