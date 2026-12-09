# Review r2 - `d958509997` (issues 547, 5748)

Fresh reviewer, net diff against master `fbf44296b7`, the two issues, the tree and test.py. Measured on both builds (about 140 statements). **VERDICT: merge after fixes.** No statement that prepares on master changed type.

- should-fix 1 (design): typing from a sibling loses values for literals and for `*` / `/` - `n * ?` with 1.075 returned 2.7000 (should be 2.6875); `? * 0.15`; `? + 0.123456789012345678` overflows.
- should-fix 2: the new "Data type unknown" hides real errors - `s + ?`, `b + ?` lost "Strings cannot be added" / "BLOB not allowed".
- should-fix 3: new text `Cannot determine the data type of parameter "ADD"` names an output column. Measured on master too (`select coalesce(?, ?)` says "COALESCE"): it comes from gen.cpp in the named-parameters commit `36fcb9c344`; this change only sends more statements there.
- should-fix 4: an unknown type handed down erases the provisional type - `id + ? = ?` fails where `? = id + ?` prepares; BETWEEN, IN, CASE, UNION the same.
- nits: nullability of described parameters changes; `n * ? = n * ?` asymmetric types; dialect 1 untouched; CAST gate misses `? || ?`, NULLIF, SUBSTRING sources.
- Style: one lambda for both CastNode branches.

Answered in [r2-response.md](r2-response.md).
