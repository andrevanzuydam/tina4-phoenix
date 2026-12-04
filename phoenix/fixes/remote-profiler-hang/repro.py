"""Remote profiling session on macOS - the steps of firebird-qa's gh_8176 test, one by one.

    python repro.py <engine root> <port> [tries]

Prints each step with the time it took. A step that doesn't return within 60 seconds is
reported as hung, with the Python stack, and the script exits 1.
"""
import faulthandler
import os
import sys
import time
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
PORT = sys.argv[2]
TRIES = int(sys.argv[3]) if len(sys.argv) > 3 else 1
os.environ["FIREBIRD"] = str(ROOT)

from firebird.driver import connect, create_database, driver_config, tpb, Isolation  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
DB = f"localhost/{PORT}:{ROOT / 'examples/empbuild/qa/remote-profiler.fdb'}"
ADMIN = dict(user="SYSDBA", password="masterkey")  # local test credentials

T0 = time.monotonic()


def step(name, fn):
    faulthandler.dump_traceback_later(int(os.environ.get("STEP_TIMEOUT", "60")), exit=True)
    start = time.monotonic()
    print(f"{time.monotonic() - T0:7.2f}s  {name} ...", end="", flush=True)
    result = fn()
    print(f" {time.monotonic() - start:.2f}s", flush=True)
    faulthandler.cancel_dump_traceback_later()
    return result


def setup():
    con = create_database(DB, overwrite=True, **ADMIN)
    for sql in [
        "recreate table test (id integer primary key, val integer not null)",
        """create or alter procedure sp_ins sql security definer as
             declare i integer = 1;
           begin
             while (i <= 1000) do begin
               if (mod(i, 2) = 1) then insert into test values (:i, :i * 2);
               i = i + 1;
             end
           end""",
        "grant execute on procedure sp_ins to public",
        "create or alter user tmp_worker password '123' using plugin Srp",
        "create or alter user tmp_profiler password '456' using plugin Srp",
        "create role tmp_profiler_role set system privileges to PROFILE_ANY_ATTACHMENT",
        "grant default tmp_profiler_role to user tmp_profiler",
    ]:
        con.execute_immediate(sql)
        con.commit()
    return con


con_admin = step("create database, users, role", setup)
for n in range(1, TRIES + 1):
    print(f"-- try {n}")
    con_admin.execute_immediate("delete from test")
    con_admin.commit()
    con_worker = step("connect worker", lambda: connect(DB, user="tmp_worker", password="123"))
    con_prof = step("connect profiler", lambda: connect(DB, user="tmp_profiler", password="456",
                                                        role="tmp_profiler_role"))
    cur_w = con_worker.cursor()
    worker_id = step("worker attachment id", lambda: cur_w.execute(
        "select current_connection from rdb$database").fetchone()[0])
    tx = con_prof.transaction_manager(tpb(isolation=Isolation.READ_COMMITTED_READ_CONSISTENCY,
                                          lock_timeout=0))
    tx.begin()
    cur_p = tx.cursor()
    step("profiler start_session on worker", lambda: cur_p.execute(
        f"select rdb$profiler.start_session('remote', null, {worker_id}) from rdb$database").fetchall())
    step("worker runs sp_ins", lambda: cur_w.callproc("sp_ins"))
    step("profiler finish_session(true) on worker",
         lambda: cur_p.callproc(f"rdb$profiler.finish_session(true, {worker_id})"))
    step("profiler commit", tx.commit)
    step("worker commit", con_worker.commit)
    step("close both", lambda: (con_prof.close(), con_worker.close()))
step("drop database", con_admin.drop_database)
print("ok")
