-- Issue 5630 (CORE5357) Several COMPUTED columns in one CREATE TABLE store invalid RDB$COMPUTED_SOURCE.
-- Our log: Fixed - every RDB$COMPUTED_SOURCE is right, also several added in one ALTER TABLE.
-- The attachment is not downloaded; rebuilt: a CREATE TABLE with three computed columns, plus Arioch's ALTER TABLE
-- adding two at once.
-- Expected: each RDB$COMPUTED_SOURCE is exactly the text written in the DDL, parentheses included.
create database '/tmp/r5630.fdb' user sysdba;
create table tmc (
  id integer not null primary key,
  a integer,
  b varchar(20),
  c varchar(40),
  calc_sum computed by (a + id),
  calc_upper computed by (upper(b)),
  calc_concat computed by (b || ' / ' || coalesce(a, 0)),
  d date
);
create table t (c varchar(40), open_status char(1));
alter table t
  add opener_connection integer,
  add opener_netbios computed by ( left(C, nullif(position(':' in C),0)-1) ),
  add opener_FB_user computed by ( substring(C from nullif(position(':' in C),0)+1) );
commit;
set list on;
SELECT rf.rdb$relation_name rel, rf.rdb$field_name fld, f.RDB$COMPUTED_SOURCE src
FROM RDB$FIELDS f join rdb$relation_fields rf on rf.rdb$field_source = f.rdb$field_name and rf.rdb$field_source_schema_name = f.rdb$schema_name
WHERE f.RDB$COMPUTED_SOURCE IS NOT NULL order by 1, rf.rdb$field_position;
