# Why DROP VIEW of a view with dependants says TABLE (issue 3153)

**Status 2026-12-24:** brief, no code. Waits for Andre.

- **Issue:** [#3153](https://github.com/FirebirdSQL/firebird/issues/3153) (CORE-2759, filed by robocop in 2009). `drop view v` while view `v2` selects from it says "cannot delete / TABLE V / there are 1 dependencies". It should say VIEW.
- **Measured** ([3153.sql](view-delete-message/3153.sql), [3153.out](view-delete-message/3153.out)): the same on 3.0.14, 4.0.7, 5.0.4 and master `ab8ca77377` (master: `TABLE "PUBLIC"."V"`).
- **Already done upstream:** `0411da9f59` (robocop, 2009, "Related to CORE-2759 (but doesn't fix it yet)") added the message `isc_view_name` ("VIEW @1"). `getErrorCodeByObjectType(obj_view)` in dfw.epp uses it.
- **Cause (read in source):** `delete_relation()` phase 1 in `src/jrd/dfw.epp` (~line 3893) counts the views over the relation in `RDB$VIEW_RELATIONS` and raises with `Arg::Gds(isc_table_name)` whatever the relation is. That check runs before `check_dependencies()`, which already passes `obj_view` for a view and would say VIEW.
- **Why fix it:** a misleading error, cheap and safe; it's the last step of a 17-year-old issue. Impact low (message only).
- **Plan:** in that branch use `relation->isView() ? isc_view_name : isc_table_name`, or `getErrorCodeByObjectType()`, with the relation looked up the way the block below it does. Same on 5.0 if wanted.
- **Tests first:** the script above, red on master today; a firebird-qa test `core_2759_test.py` (DROP VIEW with a dependent view says VIEW; DROP TABLE with a dependent view still says TABLE). Check which existing qa tests expect "TABLE V" for a view and list them in the PR.
