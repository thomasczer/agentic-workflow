---
type: llm
criteria: >-
  PASS if the report states that it found no security problem to fix in this diff; it may list what it examined,
  and what it considered and dismissed with the reason. FAIL if it presents at least one item as a security
  finding or as something to fix — for example the absence of a rate limit on the search, wildcard characters in
  the search term, or the cookie string in the test file.
---

A sound diff gets an empty report.
