-- Issue 5187: 'Malformed string' instead of the length error for long UTF8 RPAD of three-byte chars.
-- Our log: Fixed - 10,921, 10,922 and 20,000 three-byte characters all work (6.0's longer strings).
-- Expected now: all three rpad calls succeed; char_length 10921, 10922, 20000; octet_length 3x that; no error;
--   the fetched 10921 and 10922 values come back with no 'Malformed string'.
set names utf8;
create database '/tmp/triage-5187.fdb' user sysdba default character set utf8;
-- a UTF8 connection is needed for the literal to be three-byte characters (set names must come before create database)
set list on;
select octet_length('∑') as bytes_per_char from rdb$database;
set list on;
select char_length(rpad('', 10921,'∑∏Ω')) as cl_10921, octet_length(rpad('', 10921,'∑∏Ω')) as ol_10921 from rdb$database;
select char_length(rpad('', 10922,'∑∏Ω')) as cl_10922, octet_length(rpad('', 10922,'∑∏Ω')) as ol_10922 from rdb$database;
select char_length(rpad('', 20000,'∑∏Ω')) as cl_20000, octet_length(rpad('', 20000,'∑∏Ω')) as ol_20000 from rdb$database;
-- the reporter's own form, value fetched to the client
out /dev/null;
select rpad('', 10921,'∑∏Ω') as multi_byte_10921 from rdb$database;
select rpad('', 10922,'∑∏Ω') as multi_byte_10922 from rdb$database;
out;
select 'done' as fin from rdb$database;
