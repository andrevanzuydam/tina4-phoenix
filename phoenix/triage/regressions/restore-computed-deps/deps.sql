set list on;
select rf.rdb$field_name as computed_field, d.rdb$depended_on_name as depends_on,
       d.rdb$depended_on_type as on_type, d.rdb$field_name as on_field
from rdb$relation_fields rf
join rdb$dependencies d on d.rdb$dependent_name = rf.rdb$field_source and d.rdb$dependent_type = 3
where rf.rdb$relation_name = 'TEST'
order by 1, 2, 4;
