# Review r1 - parameter types in expressions (`fix/parameter-types-in-expressions` `d701b6eb56`, issues 547, 5748, 6432)

Independent reviewer (fresh agent), given only the diff against upstream master `fbf44296b7`, the three issues, the source tree and test.py - not the brief or the PR text. Read in source only: neither build had finished when it ran. Answers in [r1-response.md](r1-response.md).

VERDICT: **merge after fixes**

## Findings

1. **blocker - COALESCE rejects statements that prepare today (DATE vs TIMESTAMP).** `ExprNodes.cpp` CoalesceNode::setParameterType: `sameKind` treats any two datetime types as one kind, but `par_node` is already set by `CoalesceNode::dsqlPass`, so `ParameterNode::setParameterType` merges through `makeFromList`, which only merges TIME/TIME TZ and TIMESTAMP/TIMESTAMP TZ; DATE+TIMESTAMP falls to `isc_dsql_datatypes_not_comparable`. Repro: `select 1 from x where ts = coalesce(?, current_date)` (ts TIMESTAMP) - master DATE, change "Datatypes are not comparable". Suggested: limit the hand-down to text (and maybe numbers).
2. **should-fix - the provisional type copies a literal's `dsc_address`.** `par_desc = siblingDesc` keeps the literal's address; `SysFuncCallNode::dsqlPass` caches the parameter's desc and `makePad` reads the "constant" length. Theory: `select :n * 3, lpad('x', :n) from rdb$database` describes VARCHAR(3). Suggested: clear `dsc_address`.
3. **should-fix - named parameters: the last provisional type wins.** `select :p + 1, :p + 0.5` vs the reverse order give different types. Suggested: merge provisional types with `makeFromList`.
4. **should-fix - an unknown type handed down wipes the provisional type** (pre-existing behaviour, now exposed): `where ? = ? * 2` prepares, `where ? * 2 = ?` fails; same for CASE branches. Suggested: `ParameterNode::setParameterType` ignores an unknown desc.
5. **should-fix - CAST still hands its target into arithmetic** when the source is unknown: `cast(? + ? as varchar(10))` gives "Strings cannot be added" instead of "Data type unknown"; also ignores `FORMAT`. Suggested: skip with `format`, don't recurse into arithmetic.
6. **should-fix (design) - issue 6432 goes against the assignee's comment** (asfernandes: resolve as `coalesce(?, '')` alone; `A = COALESCE(?, ?)` stays unknown). The change types `intcol = coalesce(?, ?)` and changes `n = coalesce(?, 0)` from INTEGER to NUMERIC(18,2), `dbl = coalesce(?, 0)` to DOUBLE, `v100 = coalesce(?, '')` from CHAR(0) to VARCHAR(100). Say so in the PR or split 6432 out.
7. nit - the COALESCE comment says the outside type "wins", the code merges.
8. nit - the unknown handling in `makeDialect3` is now dead; use `isUnknown()`.
9. nit - provisional types change semantics: `? / 2` is integer division, `? * 1.5` scale -1. Say so in the PR.
10. nit - dialect 1 keeps the old messages; say so.

## Test gaps (reviewer's list, expected results read in source)

`ts = coalesce(?, current_date)`; `update t set dt = coalesce(?, current_timestamp)`; `:n * 3, lpad('x', :n)`; `:p + 1, :p + 0.5` both orders; `? * 2 = ?` vs `? = ? * 2`; CASE branches swapped; `cast(? + ? as varchar(10))`; `cast(case when 1=1 then ? else 'abc' end as varchar(255))`; `n/d/bi = coalesce(?, 0)`; `id = coalesce(?, ?)`; `b = coalesce(?, '')` (blob); `dt = ? + 1`, `? + 1 = dt`, `update t set dt = dt + ?`; UPDATE OR INSERT / MERGE with arithmetic parameters; `v like coalesce(?, '') || '%'`; dialect 1 `cast(? + ? as integer)`. And: upstream wants firebird-qa tests, not the Python script.

## Style

Prefer a file-static helper to a private static member in the header; no issue numbers in code comments ("eg: ? + FIELD case" style); consider splitting 6432 into its own PR.
