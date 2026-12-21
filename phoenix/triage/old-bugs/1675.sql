create table t ("æøå" int, "漢字" int); commit;
select trim(rdb$field_name) f, octet_length(trim(rdb$field_name)) n from rdb$relation_fields where rdb$relation_name = 'T' order by rdb$field_position;
insert into t values (1, 2);
select "æøå", "漢字" from t;
