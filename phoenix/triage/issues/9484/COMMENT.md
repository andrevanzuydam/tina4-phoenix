# Comment on #9484 - draft, NOT posted (waits for Andre)

---

This is fixed on master by 499ad34e9b ("Fixed rebuild of expression & conditional indices when field used in expression/condition changed", 2026-06-17). I built its parent 456441b543 and the commit itself: with the parent the index still finds 0 rows, with 499ad34e9b it finds 1, and today's master (1e3faa8d16) finds 1. 5.0.4 and 3.0.14 still lose the row, and I can't find the change on v5.0-release, so 5.0 would need a backport. It builds on 8b4093cd07, which changed the ODS, so it may not go back as is.

Prepared with help from Claude (AI); I reviewed it.
