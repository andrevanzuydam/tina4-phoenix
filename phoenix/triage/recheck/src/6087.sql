-- Issue 6087: CREATE USER ... USING PLUGIN Srp TAGS (...) GRANT ADMIN ROLE fails "Token unknown ... grant".
-- Our log: Fixed - the statement parses and runs.
-- Expected now: all five CREATE USER forms succeed, including the last one; the last user has admin role and tag KEY1.
create user foo password '123' grant admin role using plugin Srp;
drop user foo using plugin srp;
create user foo password '123' using plugin Srp grant admin role;
drop user foo using plugin Srp;
create user foo password '123' grant admin role using plugin Srp tags( key1 = 'val1' );
drop user foo using plugin srp;
create user foo password '123' using plugin Srp tags( key1 = 'val1' ) grant admin role;
commit;
set list on;
select trim(sec$user_name) usr, sec$admin adm, trim(sec$plugin) plg from sec$users where sec$user_name = 'FOO';
select trim(sec$key) k, trim(sec$value) v from sec$user_attributes where sec$user_name = 'FOO';
drop user foo using plugin Srp;
commit;
