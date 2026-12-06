# `gbak -se ... -y log` leaves errors out of the log (#7803)

**Upstream check (2026-12-06).** No upstream PR mentions #7803; one comment (HQbird 3.0). `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** Measured on SuperServer `36fcb9c344`: `gbak -b -se localhost/...:service_mgr nosuch.fdb x.fbk -y log` prints the open error on the console and leaves the log empty; a restore onto an existing file the same. Verbose output does reach the log. Without `-se` the error is in the log.

**Cause (read in source).** Through the service manager the server-side gbak writes the -y file (the client prints nothing). `BURP_print_status`, `BURP_error` and `BURP_abort` return early when running as a service, after setting the service status - so errors only reach the client, which prints them on its console.

**Fix.** `serviceLogsToFile`: a service run with -y (REDIRECT and an open file). Then the three functions print too; `burp_output` sends that to the file only. The service status is set as before, so the console still shows the error.

**Proof.** [test.py](gbak-service-log-errors/test.py), starts its engine's server:
- a backup of a missing database and a restore onto an existing file: errors in the -y log; still on the console
- unchanged: a verbose backup logs its lines and no ERROR
- [red 2/4](gbak-service-log-errors/red-2026-12-06.md) on upstream `36fcb9c344`, [green 4/4](gbak-service-log-errors/green-2026-12-06.md)
- firebird-qa: the 207 gbak tests (192 run) fail the same 15 as master

**Branch.** `fix/gbak-service-log-errors` (`fe7b5463e4`), PR text in [PR.md](gbak-service-log-errors/PR.md), not posted.
