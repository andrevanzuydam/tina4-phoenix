-- Issue 2752: trigger shows ACTIVE after a failed COMMIT + ROLLBACK of ALTER TRIGGER ... INACTIVE, but does not fire.
-- Our log: Fixed - after the failed COMMIT and ROLLBACK all four triggers are active and T1_BU fires (F12 = 'F11 = 2');
--          the COMMIT error names the column <unknown>.
-- Expected now: COMMIT fails with the read-only column error, ROLLBACK, all 4 triggers RDB$TRIGGER_INACTIVE = 0,
--               after UPDATE T1 SET F11 = 2, F12 = 'F11 = 2'.
CREATE TABLE T1 (F11  INTEGER, F12  VARCHAR(10));
CREATE VIEW V1(F11, F12) AS select F11 + 0, F12 || '' from T1;
CREATE VIEW V2(F11, F12) AS select F11 + 0, F12 || '' from V1;
SET TERM ^ ;
CREATE TRIGGER T1_BU FOR T1 ACTIVE BEFORE UPDATE POSITION 0 as begin new.F12 = 'F11 = '||new.F11; end^
CREATE TRIGGER T1_BU2 FOR T1 ACTIVE BEFORE UPDATE POSITION 0 as begin exit; end^
COMMIT^
CREATE TRIGGER V1_BU FOR V1 ACTIVE BEFORE UPDATE POSITION 0 as begin update T1 set F11 = new.F11 where F11 = old.F11; end^
COMMIT^
CREATE TRIGGER V2_BU FOR V2 ACTIVE BEFORE UPDATE POSITION 0 as begin update V1 set F11 = new.F11 where F11 = old.F11; end^
COMMIT^
SET TERM ; ^
insert into T1(F11) values (1);
commit;
set autoddl off;
alter trigger t1_bu inactive;
alter trigger v1_bu inactive;
alter trigger v2_bu inactive;
commit;
rollback;
set autoddl on;
set list on;
select trim(rdb$trigger_name) trg, rdb$trigger_inactive inactive from rdb$triggers where rdb$system_flag = 0 order by 1;
update T1 set F11 = 2;
select * from t1;
