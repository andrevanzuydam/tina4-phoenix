"""Tests message items with the attachment's charset (CS_dynamic) on NONE / OCTETS columns (#9222).

    uv run --project phoenix/bench python phoenix/fixes/dsql-dynamic-text-as-none/test.py <engine root>

Builds dyntext.cpp against the engine's headers and client library, starts and stops the tree's server itself
(phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no QA run is using. SYSDBA / masterkey are the
local QA credentials. A wire driver sending plain blr_text / blr_varying gets CS_dynamic on the server; up to
5.0 the server read such items as NONE, 6.0 reads them as the connection charset (UTF8 here), so a NONE column
fails with "string right truncation" and OCTETS with "Malformed string". The checker runs embedded and over
the network. Exit code = failed checks.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
HERE = Path(__file__).resolve().parent
QA = HERE.parents[1] / "qa" / "qa.sh"
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)


def main():
    lines = []
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        os.chmod(work, 0o777)
        exe = w / "dyntext"
        subprocess.run(["c++", "-std=c++17", f"-I{ROOT}/include", str(HERE / "dyntext.cpp"), f"-L{ROOT}/lib",
                        "-lfbclient", f"-Wl,-rpath,{ROOT}", "-o", str(exe)], check=True)
        subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
        try:
            for where in ("embedded", "remote"):
                db = w / f"{where}.fdb"
                subprocess.run([str(ROOT / "bin/isql"), "-q", "-user", "SYSDBA"], env=ENV, capture_output=True,
                               input=f"create database '{db}' user sysdba;\n", text=True)
                os.chmod(db, 0o666)
                dsn = f"inet://localhost:{PORT}/{db}" if where == "remote" else str(db)
                out = subprocess.run([str(exe), dsn], env=ENV, capture_output=True, text=True, errors="replace",
                                     timeout=120)
                lines += [f"{where}: {l}" for l in (out.stdout + out.stderr).splitlines()]
        finally:
            subprocess.run([str(QA), "stop", str(ROOT)], capture_output=True)
    failed = sum(1 for l in lines if " FAIL " in f" {l.split(': ', 1)[1]} " or not l.split(": ", 1)[1].startswith("ok "))
    for l in lines:
        where, rest = l.split(": ", 1)
        ok = rest.startswith("ok ")
        print(f"{'ok  ' if ok else 'FAIL'} {where}-{rest[3:] if ok else rest[5:]}")
    print(f"{len(lines) - failed}/{len(lines)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
