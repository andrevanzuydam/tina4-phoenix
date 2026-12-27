-- Issue 6123 (CORE5864) UTF8 + COLLATION UNICODE_CI on macOS crashes the engine.
-- Our log: Fixed - measured on macOS: database UTF8 COLLATION UNICODE_CI, =, DISTINCT and an index all work.
-- Expected (macOS, embedded): reporter's create.sql + test.sql run with no crash; inserts, = with other case,
-- DISTINCT and the PK index all work case-insensitively.
set sql dialect 3;
set names utf8;
create database '/tmp/r6123.fdb' page_size=8192 default character set UTF8 collation UNICODE_CI;
set autoddl on;
create domain TOKEN as varchar(50);
comment on domain TOKEN is 'An english language text token.';
create table TEXT_TOKENS (
    TEXT_TOKEN TOKEN not null,
    CONTEXT varchar(100)
);
alter table TEXT_TOKENS add constraint PK_TEXT_TOKENS primary key (TEXT_TOKEN);
comment on table TEXT_TOKENS is 'Contains english shortcuts for all database texts';
comment on column TEXT_TOKENS.TEXT_TOKEN is 'A shortcut for a english text';
comment on column TEXT_TOKENS.CONTEXT is 'Context where the text is used as information for the translator';
commit;
connect '/tmp/r6123.fdb';
insert into text_tokens values ('Hello', 'a');
insert into text_tokens values ('World', 'b');
insert into text_tokens values ('hello', 'dup in other case, expect PK violation');
commit;
set list on;
select count(*) eq_other_case from text_tokens where text_token = 'HELLO';
select count(distinct context) distinct_ctx, count(distinct upper(text_token)) d_tok from text_tokens;
select count(*) via_pk_index from text_tokens t where text_token = 'WORLD' plan (t index (pk_text_tokens));
select 'alive' state from rdb$database;
