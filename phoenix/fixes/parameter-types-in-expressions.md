# Why a parameter loses its type inside an expression

Issues: #547 (closes), #5748 (closes), #6432 (closes), #2251 (already fixed - closes with a note)
Build tested: 6.0.0.2535 (snapshot `d361290`, SuperServer, macOS arm64), prepared through the OO API with firebird-driver
Status: brief - waiting for Andre; **behaviour visible to drivers, so it goes to the maintainers before any code**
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

## How we plan to fix it

1. Andre reads this brief.
2. **Ask first.** The proposal goes to the maintainers - a comment on #6432, where Yemanov asked the question, pointing at #547 and #5748, or a firebird-devel thread if they'd rather. Andre reads it before it's posted. The answer decides the exact types (see "Not known yet").
3. Write the tests below and watch them fail on the snapshot.
4. Cut `fix/parameter-types-in-expressions` from `master` and make the change in steps, one commit each: `CAST` forwards its type through any source (#5748); arithmetic types from a numeric sibling (#547); `COALESCE` prefers the outside type (#6432); one "Data type unknown" message for what's left (#547).
5. Build, tests green, controls green, dialect 1 unchanged.
6. Push the branch - fork CI builds every platform.
7. One PR naming all three issues, unless the maintainers ask for them separately.

## Tests we'll write first

Driver-based, the same way firebird-qa writes its tests: prepare the statement, read the input metadata, compare the type, then execute with a value and check the result.

**Fails today, passes after:**

- `select id + ? from t` and `select ? + id from t` - the parameter is `INTEGER`; executing with `2` returns `id + 2`.
- `select n * ? from t` - the parameter is `NUMERIC(10,2)`; `select d - ? from t` - `DOUBLE PRECISION`; `select coalesce(id, 0) + ? from t` - `INTEGER`.
- `select dt + ? from t` - the parameter is a number of days; executing with `1` returns the next day.
- `where v = cast(case when 1=1 then ? else ? end as varchar(255))` - both parameters `VARCHAR(255)`.
- `where coalesce(right(s, 3), '') = coalesce(?, '')` - the parameter is a `VARCHAR` long enough to hold `right(s, 3)`, not `CHAR(0)`.
- Every statement that still can't be typed (`? + ?`, `dt - ?`) says "Data type unknown".

**Must not change:**

- `update t set id = id + ?`, `where id + ? > 5`, `cast(? as integer) + id` - still `INTEGER`.
- `update t set b = case when id in (1, 2) then ? else ? end` - still blob (#2251).
- `where coalesce(right(s, 3), '') = ?` - same type and length as today.
- The same statements on a dialect 1 connection behave exactly as today.

**Upstream:** these fit firebird-qa as they stand - `tests/bugs/gh_547_test.py`, `gh_5748_test.py`, `gh_6432_test.py`, in the firebird-driver style its other tests use.

## Not known yet

- **The exact type for arithmetic.** In dialect 3 `INTEGER + INTEGER` gives a `BIGINT` result, so should `id + ?` ask for `INTEGER` or `BIGINT`? And does `n * ?` keep the scale of `n`? This is the question for the maintainers in step 2.
- **Whether a driver relies on today's errors** - theory: unlikely, a prepare error can't be useful to rely on, but Jaybird's maintainer is the one to ask.
- **Why the messages differ** - theory: for `*`, `-` and `? + ?` the dialect 3 type checks in `ArithmeticNode::makeDialect3` reject the unknown type before the "Data type unknown" check runs. Reading `makeDialect3` will settle it.
- **#6696** (parameters in `EXECUTE STATEMENT` with `IIF`) looks related but behaves the other way round - a type is guessed where none should be. Left out until it's checked on the snapshot.
