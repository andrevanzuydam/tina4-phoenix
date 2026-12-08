-- Is there a way to write the index expressions so they don't depend on the session?
set time zone '+02:00';
select cast(timestamp '2026-01-01 12:00:00 UTC' as timestamp) as plain_cast,
       cast(timestamp '2026-01-01 12:00:00 UTC' at time zone 'UTC' as timestamp) as at_utc_cast,
       cast(timestamp '2026-01-01 12:00:00 +05:00' at time zone 'UTC' as timestamp) as at_utc_from_5
from rdb$database;
set time zone 'UTC';
select cast(timestamp '2026-01-01 12:00:00 UTC' at time zone 'UTC' as timestamp) as at_utc_cast_in_utc from rdb$database;
set decfloat round floor;
select cast(cast(2.5 as decfloat(16)) as integer) as cast_floor,
       round(cast(2.5 as decfloat(16))) as round_floor_session,
       cast(round(cast(2.5 as decfloat(16)), 0) as integer) as cast_round0
from rdb$database;
set decfloat round half_up;
select cast(cast(2.5 as decfloat(16)) as integer) as cast_halfup,
       round(cast(2.5 as decfloat(16))) as round_halfup_session
from rdb$database;
