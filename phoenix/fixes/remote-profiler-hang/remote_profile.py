"""Remote profiling check for #9407: one attachment profiles another, over and over.

Run against a Firebird server (SuperServer or Classic) that has SYSDBA/masterkey:

    python remote_profile.py <host/port:path-to-new-database> [sessions]

e.g.  python remote_profile.py localhost/3050:C:\\fbtest\\prof.fdb 30

Creates the database, then for each session: the profiler connection starts a
profiling session on the worker connection, the worker runs a procedure, and the
profiler finishes the session. Before the fix this hangs on macOS (SuperServer and
Classic) on the second session or so. A watchdog stops the script after 30 seconds
without progress and reports HANG instead of hanging forever.

Needs: pip install firebird-driver, and the server's fbclient on the path (or set
FB_CLIENT to the full path of fbclient.dll / libfbclient).
"""
import os, sys, threading, time
from firebird.driver import connect, create_database, driver_config

target = sys.argv[1]
sessions = int(sys.argv[2]) if len(sys.argv) > 2 else 30
if os.environ.get("FB_CLIENT"):
    driver_config.fb_client_library.value = os.environ["FB_CLIENT"]

progress = [time.monotonic(), "start"]

def watchdog():
    while True:
        time.sleep(1)
        if time.monotonic() - progress[0] > 30:
            print(f"HANG: no progress for 30 s at {progress[1]}", flush=True)
            os._exit(2)

threading.Thread(target=watchdog, daemon=True).start()

def step(what):
    progress[0], progress[1] = time.monotonic(), what

auth = dict(user="SYSDBA", password="masterkey")
step("create database")
with create_database(target, overwrite=True, **auth) as con:
    con.execute_immediate("create table t (id int)")
    con.commit()
    con.execute_immediate("""
        create procedure fill as
            declare i int = 0;
        begin
            while (i < 1000) do
            begin
                insert into t values (:i);
                i = i + 1;
            end
        end""")
    con.commit()

with connect(target, **auth) as worker, connect(target, **auth) as profiler:
    wc = worker.cursor()
    wc.execute("select current_connection from rdb$database")
    worker_id = wc.fetchone()[0]
    pc = profiler.cursor()
    start = time.monotonic()
    for n in range(1, sessions + 1):
        step(f"session {n}: start_session")
        pc.execute(f"select rdb$profiler.start_session('remote {n}', null, {worker_id}) from rdb$database")
        pc.fetchall()
        step(f"session {n}: worker runs fill")
        wc.callproc("fill")
        worker.commit()
        step(f"session {n}: finish_session")
        pc.callproc(f"rdb$profiler.finish_session(true, {worker_id})")
        profiler.commit()
    step("count")
    pc.execute('select count(*) from "PLG$PROFILER"."PLG$PROF_SESSIONS"')
    count = pc.fetchone()[0]

print(f"OK: {sessions} remote sessions in {time.monotonic() - start:.1f} s, {count} recorded", flush=True)
