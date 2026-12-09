"""Sweep for the index-key rounding fix: every indexed comparison run twice, through the
index and with a natural plan, so the two can be compared statement by statement.

    python3 gen.py > sweep.sql      (then run.sh <engine> <out>, compare.py sweep.sql <out> [<out2>])

Columns: exact types the index keys as INT64 (idx_numeric2) or INT128 (idx_bcd) at several
scales, ascending and descending, a compound index with the numeric first and last, and the
types keyed as doubles (INTEGER, NUMERIC(9,2), SMALLINT, DOUBLE PRECISION, FLOAT). Search values: finer,
equal and coarser scales, exact and inexact at the column's scale, both signs, halves that
round either way, as typed literals, strings, DOUBLE and DECFLOAT. A string literal stays text on
INT64 and SMALLINT/INTEGER columns; on INT128 and DOUBLE columns the parser turns it into a number at
prepare (test.py has PSQL text variables for INT128). STARTING WITH can't use
these indexes (the index statement is refused at prepare), so it's there as a control. Values stay small, so no
comparison overflows (issue 567) on either build. One value doesn't fit an INT64 at its own scale:
1.0000000000000000000001 on BIGINT and NUMERIC(18,0) gives 8 index/natural mismatches on master and on
the fix alike - the separate int64-key-edge bug (int64-key-edge.md), not rounding. FLOAT (32-bit) gives 34
more on both builds, equality included: the index keys the search value as a double, the column holds
the value rounded to a float (0.1 against 0.1f) - another separate, older behaviour.
"""
TYPES = [
    ("n181", "numeric(18,1)"), ("n182", "numeric(18,2)"), ("n184", "numeric(18,4)"),
    ("d182", "decimal(18,2)"), ("big", "bigint"), ("n180", "numeric(18,0)"),
    ("n381", "numeric(38,1)"), ("n382", "numeric(38,2)"), ("n380", "numeric(38,0)"),
    ("int", "integer"), ("n92", "numeric(9,2)"), ("sml", "smallint"), ("n41", "numeric(4,1)"),
    ("dbl", "double precision"), ("flt", "float"),
]
ROWS = ["-1", "-0.15", "-0.1", "-0.05", "0", "0.05", "0.1", "0.15", "0.96", "1", "2", None]
SEARCH = [
    "0", "1", "0.1", "0.10", "1.000", "0.01", "-0.01", "0.04", "0.05", "0.06", "-0.05", "-0.06",
    "0.95", "0.96", "0.149", "0.151", "0.0000001", "-0.0000001", "0.99999",
    "'0.01'", "'0.1'", "'-0.06'", "'1'",
    "cast(0.01 as double precision)", "cast(0.1 as double precision)", "cast(0.96 as double precision)",
    "cast(0.01 as decfloat(16))", "cast(0.1 as decfloat(34))", "cast(-0.06 as decfloat(16))",
    "cast(0.01 as numeric(38,4))", "cast(0.1 as numeric(38,4))",
    # review r1: finer than a double holds (INTEGER, NUMERIC(9,2) keys), padded text and CHAR
    "1.0000000000000000000001", "0.9999999999999999999999", "cast(1.00000000000000001 as numeric(18,17))",
    "' 0.01 '", "'1 '", "cast('1' as char(10))", "cast('0.1' as char(5))",
]
OPS = ["<", "<=", ">", ">=", "="]

out = []
for name, t in TYPES:
    for d in ("a", "d"):
        tab = f"{name}{d}"
        out.append(f"create table {tab} (id integer, v {t});")
        kind = "descending " if d == "d" else ""
        out.append(f"create {kind}index {tab}_v on {tab} (v);")
out.append("create table cfirst (id integer, a numeric(18,1), b integer); create index cfirst_ab on cfirst (a, b);")
out.append("create table clast (id integer, b integer, a numeric(18,1)); create index clast_ba on clast (b, a);")
out.append("create table cfirst128 (id integer, a numeric(38,1), b integer); create index cfirst128_ab on cfirst128 (a, b);")
out.append("create table clast128 (id integer, b integer, a numeric(38,1)); create descending index clast128_ba on clast128 (b, a);")
out.append("commit;")
for name, t in TYPES:
    for d in ("a", "d"):
        for i, r in enumerate(ROWS):
            out.append(f"insert into {name}{d} values ({i}, {r if r is not None else 'null'});")
for tab in ("cfirst", "cfirst128"):
    for i, r in enumerate(ROWS[:-1]):
        for b in (1, 2):
            out.append(f"insert into {tab} values ({i * 2 + b}, {r}, {b});")
for tab in ("clast", "clast128"):
    for i, r in enumerate(ROWS[:-1]):
        for b in (1, 2):
            out.append(f"insert into {tab} values ({i * 2 + b}, {b}, {r});")
out.append("commit;")
out.append("set list on;")
out.append("set echo on;")


def pair(tab, idx, where):
    out.append(f"select count(*), sum(id) from {tab} where {where} plan ({tab} index ({idx}));")
    out.append(f"select count(*), sum(id) from {tab} where {where} plan ({tab} natural);")


for name, t in TYPES:
    for d in ("a", "d"):
        tab = f"{name}{d}"
        for s in SEARCH:
            for op in OPS:
                pair(tab, f"{tab}_v", f"v {op} {s}")
        for lo, hi in (("0.01", "0.96"), ("-0.06", "0.06"), ("0.05", "0.15"), ("-0.01", "0.01"), ("0", "1")):
            pair(tab, f"{tab}_v", f"v between {lo} and {hi}")
        for s in ("'0'", "'1'", "'0.1'", "'-'"):
            pair(tab, f"{tab}_v", f"v starting with {s}")
for tab, idx, a in (("cfirst", "cfirst_ab", "a"), ("cfirst128", "cfirst128_ab", "a")):
    for s in ("0.01", "0.06", "0.96", "-0.01", "0.1", "1"):
        for op in OPS:
            pair(tab, idx, f"a {op} {s}")
            pair(tab, idx, f"a = {s} and b {op} 1")
for tab, idx in (("clast", "clast_ba"), ("clast128", "clast128_ba")):
    for s in ("0.01", "0.06", "0.96", "-0.01", "0.1", "1"):
        for op in OPS:
            pair(tab, idx, f"b = 1 and a {op} {s}")
        pair(tab, idx, f"b = 1 and a between {s} and 2")
        # an IN list on the first segment goes through the list iterator
        for op in ("<", ">"):
            pair(tab, idx, f"b in (1, 2) and a {op} {s}")
# review r12: OR copies the index scratch (its segment scale with it): ORs of ranges on one
# column, and ORs of equalities in front of a range segment
for name, t in TYPES:
    for d in ("a", "d"):
        tab = f"{name}{d}"
        for lo, hi in (("0.01", "0.96"), ("-0.06", "0.06"), ("'0.01'", "'0.96'"), ("cast(0.01 as double precision)", "cast(0.96 as double precision)")):
            pair(tab, f"{tab}_v", f"v < {lo} or v > {hi}")
for tab, idx in (("clast", "clast_ba"), ("clast128", "clast128_ba")):
    for s in ("0.01", "0.06", "0.96", "-0.01"):
        for op in ("<", ">"):
            pair(tab, idx, f"a {op} {s} and (b = 1 or b = 2)")
# the optimizer's own plan, with the plan printed: must match master's
out.append("set plan on;")
for name, t in TYPES:
    for s in ("0.01", "0.1", "'0.01'"):
        for op in ("<", ">", "="):
            out.append(f"select count(*), sum(id) from {name}a where v {op} {s};")
out.append("set plan off;")
print("\n".join(out))
