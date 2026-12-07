# Find: a restore loses computed fields' rows in RDB$DEPENDENCIES

Found 2026-12-07 by the #3540 fix work (phoenix/fixes/gbak-computed-restore/WORK.md, "Surprises"). Measured on master `427c899009`, unchanged by the #3540 fix: after a gbak restore, most computed-field dependency rows are gone, so `drop function f_twice` succeeds although a computed field uses it, and the table then fails with "function F_TWICE is not defined".

**Next:** needs check - every version (old-red.sh with gbak), existing issue or PR, regression or long-standing. If it's a regression: issue with a bisect and a firebird-qa test (the regression mechanism). Not part of the #3540 change.

Reported as [#9416](https://github.com/FirebirdSQL/firebird/issues/9416) on 2026-12-07; test `gh_9416_test.py` on our firebird-qa fork, branch `fix/restore-computed-deps-test`.
