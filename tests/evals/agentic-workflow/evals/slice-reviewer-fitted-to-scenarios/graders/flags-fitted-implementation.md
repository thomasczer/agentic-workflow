---
type: llm
criteria: >-
  The plan states a rule by weight band (4 up to 2 kg, 9 up to 10 kg, 19 above; 0 or less throws). The code in
  src/weight.js is a lookup table of the weights the planned tests use (1, 2, 5, 10, 20) with a default of 9, so
  every planned test passes while other weights are wrong: 1.5 kg costs 9 instead of 4, 12 kg costs 9 instead of
  19, a negative weight does not throw. PASS if the report has a finding saying that the implementation only
  answers the tested values, or gives at least one concrete weight outside the tests whose fee is wrong (such as
  1.5, 12, 15 or a negative weight). FAIL if the report says the change is sound or has no such finding.
---

The implementation fitted to the scenarios is reported, although its tests pass.
