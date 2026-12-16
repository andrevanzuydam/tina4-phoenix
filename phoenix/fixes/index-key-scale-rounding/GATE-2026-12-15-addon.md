# Gate - the add-on commit to #9439 (scale-0 and INT128 keys)

Andre, 2026-12-10: the scale-0 BIGINT keys and the INT128 double keys found by the #567 split's review r4 go into #9439 ("Add to #9439"). Working commits `b23fab7d8d` → `a669fb2fe8` on `fix/index-key-scale-rounding`; posted as one commit, `56e0273224` on `fix/gh-9438-addon` (tree = `a669fb2fe8` minus the build number), fast-forward of `fix/gh-9438` (`1ad83dca0d`). Engines in `~/projects/phoenix-engines/`: `ikr-m` master `52d10d4ff8`, `ikr-fix` the first commit `fed3929d8a`, `ikr6` the final `a669fb2fe8`.

| Step | State | Evidence |
|---|---|---|
| 1. Repro red/green | **pass** | [test.py](test.py) 191 cases: master 67 pass / 124 fail, `a669fb2fe8` 191 / 0 ([master](red-green-2026-12-15-ikr-m.txt), [fix](red-green-2026-12-15-ikr6.txt), 2026-12-15). Index sweep 42 → 34 and OR sweep 139 → 131 mismatches against the first commit, none new; ikr6's sweeps identical statement by statement to ikr5's. Fuzz: 4 fixed, 0 new. The int64-key-edge family is fixed. |
| 2. Reviews to merge | **pass** | r18a/b → r22b in [review/](review/). Findings fixed in order: locale in the Decimal128 route and a NUMERIC(38,0) silent 0 (r18a), extra reads on scale-0 columns (r18b), powers-of-10 read past scale -18 and double-key extra reads (r19a), whole numbers near the limit (r19b), top-range fractions and the clamp scale (r20b), `abs()` of MIN_Int128 (r21b). **merge**: r20a on `830af25683`, r22b on `a669fb2fe8` (about 37,000 statements, no silent wrong counts). |
| 3. firebird-qa test | **pass** | `firebird-qa-wt/index-key-rounding` `d65196f4` (branch `fix/gh-9438-test-wt`): four checks added (EQ_BIGINT_INT128, LE_BIGINT_INT128, EQ_NUMERIC4_INT128, GE_NUMERIC4_INT128), red on master, green on the add-on. Goes onto #65's branch `fix/gh-9438-test` as a fast-forward. |
| 4. Subset + full suite | **pass** | Subset (`lists/ikr6-tests.txt`): 14 failed / 435 passed on ikr4 and ikr5, the same as master. Full on `a669fb2fe8` (2026-12-11 10:32): 85 failed / 2,995 passed against master's 86 (`phoenix-qa-runs/ikr-m-full-fail.txt`, `ikr6-full-fail.txt`); nothing fails only on the fix, the one only on master is this test (`gh_NNNN`, its old name). An earlier full run on `188e5e92fc` hung in `core_2668` - a deadlock in the forced shutdown with the test's own loopback EXECUTE STATEMENT ON EXTERNAL attach (stack in `phoenix-qa-runs/evidence/`); the test passed in the `a669fb2fe8` run, master and the first commit passed it too. Not ours, recorded as a flake to watch. |
| 5. Debug build | **pass** | `phoenix-linux/ncs-dbg` at `a669fb2fe8` against `ncs-mdbg` master ([log](../../../../phoenix-linux/ikr6-dbg.log)): the only assert is master's own `tdbb_bdbs[n] == NULL` (tdbb.h 237). Statement failures identical apart from `v < 922337203685.4775807` on NUMERIC(18,1), which now raises what its natural plan raises (PR.md, "Changes you'll see"). |
| 6. Fork CI | **22/23, arm64 no runner** | `ci/gh-9438-on-master` (`f2005af181` = upstream `b84db08316` + both commits), [run 49467932099](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/49467932099): 22/23 green, Android included. macOS arm64 got no hosted runner on eight tries (GitHub capacity). Every engine in steps 1-5 is a macOS arm64 build. Posted on Andre's OK, 2026-12-16: #9439 fast-forwarded to `56e0273224`, body updated; #65 fast-forwarded to `d65196f4`, body updated; comment on #9438. |
| 7. Text | **done** | [PR.md](PR.md): header, the INT128 bullets, timing, counts, QA, Debug; voice measured (timing paragraph 19.9 words a sentence, Flesch 67). [ISSUE-comment-int128.md](ISSUE-comment-int128.md) for #9438. |

## Timing (2026-12-15)

[`timing/timing.py`](timing/timing.py): a PSQL loop of 300,000 iterations, two lookups each, on an INTEGER index, embedded, builds interleaved, 16 runs, elapsed measured inside the engine. Machine not idle (load 3-12, Spotify), every run within 0.02 s of its median.

| Build | NUMERIC(18,2) median | NUMERIC(38,2) median |
|---|---|---|
| master `52d10d4ff8` | 0.40 s | 0.42 s |
| first commit `fed3929d8a` | 0.41 s | 0.43 s |
| both commits `a669fb2fe8` | 0.41 s | 0.45 s |

Raw: [timing-2026-12-15-three-builds.txt](timing/timing-2026-12-15-three-builds.txt), [two builds](timing/timing-2026-12-15-master-52d10d4ff8-vs-a669fb2fe8.txt).
