"""Cost of the stack check on the evaluation path (issue 739, review r1 S4).

    uv run --project phoenix/bench python phoenix/fixes/deep-expression-crash/perf.py <engine root> [runs]

Runs an EXECUTE BLOCK that evaluates simple arithmetic ten million times (each loop runs
several EVL_expr calls) and prints the wall time of each run and the median. Run it on the
master and fix engines one after the other, with nothing else heavy on the machine.
"""
import statistics
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test as t  # noqa: E402

LOOP = """execute block returns (r bigint) as
declare i integer = 0;
declare x bigint = 0;
begin
  while (i < 10000000) do
  begin
    x = x + i * 2 - (i / 3);
    i = i + 1;
  end
  r = x;
  suspend;
end"""


def main():
    t.configure(sys.argv[1])
    runs = int(sys.argv[2]) if len(sys.argv) > 2 else 7
    if not t.server_alive():
        t.restart()
        t.create_database(t.DB, overwrite=True, **t.USER).close()
    t.run(LOOP)  # warm up
    times = []
    for _ in range(runs):
        start = time.perf_counter()
        kind, got = t.run(LOOP)
        times.append(time.perf_counter() - start)
        assert kind == "value", got
    print(" ".join(f"{x:.3f}" for x in times), f"median {statistics.median(times):.3f}s  result {got}")


if __name__ == "__main__":
    main()
