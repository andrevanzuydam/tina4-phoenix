# A view's CHECK OPTION violation names an empty constraint (#1560)

**Problem.** A view WITH CHECK OPTION is enforced by system triggers that raise `isc_check_constraint`. `StmtNodes.cpp` looks the constraint up for the trigger, finds none, and prints "Operation violates CHECK constraint  on view or table V" - an empty name and a double space. Measured on master `9ee1900666` ([red](view-check-option/red-2026-12-05.md)).

**Fix.** New message `isc_check_option` (JRD 1028, SQLCODE -297, SQLSTATE 23000): "Operation violates CHECK OPTION of view @1", raised when the lookup returns no constraint name. Table CHECK constraints always have a name (`INTEG_n` when unnamed), so they keep their message. `Firebird.pas` gets the new constant, as recent message additions do.

**firebird-qa.** `core_4315` and `functional.view.create.test_08` pin the old 6.0 text. Updated on our fork, `andrevanzuydam/firebird-qa:fix/check-option-message` (`8a503ad1`), to go up next to the engine PR.

**Proof.** [test.py](view-check-option/test.py): 9 cases, 4 red on master, [green 9/9](view-check-option/green-2026-12-05.md). firebird-qa and fork CI: see PRS.md.

**Branch.** `fix/view-check-option` (`4b82b8465d`), PR text in [PR.md](view-check-option/PR.md), not posted.
