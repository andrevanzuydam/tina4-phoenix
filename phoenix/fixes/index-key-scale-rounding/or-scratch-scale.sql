-- Under an OR the optimizer copies the index scratch, and IndexScratchSegment's copy
-- constructor drops the segment's scale, so compress() keys the value at its own scale:
-- 0 for text and DOUBLE, so even an equality looks up a whole number. A separate finding
-- (or-scratch-scale.md), not part of the index-key rounding fix.
create table cl (b integer, a numeric(18,1)); create index cl_ba on cl (b, a);
commit;
insert into cl values (1, 0.5); insert into cl values (2, 0.5); insert into cl values (1, 0.0);
commit;
set list on;
set echo on;
select count(*) from cl where a = '0.5' and (b = 1 or b = 2);
select count(*) from cl where a = '0.5' and (b = 1 or b = 2) plan (cl natural);
select count(*) from cl where a = cast(0.5 as double precision) and (b = 1 or b = 2);
select count(*) from cl where a = cast(0.5 as double precision) and (b = 1 or b = 2) plan (cl natural);
-- control: without the OR the segment keeps its scale
select count(*) from cl where a = '0.5' and b = 1;
select count(*) from cl where a = '0.5' and b in (1, 2);
