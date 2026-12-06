# EXECUTE STATEMENT ON EXTERNAL prints bogus error codes (#8257)

**Upstream check (2026-12-06).** No upstream PR; aafemt and hvlad traced it to IscDS.cpp (`getRemoteError`) in the comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** The report: with an ODBC data source the message shows `140707296949552 : [unixODBC]...` - a SQLSTATE argument's string address printed as the code. Measured with plain Firebird on master: ES ON EXTERNAL to a missing file prints `4339269276 : No such file or directory` - the OS error argument gets a meaningless number.

**Cause (read in source).** `IscProvider::getRemoteError` takes `p[1]` as the code before each `interpret` call, whatever the argument type.

**Fix.** Skip `isc_arg_sql_state` arguments; print a code only for `isc_arg_gds` arguments, other messages without one. The SQLSTATE half is read in source - no ODBC provider here to measure it.

**Proof.** [test.py](eds-remote-error-codes/test.py), starts its engine's server; every printed code must be a gds code:
- attach to a missing file (the OS error)
- unchanged: a prepare error and a fetch error keep all their codes and messages
- [red 2/3](eds-remote-error-codes/red-2026-12-06.md) on upstream `36fcb9c344`, [green 3/3](eds-remote-error-codes/green-2026-12-06.md)
- firebird-qa: the 227 ES tests (216 run) fail the same as master plus core_2140 (base drift from 36fcb9c344)

**Branch.** `fix/eds-remote-error-codes` (`067dfa3ade`), PR text in [PR.md](eds-remote-error-codes/PR.md), not posted.
