select 'pages', mon$pages from mon$database;
select 'rows', rdb$relation_id, rdb$page_type, count(*) from rdb$pages where rdb$relation_id >= 128 group by 2, 3;
