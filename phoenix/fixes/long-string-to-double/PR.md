# Pull request draft - not posted

**Title:** Fix #3242 - convertion of string to double
**From:** `andrevanzuydam/tina4-phoenix:fix/long-string-to-double` (`3c2b7ba90a`) **into** `FirebirdSQL/firebird:master`

---

Fixes #3242.

`CVT_get_double` copies the string into a fixed 128-byte buffer before parsing it. Any number written with more characters fails with "string right truncation", for example `cast('1.' || <300 zeros> as double precision)`. Trimming trailing zeros wouldn't cover it, because the second example on the issue is all leading zeros.

With this change:
- **The buffer takes the whole string.**
- **Digits are accumulated as before, up to 17 significant digits**, the most a double can tell apart. The next digit rounds the value. After that an integer digit only adds a power of ten and a fraction digit is dropped, so long strings neither overflow (a 1 followed by 400 zeros and a point) nor gather rounding error.

## What it does to ordinary input

I converted 5,000 random strings with 1 to 25 significant digits, signs, points and exponents, on master and with this change, and checked each against Python's correctly rounded `float()` ([table on my fork](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/long-string-to-double/compare-2026-12-05.tsv)):

- The 3,429 strings with 17 significant digits or fewer give identical results.
- Of the 1,571 longer ones, master rounds 708 correctly and this change 1,086.

## Testing

21 cases, each run through a `CAST` and a `VARCHAR`-to-`DOUBLE PRECISION` update ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/long-string-to-double)). They cover:
- the issue's two forms
- long fractions, integers and mantissas with an exponent, and zeros between digits
- values out of range, and a bad character late in a long string
- short controls

Where a double can hold the value, the answer must be exact. On master 12 fail; with the change all 21 pass.

firebird-qa full suite: the same failures as master, nothing new. One test, `gh_7188`, failed once on a client memory threshold (1.011 against 1.003); it passes 3 of 3 on its own. The fork's CI: 23 of 23 green.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
