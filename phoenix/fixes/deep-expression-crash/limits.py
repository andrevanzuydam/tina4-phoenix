"""How deep can each statement shape go before it stops - master against the fix (issue 739).

    uv run --project phoenix/bench python phoenix/fixes/deep-expression-crash/limits.py <engine root> [shape ...]

For every shape, a binary search for the deepest statement that still works on this engine,
with a liveness check after each try (a crash restarts the server). Prints one line per
shape: the deepest depth that works, and what happens one level deeper (an error, or CRASH).

The rule it checks: nothing that works on master stops working with the fix. Run it on both
engines and compare the "works up to" column - the fix must reach at least master's depth.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test as t  # noqa: E402  (connection, restart and liveness helpers)

Q = chr(39)


def plus(n, term="1"):
    return t.chain("+", n, term)


# name: (depths to search between, statements for depth n, cleanup statements)
# The last statement's result is the one that counts; any error stops the try.
SHAPES = {
    # expressions in the select list
    "sum": ((1, 400_000), lambda n: [f"select {plus(n)} from rdb$database"]),
    "concat": ((1, 400_000), lambda n: [f"select char_length({t.chain(' || ', n, Q + 'a' + Q)}) from rdb$database"]),
    "case": ((1, 200_000), lambda n: [f"select {t.cases_(n)} from rdb$database"]),
    "coalesce": ((1, 200_000), lambda n: [f"select {'coalesce(null, ' * n}1{')' * n} from rdb$database"]),
    "agg-sum": ((1, 400_000), lambda n: [f"select count(*) + {plus(n)} from rdb$database"]),
    "abs": ((1, 200_000), lambda n: [f"select {'abs(' * n}1{')' * n} from rdb$database"]),
    # boolean chains in WHERE (issues 7585, 6763)
    "where-and": ((1, 400_000), lambda n: [f"select count(*) from rdb$database where {t.chain(' and ', n, '1 = 1')}"]),
    "where-or": ((1, 400_000), lambda n: [f"select count(*) from rdb$database where {t.chain(' or ', n, '1 = 0')} or 1 = 1"]),
    "not": ((1, 200_000), lambda n: [f"select count(*) from rdb$database where {'not ' * (2 * n)}1 = 1"]),
    # the same sum in GROUP BY and ORDER BY
    "group-by": ((1, 400_000), lambda n: [f"select {plus(n)} from rdb$database group by {plus(n)}"]),
    "order-by": ((1, 400_000), lambda n: [f"select 1 from rdb$database order by {plus(n)}"]),
    # a column of a view, a computed column, a CHECK constraint, an expression index
    "view-col": ((1, 400_000), lambda n: ["recreate view v_deep as select " + plus(n) + " c from rdb$database",
                                          "select c from v_deep"]),
    "computed": ((1, 400_000), lambda n: ["recreate table t_deep (a int, c computed by (" + plus(n, "a") + "))",
                                          "insert into t_deep (a) values (1)", "select c from t_deep"]),
    "check": ((1, 400_000), lambda n: ["recreate table t_deep (a int check (" + plus(n, "a") + " > 0))",
                                       "insert into t_deep (a) values (1)", "select count(*) from t_deep"]),
    "expr-index": ((1, 400_000), lambda n: ["recreate table t_deep (a int)",
                                            "create index t_deep_x on t_deep computed by (" + plus(n, "a") + ")",
                                            "insert into t_deep (a) values (1)", "select count(*) from t_deep"]),
    # PSQL: a deep expression in a body that is compiled, stored and run
    "psql-run": ((1, 400_000), lambda n: [f"create or alter procedure p_deep returns (r bigint) as begin r = {plus(n)}; suspend; end",
                                          "select r from p_deep"]),
    "execute-block": ((1, 400_000), lambda n: [f"execute block returns (r bigint) as begin r = {plus(n)}; suspend; end"]),
    # PSQL recursion: a procedure and a function that call themselves n levels deep
    "psql-recursion": ((1, 5_000), lambda n: [
        "create or alter procedure p_rec (n int) returns (r int) as begin "
        "if (n = 0) then r = 0; else select r + 1 from p_rec(:n - 1) into r; suspend; end",
        f"select r from p_rec({n})"]),
    "func-recursion": ((1, 5_000), lambda n: [
        "create or alter function f_rec (n int) returns int as begin "
        "if (n = 0) then return 0; return f_rec(n - 1) + 1; end",
        f"select f_rec({n}) from rdb$database"]),
    "cte-recursion": ((1, 5_000), lambda n: [
        f"with recursive r (n) as (select 1 from rdb$database union all select n + 1 from r where n < {n}) "
        "select max(n) from r"]),
    # nesting of queries
    "subquery": ((1, 2_000), lambda n: ["select " + "(select " * n + "1" + " from rdb$database)" * n + " from rdb$database"]),
    "derived": ((1, 2_000), lambda n: ["select count(*) from " + "(select 1 x from " * n + "rdb$database" + ") d" * n]),
    "exists": ((1, 2_000), lambda n: ["select count(*) from rdb$database where " +
                                      "exists (select 1 from rdb$database where " * n + "1 = 1" + ")" * n]),
}

CLEANUP = ["drop view v_deep", "drop table t_deep", "drop procedure p_deep", "drop procedure p_rec",
           "drop function f_rec"]


def cleanup():
    for sql in CLEANUP:
        t.run(sql)


def attempt(make, n):
    """'ok', ('error', text) or 'crash' for depth n."""
    kind, got = "value", None
    for sql in make(n):
        kind, got = t.run(sql)
        if kind == "error":
            break
    if not t.server_alive():
        t.restart()
        cleanup()
        return "crash", None
    cleanup()
    return ("ok", got) if kind == "value" else ("error", str(got).split(" | ")[-1][:70])


def search(make, lo, hi):
    """Deepest n in [lo, hi] that works (lo - 1 if none), and what n + 1 did."""
    res = attempt(make, hi)
    if res[0] == "ok":
        return hi, ("ok at the top of the range", None)
    first = attempt(make, lo)
    if first[0] != "ok":
        return lo - 1, first
    fail = res
    while hi - lo > 1:
        mid = (lo + hi) // 2
        res = attempt(make, mid)
        if res[0] == "ok":
            lo = mid
        else:
            hi, fail = mid, res
    return lo, fail


def nested_views(limit=2_000):
    """Views stacked on views: v_n selects from v_(n-1). Deepest that works, linear."""
    t.run("recreate view vn_1 as select 1 c from rdb$database")
    made, last_ok, fail = 1, 0, None
    for n in range(1, limit + 1):
        if n > made:
            kind, got = t.run(f"create view vn_{n} as select c from vn_{n - 1}")
            if kind == "error":
                fail = ("error", f"create: {str(got).split(' | ')[-1][:60]}")
                break
            made = n
        if n % 10 and n != limit:
            continue
        kind, got = t.run(f"select c from vn_{n}")
        if not t.server_alive():
            t.restart()
            fail = ("crash", None)
            break
        if kind == "error":
            fail = ("error", str(got).split(" | ")[-1][:70])
            break
        last_ok = n
    for k in range(made, 0, -1):
        t.run(f"drop view vn_{k}")
    return last_ok, fail or ("ok at the top of the range", None)


def main():
    t.configure(sys.argv[1])
    only = sys.argv[2:]
    if not t.server_alive():
        t.restart()
        t.create_database(t.DB, overwrite=True, **t.USER).close()
    if not t.server_alive():
        sys.exit("server or test database not usable - not a crash, check the setup")
    cleanup()
    for name, ((lo, hi), make) in SHAPES.items():
        if only and name not in only:
            continue
        depth, (kind, text) = search(make, lo, hi)
        print(f"{name:<15} works up to {depth:>7}; next: {kind}{': ' + text if text else ''}", flush=True)
    if not only or "nested-views" in only:
        depth, (kind, text) = nested_views()
        print(f"{'nested-views':<15} works up to {depth:>7} (step 10); next: {kind}{': ' + text if text else ''}",
              flush=True)


if __name__ == "__main__":
    main()
