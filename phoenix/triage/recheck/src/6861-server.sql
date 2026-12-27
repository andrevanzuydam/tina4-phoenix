-- issue 6861 through SuperServer (our December check ran this way). Expected: both drops commit, no BOSS left, isql returns.
set bail on;
set list on;
create database 'localhost/3297:/private/tmp/claude-501/s/708443145185/scratchpad/6861/t1.fdb' user SYSDBA password 'masterkey';
create or alter user boss password '123' using plugin Srp grant admin role;
create or alter user boss password '456' using plugin Legacy_UserManager;
commit;
select trim(sec$user_name) u, trim(sec$plugin) p, sec$admin a from sec$users where sec$user_name = 'BOSS' order by 2;
set autoddl off;
set transaction no wait;
drop user boss using plugin Srp;
drop user boss using plugin Legacy_UserManager;
commit;
select count(*) boss_left from sec$users where sec$user_name = 'BOSS';
