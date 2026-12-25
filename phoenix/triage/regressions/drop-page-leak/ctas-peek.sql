select 'pages', mon$pages from mon$database;
select 'rows', rdb$relation_id, rdb$page_type, count(*) from rdb$pages where rdb$relation_id > (select max(rdb$relation_id) from rdb$relations) group by 2, 3;
