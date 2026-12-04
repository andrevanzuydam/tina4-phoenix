"""Sweep expression depth to find any path the stack guard doesn't cover (#739).

    uv run --project phoenix/bench python phoenix/fixes/deep-expression-crash/sweep.py <engine root> [step]

For each shape and depth: run it, then check the server still answers. Prints one line per
shape: the depths that worked, that stopped with an error (and which), and any CRASH.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test as t  # noqa: E402  (reuses the connection, restart and liveness helpers)

STEP = int(sys.argv[2]) if len(sys.argv) > 2 else 1_000
DEPTHS = range(STEP, 20_001, STEP)
Q = chr(39)

SHAPES = {
    "sum": lambda n: [f"select {t.chain('+', n)} from rdb$database"],
    "concat": lambda n: [f"select char_length({t.chain(' || ', n, Q + 'a' + Q)}) from rdb$database"],
    "case": lambda n: [f"select {t.cases_(n)} from rdb$database"],
    "coalesce": lambda n: [f"select {'coalesce(null, ' * n}1{')' * n} from rdb$database"],
    # compile a procedure, then run it - evaluation recurses as deep as compiling did
    "psql-run": lambda n: [f"create or alter procedure p_deep returns (r bigint) as begin r = {t.chain('+', n)}; suspend; end",
                           "select r from p_deep"],
}


def main():
    t.configure(sys.argv[1])
    if not t.server_alive():
        t.restart()
        t.create_database(t.DB, overwrite=True, **t.USER).close()
    if not t.server_alive():
        sys.exit("server or test database not usable - not a crash, check the setup")
    crashes = 0
    for name, make in SHAPES.items():
        worked, stopped, crashed = [], {}, []
        for n in DEPTHS:
            kind, got = "value", None
            for sql in make(n):
                kind, got = t.run(sql)
                if kind == "error":
                    break
            if not t.server_alive():
                crashed.append(n)
                t.restart()
                continue
            if kind == "error":
                key = str(got).split(" | ")[-1][:60]
                stopped.setdefault(key, []).append(n)
            else:
                worked.append(n)
        crashes += len(crashed)
        print(f"{name:<9} worked up to {max(worked) if worked else '-'}; "
              + "; ".join(f"error from {min(v)} ({k})" for k, v in stopped.items())
              + (f"; CRASH at {crashed}" if crashed else ""), flush=True)
    print(f"crashes: {crashes}")
    return crashes


if __name__ == "__main__":
    sys.exit(main())
