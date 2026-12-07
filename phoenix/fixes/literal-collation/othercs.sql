-- A literal of another character set whose default collation is case-insensitive (left alone by the fix).
alter character set win1252 set default collation win_ptbr;
commit;
set list on;
create table tab (u_field varchar(5) character set utf8 collate unicode);
insert into tab values ('c'); insert into tab values ('C'); commit;
select rdb$collation_id from rdb$collations where rdb$collation_name = 'WIN_PTBR';
select count(*) othercs_eq from tab where u_field = 'c';
select count(*) othercs_utf8_intro from tab where u_field = _utf8 'c';
