"""Convert 5,000 random short numeric strings on one engine and print the results, one per line.

    uv run --project phoenix/bench python phoenix/fixes/long-string-to-double/compare.py <engine root> > out.txt

The strings (fixed seed) cover 1 to 25 significant digits, signs, decimal points and exponents. Comparing
two engines' outputs shows what the change does to ordinary input; a third column says whether the result
is Python's correctly rounded float().
"""
import os
import random
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)
from firebird.driver import create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")

rng = random.Random(3242)
strings = []
for _ in range(5000):
    digits = "".join(rng.choice("0123456789") for _ in range(rng.randint(1, 25)))
    point = rng.randint(0, len(digits))
    s = digits[:point] + ("." if rng.random() < 0.8 else "") + digits[point:]
    if rng.random() < 0.3:
        s = "-" + s
    if rng.random() < 0.3:
        s += f"e{rng.randint(-30, 30)}"
    strings.append(s)

with tempfile.TemporaryDirectory() as work:
    con = create_database(str(Path(work) / "c.fdb"), user="SYSDBA")
    cur = con.cursor()
    for s in strings:
        try:
            cur.execute("select cast(cast(? as varchar(100)) as double precision) from rdb$database", (s,))
            got = cur.fetchone()[0]
            exact = "exact" if got == float(s) else "off"
            print(f"{s}\t{got!r}\t{exact}")
        except Exception as e:
            print(f"{s}\terror\t{str(e).splitlines()[0][:40]}")
    con.drop_database()
