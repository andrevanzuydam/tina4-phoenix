# Review r4 - session-dependent-index-keys

- Branch: `fix/session-dependent-index-keys`, tip `47a65e7a55`, merge base `844f240552` (upstream master). 16 files, ~570 lines. New since r3: fail-closed `RecordSourceNode` base (returns `"SELECT"`), overrides for `WindowSourceNode`, `ProcedureSourceNode`, `TableValueFunctionSourceNode`, `AggNode` (AVG/SUM of DECFLOAT), GREATEST/LEAST in the name lists, DECFLOAT pairs in `DecodeNode`, the "DECFLOAT into an exact or date/time result" rule in the base, and NORMALIZE_DECFLOAT/QUANTIZE of a non-DECFLOAT.
- Read-only review: nothing built or run for this round. Every claim below is from source at `47a65e7a55` (file:line given) and is a **theory** until it's run, except where r3 already measured it (marked).
- `cases.sql` r01-r43 / k01-k23 not re-run here; the author's measurement stands.

## Status of r3 findings

| r3 | Status |
|---|---|
| B1 direction | **Open** (posting gate, unchanged). |
| B4 firebird-qa | **Fixed** per PR.md: eight updated tests, full run matches master otherwise. |
| S1 window/procedure/TVF sources | **Fixed** (`r34`-`r36`), and record sources now fail closed. **Gap:** window frame bounds (F7). |
| S2 GREATEST/LEAST | **Fixed** (`r38`). |
| S3 DECODE + DECFLOAT | **Fixed** (`r39`). |
| S4 DECFLOAT to integer | **Partly fixed.** `mod`, `d + v`, `normalize_decfloat(i64)` are refused (`r40`-`r42`). `ascii_char(v)` / `unicode_char(v)`, which r3 **measured** giving 'B' vs 'A', are still accepted: the new rule only fires when the node's own result is exact or date/time (F3). |
| N3, N4, N7, N8 | Unchanged nits; not repeated. |

## Lifetimes and exception safety (checked, fine)
- The check throws from inside `beforeCsbRelease` (Statement.cpp:374), so `statement` is still null and makeStatement's catch only restores the request and re-punts (Statement.cpp:383-393). The csb and everything pass1/pass2 built live in `new_pool`, which the callers' catch deletes (DdlNodes.epp `create()` condition catch; `createExpression()` expression catch). `csb_resources` holds plain `CacheElement*` (Resources.h:138-200, `~Resources` is empty), so dropping the pool without destructors leaks no references.
- Expression + condition: the condition catch now also releases `idx_expression_statement`, whose pool holds the first csb (MET_get_dependencies allocates a fresh csb each call, met.epp:1239, and overwrites `*csb_ptr` only on success, met.epp:1293). No double free: `delete csb` after `END_FOR` isn't reached on the throw.
- The lambda captures `&csb` (the caller's local, by reference through `CompilerScratch*&`) and `&indexName` (the node's member). Both outlive the call.
- PR.md says "The error is raised after the compiler scratch is deleted and the compiled statements are released". That's not what happens; see N9.

## Findings

### F1 - major - EXTRACT(TIMEZONE_HOUR / TIMEZONE_MINUTE / TIMEZONE_NAME) of a value without a zone returns the session's zone
ExprNodes.cpp:5965-5975 (`dtype_sql_time`: `TimeZoneUtil::timeToTimeTz(..., &EngineCallbacks::instance)`) and 6035-6047 (`dtype_timestamp`: `MOV_move` into a TIMESTAMP WITH TIME ZONE) take the zone from the session. DSQL allows it: `ExtractNode::dsqlPass` accepts any TIME or TIMESTAMP for the timezone parts (ExprNodes.cpp:5815-5824). `ExtractNode` has no override, and the base sees one child without a zone, so nothing is mixed.

```sql
create index f1a on t computed by (extract(timezone_hour from lts));    -- accepted; key = session offset
create index f1b on t computed by (extract(timezone_name from lts));    -- accepted
create index f1c on t (id) where extract(timezone_minute from lts) = 0; -- accepted
```
Both READMEs point users to EXTRACT as the safe alternative, which makes this the easiest one to hit.

Fix: `ExtractNode::sessionDependency`: for `blr_extract_timezone_hour/minute/name`, if `arg`'s desc is not `isDateTimeTz()`, return `"SET TIME ZONE"`; otherwise fall through to the base. Add `f1a` to `cases.sql`.

### F2 - major - TIME to TIMESTAMP casts take today's date
cvt.cpp:1845-1849: TIME to TIMESTAMP sets `timestamp_date = cb->getLocalDate()`. TimeZoneUtil.cpp:1123-1128: TIME WITH TIME ZONE to TIMESTAMP WITH TIME ZONE decodes `cb->getLocalDate()` too (and for a region zone the offset then depends on that date). `CastNode::sessionDependency` (ExprNodes.cpp, the new override) only looks at zone/no-zone and DECFLOAT, so both pass:

```sql
create table tt (id int, tm time, ttz time with time zone);
create index f2a on tt computed by (cast(tm as timestamp));                 -- accepted; key changes at midnight
create index f2b on tt computed by (cast(ttz as timestamp with time zone)); -- accepted
create index f2c on tt (id) where cast(tm as timestamp) > timestamp '2026-01-01 00:00:00';  -- accepted
```
This is CURRENT_DATE in disguise: keys go stale the next day, even in one session (#9355's shape).

Fix: in `CastNode::sessionDependency`, refuse `from.isTime()` (with or without zone) when `to.isTimeStamp()`: return `"CURRENT_DATE"`. Add `f2a`, `f2b`.

### F3 - major - a DECFLOAT used as a length, position, count or scale, when the result isn't exact (r3 S4, partly open; measured in r3 for ASCII_CHAR)
`MOV_get_long`/`MOV_get_int64` round a DECFLOAT with the session's mode (mov.cpp:139, 157). Functions that take an integer parameter call them on whatever they get: `evlAsciiChar`, `evlUnicodeChar`, `evlRight`, `evlPad`, `evlOverlay`, `evlRound`/`evlTrunc` (the scale), `evlGenUuid` (SysFunction.cpp, grep `MOV_get_long`), and `SubstringNode::execute` (ExprNodes.cpp:12258-12259). The new base rule (ExprNodes.cpp, end of `childrenSessionDependency`) fires only when the node's own result `isExact() || isDateTime()`. With a text or double result it's accepted:

```sql
create index f3a on t computed by (ascii_char(v));             -- accepted; r3 measured 'B' at HALF_UP, 'A' at FLOOR
create index f3b on t computed by (unicode_char(v));           -- accepted (r3 g11/g43)
create index f3c on t computed by (right(name, v));            -- accepted
create index f3d on t computed by (substring(name from v));    -- accepted
create index f3e on t computed by (lpad(name, v));             -- accepted
create index f3f on t computed by (trunc(dbl, v));             -- accepted; scale 1.5 -> 2 or 1
```

Fix: in the base, refuse `withDecFloat && getKind() == KIND_VALUE && !result.isDecFloat()`, i.e. any DECFLOAT child whose node doesn't return DECFLOAT. The nodes that turn a DECFLOAT into text without rounding already opt out: `ConcatenateNode` (checkConversions=false) and `CastNode` to text. For `CastNode` the trailing `ExprNode::sessionDependency(tdbb, csb)` would then re-trip on its own source, so end it with `childrenSessionDependency(tdbb, csb, false)` (the conversion is already judged above). New false positives: `char_length(v)`, `hash(v)`, `octet_length(v)`, `compare_decfloat(v, 1)`, `sign(v)`. Acceptable, the same trade r3 accepted for `hash(v)`. Add `f3a`, `f3c`, `f3f`.

### F4 - major - ALTER COLUMN TYPE, ALTER COLUMN ... COMPUTED BY and ALTER DOMAIN TYPE rebuild indexes unchecked
`AlterRelationNode::modifyField` ends with `AlterDomainNode::modifyLocalFieldIndex(...)` (DdlNodes.epp:11473), and the domain type change does the same per column (DdlNodes.epp:5937-5945). It finds expression and condition indexes through `RDB$DEPENDENCIES` (DdlNodes.epp:5639-5650) and recreates each through `upgradeSingleIndex`, which builds `StoreIndexNode(..., expression_blr, false)` (DdlNodes.epp:5572-5573) with `checkSessionIndependent` left `false`. Unlike restore or ALTER INDEX ACTIVE, this compiles a **new** meaning: the column under the expression changed. `checkUpdate` allows INTEGER/SMALLINT/FLOAT/DOUBLE to DECFLOAT(16) (the `blr_dec64` case at DdlNodes.epp:5272-5290), and a computed column can be given any new expression.

```sql
create table t4 (id int, n integer, ts timestamp with time zone, c computed by (extract(hour from ts)));
create index f4a on t4 computed by (n / 3);                     -- integer division, accepted correctly
alter table t4 alter n type decfloat(16);                       -- allowed; F4A rebuilt as DECFLOAT division, no check
create index f4b on t4 computed by (c);                         -- accepted correctly
alter table t4 alter c computed by (extract(hour from cast(ts as timestamp)));  -- F4B rebuilt, no check
```
Both end with exactly the index CREATE INDEX refuses.

Fix: give `upgradeSingleIndex` a `bool checkSessionIndependent` parameter and set it from `modifyField` / the domain type change (not from the rename paths, which don't change meaning). If that's thought too strict for databases that already hold such an index, at least say it in the READMEs and in PR.md "Not covered" next to "Existing indices, and indices restored by gbak". Add `f4a` as a cases.sql step (create, alter, expect the refusal).

### F5 - minor - statistical aggregates and PERCENTILE_CONT round DECFLOAT and INT128 too
`AggNode::sessionDependency` (AggNodes.cpp:129-139) refuses only "AVG" and "SUM" by name. `StdDevAggNode`, `CorrAggNode`, `RegrAggNode` and the COVAR family make a DECFLOAT(34) result for DECFLOAT **and INT128** input and compute with `att_dec_status` (AggNodes.cpp:3865-3879, 3957-3999, 4073-4085, 4192-4223, 4435, 4476). `PercentileAggNode` (PERCENTILE_CONT) does the same (AggNodes.cpp:2150-2166, 2399-2421). Only reachable through a subquery, but the same class as `r37`:

```sql
create index f5a on t (id) where w = (select stddev_pop(uv) from u);                                 -- accepted
create index f5b on t (id) where w = (select percentile_cont(0.5) within group (order by uv) from u); -- accepted
create table u2 (k numeric(38,2));
create index f5c on t (id) where w = (select var_samp(k) from u2);                                    -- accepted (INT128 -> DECFLOAT(34))
```
Fix: fail closed like the record sources. Refuse when the aggregate's result `isDecFloat()` unless it's one that returns its input unchanged (MIN, MAX, ANY_VALUE, PERCENTILE_DISC, FIRST_VALUE/LAST_VALUE/NTH_VALUE/LAG/LEAD), so a new statistical aggregate refuses by default. That also drops the `strcmp` on `aggInfo.name` (N4's point).

### F6 - minor - text converted to a date/time type without a zone: a zone in the text, or a missing year
cvt.cpp:1081-1095 parses a zone from the text for anything but DATE, and `timeStampToUtc` (cvt.cpp:311-329) converts it to the **session** zone when the target is TIMESTAMP or TIME without a zone. cvt.cpp:1172-1187 fills a missing year from the current date and resolves a two-digit year against the current year. `CastNode` and the base treat text to a type without a zone as safe:

```sql
create index f6a on t (lts) where lts > '2026-01-01 00:00:00 UTC';   -- accepted; boundary moves with SET TIME ZONE
create index f6b on t computed by (cast(txt as timestamp));          -- accepted; rows holding '... America/Sao_Paulo' key differently
create index f6c on t (d) where d >= '1.1';                          -- accepted; '1.1' means 1 Jan of the current year
```
PR.md "Not covered" names only 'NOW'/'TODAY'.

Fix: for a `LiteralNode` text operand meeting a date/time type, parse it at check time (`CVT_string_to_datetime` has a `timezone_present` out-parameter) and refuse when a zone is present or the year is missing or two digits. For column text, add "text holding a time zone or a short year, converted to a type without a zone" to "Not covered" and the README.

### F7 - minor - window frame bounds aren't walked
`WindowSourceNode::sessionDependency` (RecordSourceNodes.cpp, new) walks `group`, `regroup`, `order` and `map`, but not `window.frameExtent`. The grammar takes any value as a bound (`value PRECEDING`, parse.y:9556), and it's compiled (RecordSourceNodes.cpp:3111, 3149):

```sql
create index f7a on t (id) where id in (select sum(k) over (order by k
    rows between extract(day from current_date) preceding and current row) from u);  -- accepted
```
Fix: `if (window.frameExtent) if (auto d = window.frameExtent->sessionDependency(tdbb, csb)) return d;`. `FrameExtent` is a list node whose children are `frame1`/`frame2` and their `value`, so the base walk covers it. (RANGE frames over a DECFLOAT order key also add a DECFLOAT offset; that's caught once the bound is walked, by the base DECFLOAT rules.)

### F8 - minor - arguments are coerced to a routine's parameter types in the session's settings
`UdfCallNode` and `ProcedureSourceNode` inputs are walked, but the move of each argument into the routine's input message (UdfCallNode::execute, ExprNodes.cpp ~14000, `MOV_move` into `fmtDesc`; procedure input messages likewise) isn't. A deterministic function with a `TIMESTAMP` or `DATE` parameter applied to a column WITH TIME ZONE, or a `DECFLOAT(16)` parameter given a BIGINT, converts in the session:

```sql
set term ^;
create function fd (x date) returns int deterministic as begin return extract(day from x); end ^
set term ;^
create index f8a on t computed by (fd(ts));                       -- accepted; ts -> DATE in the session zone
create index f8b on t (id) where d in (select y from p(t.ts));     -- accepted (r3 q25)
```
The body being unchecked is documented; this is a different gap, and checkable: both descriptors are known at compile time (`function->getInputFields()[i]->prm_desc`, the procedure's input format). Fix: compare each argument's desc with its parameter's desc using the same pair rule as `DecodeNode` (factor it into a helper), or add "arguments converted to a stored function's or procedure's parameter types" to "Not covered".

### F9 - minor - RSA_ENCRYPT and RSA_SIGN_HASH are flagged deterministic but use a PRNG
SysFunction.cpp:7089, 7092 register them `DEFAULT` (deterministic and constant). `evlRsaEncrypt` passes `prng().getState()` to `rsa_encrypt_key_ex` (SysFunction.cpp:3864-3866, OAEP or v1.5 padding, random either way), and `evlRsaSign` uses PSS with a random salt (SysFunction.cpp:4007-4008). So `create index f9 on t computed by (rsa_encrypt(name key k))` is accepted and gives a different key on every evaluation. That's an upstream flag bug, but this fix relies on the flags. Fix: drop `DEFAULT` to `0` for RSA_ENCRYPT (and RSA_SIGN_HASH, or check its padding argument), or list them by name. RSA_PRIVATE is already 0.

### N9 - nit - PR.md misdescribes the error path
"The error is raised after the compiler scratch is deleted and the compiled statements are released." The error is raised inside `makeStatement`, before any `Statement` exists. The csb is freed by `deletePool` in the callers' catch, not by `delete csb`, and only the expression statement (in the expression + condition case) is released. Memory is handled correctly (see Lifetimes). Only the sentence is wrong. Suggest: "The check runs on the compiled tree before the statement is built; on an error the compile pool is dropped, and an already-compiled index expression is released."

### N10 - nit - DECODE cross-checks the conditions against each other
`DecodeNode::sessionDependency` runs `conditions->childrenSessionDependency(tdbb, csb, true, true)`, which mixes the conditions with **each other** as if compared. They're each compared with `test` only, which the loop below does. `decode(x, ts_col, 1, lts_col, 2)` with a TIMESTAMP `x` is refused for the ts/lts pair, though `x = lts_col` never converts. The refusal is still right because `x = ts_col` does. A conditions list like `(lts_col, '2026-01-01')` with a TIMESTAMP `x` is refused for nothing. Fix: walk the conditions with `checkConversions = false` and rely on the pair loop.

### N11 - nit - "(SELECT)" in the message for an unknown record source
The fail-closed base returns `"SELECT"`, so the user reads "depends on the session (SELECT)". That's right as a safety default, but if it ever fires the text misleads. Consider a separate wording, or an `fb_assert(false)` in debug builds so a new record source type gets noticed in testing.

## Checked and fine
- `getChildren(holder, false)` coverage: the only JRD nodes that hide children outside DSQL are `CollateNode`, `DerivedFieldNode`, `OverNode` (DSQL-only nodes) and `RecordKeyNode`; `RseBoolNode` and `SubQueryNode` list `rse` in JRD mode. Nothing session-dependent hides behind them.
- NULLIF is a `ValueIfNode` over a `ComparativeBoolNode` (parse.y:10148-10152), so `nullif(txt, ts)` is refused through the comparison.
- COMPUTED BY columns with a declared type get an artificial `CastNode` to that type in `FieldNode::pass1` (ExprNodes.cpp:7173-7198), so `c date computed by (ts)` goes through `CastNode::sessionDependency`.
- DATE against a value WITH TIME ZONE in DATEDIFF isn't converted (SysFunction.cpp:4124-4127), so the base refusal there is a harmless false positive, not a missed case. TIME/TIMESTAMP without a zone against one with a zone is converted (4117-4121, 4133-4135) and is refused.
- Strings can't take part in `+`/`-` (ExprNodes.cpp:1812-1813), so there's no text-to-zone path through ArithmeticNode.
- TRUNC of a DECFLOAT with a scale divides and multiplies by a power of ten and uses `modf` (SysFunction.cpp:6778-6815): exact, so `k16` is right.
- CREATE INDEX on a local temporary table refuses expressions and conditions outright (DdlNodes.epp:14496-14512), so it doesn't need the check.

VERDICT: merge after fixes (F1-F4 before posting; F5-F9 fixed or named in "Not covered"; B1 still gates posting)
