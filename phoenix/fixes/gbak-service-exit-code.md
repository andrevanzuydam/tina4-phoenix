# gbak through the service manager exits 0 after an error (#5789)

**Upstream check (2026-12-06).** No upstream PR covers it. #5789 (2017): AlexPeshkoff couldn't reproduce it on Linux with his corrupt backup and suspected Windows. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem (measured on macOS).** `gbak -c -se service_mgr cut.fbk new.fdb` with a truncated backup prints "ERROR: Backup incomplete" and exits with 0; without `-se` it exits with 1. Fifteen runs each on master: always 0. Scripts checking the exit code take the failed restore for a good one.

**Cause (read in source).** A truncated backup makes gbak ask for the next volume (`mvol.cpp`); with no answer it prints message 229 and leaves through `BURP_exit_local(FINI_ERROR)` without putting anything in the service status. The client side (`svc_api_gbak`) only learns about a failure from that status (JService::query copies it), so it finishes with FINI_OK. Other `BURP_exit_local(FINI_ERROR)` exits can do the same.

**Fix.** `BURP_exit_local`, for FINI_ERROR inside a service, puts msg 83 "Exiting before completion due to errors" in the service status when nothing is there yet. The client then prints it and exits with 1.

**Proof.** [test.py](gbak-service-exit-code/test.py), embedded service manager, empty stdin and a timeout per run:
- the truncated backup through the service exits non-zero; directly as before
- unchanged: a good restore and a backup through the service exit 0; restore onto an existing file and backup of a missing database fail as before
- red 5/6 on upstream `36fcb9c344`, [green 6/6](gbak-service-exit-code/green-2026-12-06.md); fifteen repeated runs each, no hang
- firebird-qa: the 164 tests with gbak, backup or restore fail the same 9 as master

**Note.** With stdin open (a terminal) gbak waits at the volume prompt, through the service too - as before.

**Branch.** `fix/gbak-service-exit-code` (`f1ec614d3f`), PR text in [PR.md](gbak-service-exit-code/PR.md), not posted.
