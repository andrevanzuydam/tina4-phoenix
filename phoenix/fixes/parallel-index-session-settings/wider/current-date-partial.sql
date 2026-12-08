-- #9355 shape: a partial index on CURRENT_DATE, rows stored in a session whose date is earlier.
-- At 2026-01-01 23:30 UTC it's already the 2nd at +05:00.
create table j (id integer, due date);
create index j_due on j (due) where due <= current_date;
commit;
set time zone '-10:00';
insert into j values (1, current_date + 1);
commit;
connect '/tmp/red.fdb' user SYSDBA;
set time zone '+14:00';
set plan on;
select count(*) as through_index from j where due <= current_date and due is not null plan (j index (j_due));
select count(*) as natural_scan from j where due <= current_date and due is not null plan (j natural);
set plan off;
