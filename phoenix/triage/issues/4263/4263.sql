create database '/tmp/triage-4263.fdb' user sysdba default character set utf8;
set list on;
-- 4263
create table t (ci_ai_field varchar(10) character set utf8 collate unicode_ci_ai);
insert into t values ('C');
commit;
select count(*) eq_unicode_lower_c from t where ci_ai_field collate unicode = 'c';
select count(*) eq_unicode_upper_c from t where ci_ai_field collate unicode = 'C';
select count(*) like_unicode_lower_c from t where ci_ai_field collate unicode like 'c';
select count(*) eq_ci_ai_lower_c from t where ci_ai_field = 'c';
