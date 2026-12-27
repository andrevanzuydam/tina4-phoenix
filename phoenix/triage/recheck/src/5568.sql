-- Issue 5568: lpad('', t_value, '-') fails with "Message length error (Encountered 2, expected 65538)" (charset NONE).
-- Our log: Fixed - lpad('', t_value, '-') returns -, --, ---.
-- Expected now: on a charset NONE database, list off and list on, three rows -, --, ---; no error. Also show the described length.
create database '/tmp/triage-5568.fdb' user sysdba;
CREATE TABLE testlpad ( t_key integer not null, t_value integer, primary key( t_key));
COMMIT;
insert into testlpad (t_key,t_value) values (0,1);
insert into testlpad (t_key,t_value) values (1,2);
insert into testlpad (t_key,t_value) values (2,3);
COMMIT;
select trim(lpad('', t_value,'-')) as trimmed from testlpad order by t_key;
set list on;
SELECT lpad('', t_value,'-') as padded from testlpad order by t_key;
set list off;
set sqlda_display on;
set planonly on;
SELECT lpad('', t_value,'-') from testlpad;
