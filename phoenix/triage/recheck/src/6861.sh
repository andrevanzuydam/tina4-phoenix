#!/usr/bin/env bash
# Issue 6861: dropping two users of one name (Srp with GRANT ADMIN ROLE + Legacy_UserManager) in one transaction hangs.
# Log recorded: Fixed - on SuperServer 36fcb9c344 BOSS (Srp, admin) and BOSS (Legacy_UserManager, admin) drop in one
# transaction, isql finishes, server alive, no BOSS left.
# Here embedded (no server): a private FIREBIRD root in a temp dir with UserManager = Srp, Legacy_UserManager and a
# copy of security6.fdb; engine root not written. Runs AlexPeshkoff's DSQL form, then the reporter's EXECUTE STATEMENT form.
# Expected: both runs finish under the 60 s timeout (rc 0, not 137 = killed by the timeout), and SEC$USERS has no BOSS afterwards.
set -u; R="${1:?engine root}"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
F=$W/fb; mkdir -p $F; for x in plugins intl firebird.msg tzdata plugins.conf fbtrace.conf; do ln -s "$R/$x" $F/$x; done
cp "$R/security6.fdb" $F/
{ cat "$R/firebird.conf"; echo "UserManager = Srp, Legacy_UserManager"; } > $F/firebird.conf
printf 'security.db = %s/security6.fdb\n{\n RemoteAccess = false\n}\n' $F > $F/databases.conf
export FIREBIRD=$F; unset FIREBIRD_BOOT_BUILD
mk() { cat <<SQL
set bail on;
set list on;
create or alter user boss password '123' using plugin Srp grant admin role;
create or alter user boss password '456' using plugin Legacy_UserManager;
commit;
select trim(sec\$user_name) u, trim(sec\$plugin) p, sec\$admin a from sec\$users where sec\$user_name = 'BOSS' order by 2;
set transaction no wait;
SQL
}
echo "== run 1: DSQL drop of both in one transaction (AlexPeshkoff's script)"
{ echo "create database '$W/t1.fdb' user SYSDBA;"; mk; cat <<'SQL'
set autoddl off;
drop user boss using plugin Srp;
drop user boss using plugin Legacy_UserManager;
commit;
select count(*) boss_left from sec$users where sec$user_name = 'BOSS';
SQL
} | timeout -s KILL 60 "$R/bin/isql" -q -user SYSDBA 2>&1; echo "isql rc=$?"
echo "== run 2: EXECUTE STATEMENT drop (reporter's script)"
{ echo "create database '$W/t2.fdb' user SYSDBA;"; mk; cat <<'SQL'
set term ^;
execute block as
    declare stt varchar(4096) character set utf8;
    declare usr_name varchar(64) character set utf8;
    declare sec_plugin varchar(64) character set utf8;
    declare c_users cursor for
    ( select '"' || trim(s.sec$user_name) || '"' as sec$user_name, s.sec$plugin from sec$users s where upper(s.sec$user_name) <> 'SYSDBA' );
begin
  open c_users;
  while (1=1) do
  begin
    fetch c_users into usr_name, sec_plugin;
    if (row_count = 0) then leave;
    begin
        stt = 'revoke all on all from '|| usr_name;
        execute statement (:stt);
        when any do begin end
    end
    stt = 'drop user '|| usr_name || ' using plugin ' || sec_plugin;
    execute statement (:stt);
  end
  close c_users;
end
^
set term ;^
commit;
select count(*) boss_left from sec$users where sec$user_name = 'BOSS';
SQL
} | timeout -s KILL 60 "$R/bin/isql" -q -user SYSDBA 2>&1; echo "isql rc=$?"
