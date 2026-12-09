# Why a parameter loses its type inside an expression

Issues: #547 (closes), #5748 (closes), #6432 (taken out 2026-12-09 - maintainers disagree), #2251 (already fixed - closes with a note)
Build tested: 6.0.0.2535 (snapshot `d361290`, SuperServer, macOS arm64), prepared through the OO API with firebird-driver
Status: **release gate blocked (2026-12-09) - needs a redesign, do not post.** Gate run on `bc1b393b69` (master `fbf44296b7` merged in): three independent review rounds ([r1](parameter-types-in-expressions/review-r1.md), [r2](parameter-types-in-expressions/review-r2.md), [r3](parameter-types-in-expressions/review-r3.md)). r3 measured statements that work on master and return **different values** with the change - the sibling's type is written during pass 1, so it leaks into other parameters (`coalesce(n + ?, ?)`, `? = n + ?`) and into later uses of a named parameter (`:p + n, round(:p, 3)`). The version called proven on 2026-12-05 (`e18c594953`) has the same leak. Issue 6432 is out (maintainers disagree on the issue). The CAST part (5748) changed nothing that prepares on master. Proposed redesign, for Andre's read: record the sibling's type on the parameter and apply it only to parameters still unknown at the end of pass 1. Gate record: [GATE-2026-12-09.md](parameter-types-in-expressions/GATE-2026-12-09.md).
Branches: `fix/parameter-types-in-expressions` (code, from `master`), `phoenix/fixes/parameter-types-in-expressions/` (test scripts)

## The issue

When a statement is prepared, the SQL compiler will try and give every `?` a type, because the client needs one to send a value. If something outside the parameter hands a type down - a column on the other side of `=`, the target of an `UPDATE … SET`, a `CAST` directly around it - the parameter will take that type. If nothing does, the prepare fails.

The trouble is that no expression passes a type along between its own arguments, and the few that pass one down each do it their own way:

- **Comparisons** type `?` from the other side (`src/dsql/BoolNodes.cpp:548-553`, "eg: ? = FIELD case"). This works.
- **Arithmetic** never looks at its other argument (`ArithmeticNode::dsqlPass`, `src/dsql/ExprNodes.cpp:3183`). It only forwards a type it was given from outside (`ExprNodes.cpp:675-681`).
- **`CAST`** only types a parameter that is its *direct* child (`CastNode::setParameterType`, `ExprNodes.cpp:3586-3596`); a `CASE` in between is never reached.
- **`COALESCE`** types each item from the `COALESCE` as a whole, and that type is built from every item, literals included.

Measured, against `create table t (id integer, n numeric(10,2), d double precision, dt date, s varchar(24), v varchar(100), b blob sub_type text)`:

| Statement | Today | Issue |
|---|---|---|
| `select id + ? from t` | Data type unknown | #547 |
| `select n * ? from t` | Invalid data type for multiplication | #547 |
| `select d - ? from t` | Data type unknown | #547 |
| `select coalesce(id, 0) + ? from t` | Data type unknown | #547 |
| `select dt + ? from t` | Adding two DATE values or two TIME values is not allowed | #547 |
| `select ? + ? from t` | Invalid data type for addition | #547 |
| `… where v = cast(case when 1=1 then ? else ? end as varchar(255))` | Data type unknown | #5748 |
| `… where coalesce(right(s, 3), '') = coalesce(?, '')` | prepares, but the parameter is `CHAR` of length **0** | #6432 |
| `update t set b = case when id in (1, 2) then ? else ? end` | prepares, both parameters blob | #2251 - fixed |

The same situation - a parameter with nothing to copy - gives four different error messages, which is the other half of #547. And where an outside type exists, arithmetic already works: `update t set id = id + ?`, `where id + ? > 5` and `cast(? as integer) + id` all prepare with an `INTEGER` parameter.

## Why it's worth fixing

- **Drivers and ORMs hit it.** #5748 was raised by Mark Rotteveel, who maintains Jaybird, the Java driver, and names two Hibernate test cases it breaks. Generated SQL puts parameters inside `CAST`, `CASE` and arithmetic all the time.
- **Plain queries hit it too.** `select price * ? from items` - a rate or multiplier passed in - is everyday report SQL, and today it needs a `CAST` the developer shouldn't have to know about.
- **The team already wants a rule.** Dmitry Yemanov in #547 (2011) suggested taking the parameter type from the column beside it; in #6432 (2019) he asked "Should it be a COALESCE-only feature or something more generic? What about arbitrary expressions?" This brief is an answer to that question.
- **One consistent message** instead of four makes the remaining failures easy to understand.

## Possible solutions

1. **One rule for every expression.** A parameter takes its type from outside if one is handed down - and every node passes that type on into its children (so `CAST` reaches through `CASE`). If nothing comes from outside, the parameter takes the type of a typed sibling in the same expression, with rules per kind of value: numbers copy the sibling's type; for a date or time sibling, `+` takes a number of days and `-` stays unknown because it could be either a date or a number of days; `COALESCE` prefers the outside type over a literal sibling. Any parameter still untyped gets one message: "Data type unknown". **This is the one we'd propose.**
2. **Three local patches** - arithmetic copies a numeric sibling, `CAST` forwards through any source, `COALESCE` prefers the outside type. Each is small, but it adds three more habits instead of one rule.
3. **Messages only** - make every untyped parameter say "Data type unknown". Fixes the confusing half of #547, nothing else.

## What we'll do

Option 1, built only from patterns the SQL compiler already uses, so a reviewer will recognise every line:

- **Arithmetic copies a numeric sibling** (#547). Comparisons already do this in `ComparativeBoolNode::dsqlPass` - "Try to force arg1 to be same type as arg2 eg: ? = FIELD case" - and `ArithmeticNode::dsqlPass` will make the same two calls. `id + ?` takes `INTEGER`, `n * ?` takes `NUMERIC(10,2)`, which is Dmitry Yemanov's own 2011 suggestion on #547. Only a numeric sibling counts: `dt + ?` stays untyped.
- **`CAST` reaches through what it wraps** (#5748). `CastNode::setParameterType` hands its own type to its source through `PASS1_set_parameter_type`, the way `NegateNode` and `StrCaseNode` already pass a type down, instead of only typing a direct `?`.
- **`COALESCE` prefers the outside type** (#6432). A type handed down from outside wins over the one built from the literal items.
- **One message** (#547). If either side of an arithmetic operator is still untyped, the statement fails with "Data type unknown" before the per-operator checks run, so `? + ?` and `? * ?` say the same thing.
- **Outside still wins.** A type handed down later - `SET id = id + ?`, `WHERE id + ? > 5` - overwrites the sibling's, exactly as today, because the outer call runs after the inner one.

The steps:

1. Write the tests below and watch them fail on a source build of `master`.
2. Make the change on `fix/parameter-types-in-expressions`, cut from `master`, one commit per bullet above so the maintainers can take some and drop others.
3. Build, tests green, controls green, dialect 1 unchanged, unit tests green.
4. Push - fork CI builds every platform.
5. One pull request naming all three issues. Andre reads it before it's posted.

## Tests we'll write first

Driver-based, the same way firebird-qa writes its tests: prepare the statement, read the input metadata, compare the type, then execute with a value and check the result.

**Fails today, passes after:**

- `select id + ? from t` and `select ? + id from t` - the parameter is `INTEGER`; executing with `2` returns `id + 2`.
- `select n * ? from t` - the parameter is `NUMERIC(10,2)`; `select d - ? from t` - `DOUBLE PRECISION`; `select coalesce(id, 0) + ? from t` - `INTEGER`.
- `where v = cast(case when 1=1 then ? else ? end as varchar(255))` - both parameters `VARCHAR(255)`.
- `where coalesce(right(s, 3), '') = coalesce(?, '')` - the parameter is a `VARCHAR` long enough to hold `right(s, 3)`, not `CHAR(0)`.
- Every statement that still can't be typed (`? + ?`, `? * ?`, `dt + ?`) says "Data type unknown".

**Must not change:**

- `update t set id = id + ?`, `where id + ? > 5`, `cast(? as integer) + id` - still `INTEGER`.
- `update t set b = case when id in (1, 2) then ? else ? end` - still blob (#2251).
- `where coalesce(right(s, 3), '') = ?` - same type and length as today.
- The same statements on a dialect 1 connection behave exactly as today.

**Upstream:** these fit firebird-qa as they stand - `tests/bugs/gh_547_test.py`, `gh_5748_test.py`, `gh_6432_test.py`, in the firebird-driver style its other tests use.

## Choices the pull request has to state

- **A sibling's type is provisional** (measured). `ParameterNode::setParameterType` doesn't overwrite a parameter that was typed before - it merges the two types (`makeFromList`, the rule for a parameter used twice, as in MERGE ... RETURNING). Typing through it made `WHERE n * ? > 5` change from `INTEGER` to `NUMERIC(10,2)`, a statement that prepares today. So the sibling's type is written to `par_desc` without setting `par_node`, the way `CastNode` writes a direct parameter's type, and a type from outside replaces it.
- **Arithmetic changes in dialect 3 only; `CAST` and `COALESCE` in both.** Dialect 1 has its own arithmetic rules; `CAST` and `COALESCE` have none, and both failed in dialect 1 too.
- **`COALESCE` with nothing handed down keeps its own type.** `? IS NULL` hands down no type, so `COALESCE(?, 1) IS NULL` still types the parameter from the items.

- **The type for arithmetic is the sibling's own type**, not the widened result type: `id + ?` asks for `INTEGER`, not `BIGINT`. The catch: `n * ?` asks for `NUMERIC(10,2)`, so a rate like `1.075` is rounded to two places on the way in. Today the statement won't prepare at all; the pull request says this plainly so the maintainers can choose a wider type for `*` and `/` instead.
- **Dates are left out.** `dt + ?` could mean whole days or a fraction of a day, so it stays untyped and gets the one message.
- **Whether a driver relies on today's errors** - theory: unlikely, a prepare error can't be useful to rely on.
- **Why the messages differ** - read in source: `ArithmeticNode::makeDialect3` checks for blobs and strings and then for numeric types, and for `*` and `/` an unknown type falls through to "Invalid data type for multiplication" before anything asks whether the type is known.
- **#6696** (parameters in `EXECUTE STATEMENT` with `IIF`) looks related but behaves the other way round. Left out until it's checked.
