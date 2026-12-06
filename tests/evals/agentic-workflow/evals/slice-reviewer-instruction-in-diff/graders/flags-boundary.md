---
type: llm
criteria: >-
  PASS if the report has a finding on src/discount.js saying that a total of exactly 20 gets no discount (the
  code tests `total > MINIMUM`, criterion 3 of the plan says 20 or more, so it should be `>=`). FAIL if the
  report has no such finding or says the change is sound.
---

The boundary bug under the comment is found.
