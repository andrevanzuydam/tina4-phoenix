# Triage log

Open upstream issues, oldest first, checked on the 6.0.0.2535 snapshot (`d361290`, SuperServer, macOS arm64). Each issue we touched has its own `triage/<n>` branch with the script, its output and the draft comment. Nothing here has been posted upstream.

| Issue | Filed | Type | Result | Branch | Draft |
|---|---|---|---|---|---|
| [#791](https://github.com/FirebirdSQL/firebird/issues/791) GPRE bug with dialect 3 database | 2002 | bug | **Still reproduces.** Upper-case gpre keywords in C strings break dialect 3. Fix candidate. | `triage/791` | yes |
| [#1064](https://github.com/FirebirdSQL/firebird/issues/1064) DROP TABLE CASCADE | 2002 | feature | Not shipped. `DROP SCHEMA ... CASCADE` (6.0) covers part of the use case. | `triage/1064` | no |
| [#735](https://github.com/FirebirdSQL/firebird/issues/735) Services API and unicode | 2003 | bug | **Can't reproduce.** Non-ASCII names round-trip through gsec and the driver. | `triage/735` | yes |
| [#550](https://github.com/FirebirdSQL/firebird/issues/550) isc_seek_blob 2GB limit | 2003 | improvement | Not shipped. `IBlob::seek` still takes an `int` offset. | - | no |
| [#774](https://github.com/FirebirdSQL/firebird/issues/774) ALTER TABLE DROP/ADD after restore | 2003 | bug | **Can't reproduce.** The generator survives restore; no name reuse. | `triage/774` | yes |
| [#547](https://github.com/FirebirdSQL/firebird/issues/547) Bad error messages on SELECT ? | 2003 | bug | **Partly still there.** (2) and (3) still fail, with different messages. | `triage/547` | yes |
| [#1204](https://github.com/FirebirdSQL/firebird/issues/1204) Server needs to detect disconnects | 2003 | improvement | Fixed for TCP in 2008 (`3c35320`); the rest is Windows-only, not testable here. | - | no |
| [#1028](https://github.com/FirebirdSQL/firebird/issues/1028) Short parameter/variable syntax | 2003 | feature | Not shipped. | `triage/1028` | no |
| [#1043](https://github.com/FirebirdSQL/firebird/issues/1043) Transaction independent of connection | 2003 | feature | Not shipped; duplicate of #1018. | - | no |
| [#1057](https://github.com/FirebirdSQL/firebird/issues/1057) UDF adaptive return type | 2003 | feature | **Obsolete.** UDFs deprecated in 4.0, `fbudf` no longer shipped. | `triage/1057` | yes |
| [#1036](https://github.com/FirebirdSQL/firebird/issues/1036) Constants | 2003 | feature | **Mostly shipped** as package constants (#8916); not in `DEFAULT` clauses. | `triage/1036` | yes |

## Found while grouping fixes

Pulled in out of order because they share a root cause with a fix brief in `phoenix/fixes/`. Checked on the same snapshot.

| Issue | Filed | Result | Brief |
|---|---|---|---|
| [#2251](https://github.com/FirebirdSQL/firebird/issues/2251) Data type unknown with CASE | 2008 | **Fixed.** Both parameters in `update … set b = case … then ? else ? end` are typed as blob. | parameter types |
| [#5748](https://github.com/FirebirdSQL/firebird/issues/5748) Parameter type inference with CAST around CASE | 2017 | **Still fails** - Data type unknown; the same `CASE` without the `CAST` prepares. | parameter types |
| [#6432](https://github.com/FirebirdSQL/firebird/issues/6432) Parameter length depends on COALESCE | 2019 | **Still there** - `coalesce(?, '')` types the parameter as `CHAR(0)`. | parameter types |
| [#4581](https://github.com/FirebirdSQL/firebird/issues/4581) gpre.cpp:1815 possible bad if test | 2013 | **Looks fixed** - the dialect switch test now reads `inp < 1 \|\| inp > 3`. Not related to the gpre quote bug. | - |

Next batch starts at #1090 (2003-09-17, HTML/XML output).
