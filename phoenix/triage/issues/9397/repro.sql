-- issue 9397: DECFLOAT(16) NaN compared with a number
set list off;
select cast('NaN' as decfloat(16)) = cast(1 as decfloat(16)) as eq1,
       cast('NaN' as decfloat(16)) = cast(0 as decfloat(16)) as eq0,
       cast('NaN' as decfloat(16)) <> cast(1 as decfloat(16)) as ne1
from rdb$database;
select cast('NaN' as decfloat(34)) = cast(1 as decfloat(34)) as eq1_34 from rdb$database;
