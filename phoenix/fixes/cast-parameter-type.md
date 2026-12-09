# Why a CAST around a CASE leaves its parameters untyped (issue 5748)

**Split out of [parameter-types-in-expressions](parameter-types-in-expressions.md) on 2026-12-09.** That branch bundled issue 547 with this one, and its gate stopped at review r3: the 547 part changes results of statements that work on master. The CAST part never did, in any review round, so it goes up on its own branch, `fix/cast-parameter-type`, cut from upstream master `991799369b`. `fix/parameter-types-in-expressions` is left as it was for the 547 rework.

**Upstream check (2026-12-09).** No upstream PR, open or closed, for 5748 (the 547 gate's check, same day). Issue comments: only ours of 2026-12-05, pointing at the old branch.

**Problem.** `where value1 = case when 1 = 1 then ? else ? end` types both parameters from the column, but `where value1 = cast(case when 1 = 1 then ? else ? end as varchar(255))` fails with "Data type unknown". The reporter (Hibernate) expects both parameters to be `VARCHAR(255)`.

**Cause (read in source).** When `CastNode::dsqlPass` runs, it calls its own `setParameterType`, which typed the source only when the source *is* a parameter. A CASE, IIF or DECODE whose results are all parameters has no type of its own, so its parameters reach message generation unknown and `gen.cpp` raises "Data type unknown".

**Fix.** When the source isn't a parameter, `CastNode::setParameterType` makes the source's descriptor into a local; if it's still unknown, it hands the target type down with `PASS1_set_parameter_type`. Not with FORMAT (the source's type isn't the target's) and not in a statement with named parameters (a later use of the same name would be merged with the CAST's type instead of deciding it - review r1's blocker). The direct-parameter lines become the `makeTargetDesc` lambda, shared by both branches.

**Why nothing that prepares on master can change (read in source, then measured).** A source with an unknown type holds at least one unknown parameter, so the statement already fails on master; named parameters are left out; outer calls find the source's descriptor cached by `dsqlPass` and do nothing.

## Release gate status

See [cast-parameter-type/GATE-2026-12-09.md](cast-parameter-type/GATE-2026-12-09.md).
