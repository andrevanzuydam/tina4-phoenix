# gbak recurses endlessly when a switch's value is missing before -se (#9228)

**Upstream check (2026-12-06).** No comments on #9228, no upstream PR names it. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `gbak -b -par -se localhost/3069:service_mgr x.fdb x.fbk -user SYSDBA -pas masterkey`: measured 5,505 threads in 3 seconds on master `9ee1900666`, still climbing. The same with `-y`, `-role` and `-st` in place of `-par`.

**Cause (read in source).** In `svc_api_gbak` the switch loop hands "-se" to `-par` as its value, so `service` stays empty. gbak still knows -se is on the command line, attaches to the embedded service manager with an empty name, and that service runs gbak with the same arguments - -se included. Each round starts another.

**Fix.** After the loop, an empty service name stops gbak with message 273, "service name parameter missing", before any attach.

**Proof.** [test.py](gbak-se-swallowed/test.py), 5 seconds a command:
- `-par`, `-y`, `-role`, `-st` with no value before -se: stops with the error
- unchanged: a plain -se backup, and `-par 2 -se` backup
- [red 2/6](gbak-se-swallowed/red-2026-12-06.md) on `sd-base` (the four recursion cases still running after 5 s), [green 6/6](gbak-se-swallowed/green-2026-12-06.md)
- firebird-qa: gbak subset (207 tests), see PRS.md

**Branch.** `fix/gbak-se-swallowed` (`23f10e6300`), PR text in [PR.md](gbak-se-swallowed/PR.md), not posted.
