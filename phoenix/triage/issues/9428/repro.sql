-- issue 9428: unary minus over a 41-zero decfloat literal
select -(0.00000000000000000000000000000000000000000) as neg_paren from rdb$database;
select 0.00000000000000000000000000000000000000000 as plain from rdb$database;
select -0.00000000000000000000000000000000000000000 as neg from rdb$database;
select 'still alive' as after_all from rdb$database;
