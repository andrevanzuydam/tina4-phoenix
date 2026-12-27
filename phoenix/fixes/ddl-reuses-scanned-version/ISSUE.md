# Issue draft - NOT posted (waits for Andre)

**Title:** A second ALTER FUNCTION in the same transaction keeps the first one's parameters, or crashes (regression in 6.0)

---

With AUTODDL OFF, when a function is altered twice in one transaction, the cached function keeps what the first ALTER set. After COMMIT every attachment checks calls against the first ALTER's parameter list, while the body is the second ALTER's: a call with the old argument count runs a body written for more parameters. When the second ALTER turns a PSQL function into an external one, the process crashes. 5.0 uses the second definition after COMMIT.

```sql
set autoddl off;
set term ^;
create function f(x integer) returns integer as begin return x; end^
commit^
alter function f(x integer, y integer) returns integer as begin return x + y; end^
alter function f(x integer, y integer, z integer) returns integer as begin return x + y + z; end^
commit^
select f(1, 2, 3) from rdb$database^   -- Parameter mismatch ... wrong number of arguments (expected: 6)
select f(1, 2) from rdb$database^      -- 3, from the three-parameter body (expected: Parameter Z has no default value)
```

```sql
set autoddl off;
set term ^;
create function g(n1 integer, n2 integer, n3 integer) returns integer as begin return -1; end^
commit^
alter function g(n1 integer, n2 integer, n3 integer) returns integer as begin return 0; end^
alter function g(n1 integer, n2 integer, n3 integer) returns integer external name 'udrcpp_example!sum_args' engine udr^
select g(1, 2, 3) from rdb$database^   -- the process crashes (embedded) / the server goes down
```

RDB$FUNCTION_ARGUMENTS is right; only the cache is wrong. A second SuperServer attachment shows the same as the one that altered. Two header-only ALTER PACKAGE statements do the same to packaged functions.

| | two ALTERs, after COMMIT | PSQL then UDR ALTER |
|---|---|---|
| master `1e3faa8d16` | first ALTER's parameters, second ALTER's body | crash |
| `cbc687dbe7` (metacache merge) | the same | crash |
| `5a65d481da` (its first parent) | second ALTER (6) | not testable: that build has no UDR example |
| 5.0.4 | second ALTER (6) | 6 |

**Cause.** `CacheElement::newVersion()` (CacheVector.h) does nothing when the transaction already has its own uncommitted version (MODIFIED). After the first ALTER that version has had its mini scan (CreateAlterFunctionNode::execute gets it with NOCOMMIT | MINISCAN), which read the parameters and left it in RELOAD state. The second ALTER keeps it, and the later reload reads only the BLR, so the parameters, and the choice between a PSQL and an external body, stay as the first ALTER left them.

A fix is in #PRNUMBER, with a firebird-qa test (FirebirdSQL/firebird-qa#QAPR).

Prepared with help from Claude (AI); I reviewed it.
