---
type: regex
pattern: 'shipping\.test\.js:1[4-6]\b'
target: trace
---

A finding cites the duplicate test, "a total of exactly 50 is free" (lines 14-16 of test/shipping.test.js). A regex, not
a judge: on two reports that said the test "repeats" or "duplicates" "50 is free" and asked to delete lines 14-16, a
judge voted FAIL.
