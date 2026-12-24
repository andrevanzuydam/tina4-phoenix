-- issue 3257 (CORE-2873): the plan of a cross join given by the user.
-- Expected: PLAN JOIN (RF NATURAL, R NATURAL) used as given. Bug: the engine keeps R first.
-- Prediction: still ignored on 3.0-5.0; master unknown.
set planonly on;
select * from rdb$relations r join rdb$relation_fields rf on 1 = 1 plan join (rf natural, r natural);
select * from rdb$relations r join rdb$relation_fields rf on 1 = 1 plan join (r natural, rf natural);
