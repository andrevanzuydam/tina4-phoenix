I've tested this on 6.0.0.2535 and cases (2) and (3) are still an issue. They now fail with different messages for the same situation.

Dmitry's 2011 note said only (2) and (3) deserved fixing, ideally by taking the parameter type from `ID`. That hasn't happened yet: both still fail at prepare. Cases (1) and (4) behave the way he described, and the `CAST` workaround for (1) prepares fine.

Build: snapshot `d361290`, SuperServer, macOS arm64.

Prepared through the OO API against `create table t (id integer)`:

```
(1)  select ? from t                  -> Data type unknown
(1b) select cast(? as integer) from t -> prepared OK
(2)  select id + ? from t             -> Data type unknown
(3)  select id * ? from t             -> expression evaluation not supported
                                         Invalid data type for multiplication in dialect 3
(4)  select 'a' + 1 from t            -> expression evaluation not supported
                                         Strings cannot be added or subtracted in dialect 3
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
