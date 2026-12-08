set time zone '+02:00';
select datediff(second from timestamp '1970-01-01 00:00:00 UTC' to timestamp '2026-01-01 12:00:00 UTC') as datediff_p2,
       extract(hour from timestamp '2026-01-01 12:00:00 UTC') as extract_hour_p2,
       extract(hour from timestamp '2026-01-01 12:00:00 UTC' at time zone 'UTC') as extract_hour_at_utc_p2
from rdb$database;
set time zone 'UTC';
select datediff(second from timestamp '1970-01-01 00:00:00 UTC' to timestamp '2026-01-01 12:00:00 UTC') as datediff_utc,
       extract(hour from timestamp '2026-01-01 12:00:00 UTC') as extract_hour_utc
from rdb$database;
