-- Issue 5538 (CORE5259) LOWER()/UPPER() of Persian text in UTF8.
-- Our log: Fixed - UPPER and LOWER of 'علی' return it unchanged (no case in Arabic script).
-- Expected: LOWER and UPPER both return 'علی' unchanged, same octets as the input; also with COLLATE UNICODE.
create database '/tmp/r5538.fdb' user sysdba default character set utf8;
set names utf8;
connect '/tmp/r5538.fdb';
set list on;
select lower('علی') lo, upper('علی') up, iif(lower('علی') = 'علی' and upper('علی') = 'علی', 'unchanged', 'CHANGED') verdict,
       hex_encode(cast('علی' as varbinary(20))) hex_in, hex_encode(cast(upper('علی') as varbinary(20))) hex_up, hex_encode(cast(lower('علی') as varbinary(20))) hex_lo
from mon$database;
select lower('علی' collate unicode) lo_u, upper('علی' collate unicode) up_u from mon$database;
select upper('Ali علی') mixed_up, lower('ALI علی') mixed_lo from mon$database;
