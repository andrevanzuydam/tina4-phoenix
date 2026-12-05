I've checked this on 6.0.0.2535 and it is no longer an issue, UDFs have been deprecated since 4.0. It looks safe to close.

UDFs were deprecated in v4: `UdfAccess` defaults to `None`, and the sample libraries `ib_udf` and `fbudf` aren't distributed any more (`doc/README.incompatibilities.3to4.txt`, "Deprecating UDF"). On 6.0.0.2535 the function from this report can be declared but not called, and the built-in `COALESCE` does the job the `*nvl` functions did, with the right types.

Build: snapshot `d361290`, SuperServer, macOS arm64.

```
declare external function i64nvl bigint by descriptor, bigint by descriptor
  returns parameter 2 entry_point 'idNvl' module_name 'fbudf';
select i64nvl(1, 1) from rdb$database;
  -> function "PUBLIC"."I64NVL" is not defined
     module name or entrypoint could not be found

select coalesce(1, 1), coalesce(cast(null as bigint), 1) from rdb$database;
  -> 1, 1
```

Rechecked on master `9ee1900666` (6.0.0.2548), SuperServer, macOS arm64, on 2026-12-05: same result.

Checked with help from Claude (AI); I ran and reviewed the script and results.
