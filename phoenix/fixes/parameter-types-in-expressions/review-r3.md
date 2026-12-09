# Review r3 - `bc1b393b69` (issues 547, 5748)

Fresh reviewer, same inputs. Measured on both builds, with values executed through the driver runner. **VERDICT: rework.**

Blockers - statements that work on master return different values:
- **B1**: the sibling's type is written during pass 1, so the arithmetic's own descriptor changes (master: `n + <unknown>` is DOUBLE) and every parameter typed from it changes too. `select coalesce(n + ?, ?)` with (0.001, 0): master 2.501, change 2.50. `maxvalue(n + ?, ?)` the same. `where ? = n + ?` with (2.5, 0.004): master no row, change row 1. Multi-branch CASE: DOUBLE x3 against NUMERIC(18,2) x3.
- **B2**: a named parameter's provisional type stops later uses typing it: `select :p + n, round(:p, 3)` with 1.2345 - master (3.7345, 1.235), change (3.73, 1.23); ABS/SIGN/TRUNC/SQRT/POWER/MINVALUE/MAXVALUE/DATEADD change type; `:p + id, coalesce(:p, dt)` fails "Datatypes are not comparable".
- **B3**: the text/blob early return in `ArithmeticNode::setParameterType` also covers `*` and `/`, where master accepts a string operand: `v = ? * 2` (VARYING(400) on master) now fails.

Should-fix: S1 the date branch of the `make()` clear turns prepare errors into execute errors (`datediff(day from dt - ? to dt)`, `cast(dt - ? as integer)`); S2 the "parameter ADD" text (master's, see r2); S3 SMALLINT/FLOAT siblings too narrow (`? + si` with 70000 overflows).

Suggested rework: don't write `par_desc` in pass 1. Record the sibling's type on the parameter and apply it only to parameters still unknown when pass 1 ends, before the "Data type unknown" check - then only statements that fail today change. The CAST part (issue 5748) on its own changed nothing that prepares on master.

Not answered yet - see the brief's status.
