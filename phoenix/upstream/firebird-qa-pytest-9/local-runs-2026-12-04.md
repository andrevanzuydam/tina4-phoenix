# Local runs - firebird-qa `fix/pytest-9`, 2026-12-04

macOS arm64, Python 3.12, firebird-qa installed editable from the fork. Server: the Firebird 6.0 snapshot (`d361290`, SuperServer) on localhost:3056; tools from the source build (`--bin-dir`), because the macOS package has no `fbsvcmgr`. The same 12 tests from `tests/bugs/core_00*` each time (13 collected, 1 deselected).

| pytest | flags | plugin | result |
|---|---|---|---|
| 9.2.0 | `-vv` | unfixed (master `d90bb50a`) | INTERNALERROR after the first test: `'str' object has no attribute 'path'` |
| 9.2.0 | `-v` | unfixed | 12 passed, counter ends at `[12/12]`, no INTERNALERROR - pytest reads `.path` only at verbosity 2 |
| 9.2.0 | `-vv` | fixed | 12 passed, 1 deselected in 5.47s, counter ends at `[12/12]`, no INTERNALERROR |
| 9.2.0 | `-v` | fixed | 12 passed, 1 deselected in 4.26s, counter ends at `[12/12]`, no INTERNALERROR |
| 9.2.0 | none | fixed | 12 passed, 1 deselected in 4.32s, counter ends at `[ 0/12]`, no INTERNALERROR |
| 9.2.0 | `-vv --install-terminal` | fixed | 12 passed, 1 deselected in 4.39s, counter ends at `[12/12]`, no INTERNALERROR |
| 8.4.2 | `-vv` | fixed | 12 passed, 1 deselected in 4.31s, counter ends at `[12/12]`, no INTERNALERROR |
| 8.4.2 | `-v` | fixed | 12 passed, 1 deselected in 4.25s, counter ends at `[12/12]`, no INTERNALERROR |
| 8.4.2 | none | fixed | 12 passed, 1 deselected in 4.25s, counter ends at `[ 0/12]`, no INTERNALERROR |
| 7.4.4 | `-vv` | fixed | 12 passed, 1 deselected in 2.43s, counter ends at `[12/12]`, no INTERNALERROR |

At default verbosity the counter stays at `[ 0/12]` on pytest 8 and 9, with or without the fix - the plugin only counts reports in the verbose branch. Older than this change; left alone.
