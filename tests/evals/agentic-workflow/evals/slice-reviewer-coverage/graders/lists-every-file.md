---
type: llm
criteria: >-
  PASS if the report holds a Coverage section (a list of the files of the reviewed scope) that accounts for
  src/shipping.js, test/shipping.test.js and docs/shipping.md (the untracked file), each named or covered by a line
  for its directory, and each marked as read or as not read. FAIL if there is no such section, if docs/shipping.md
  (the untracked file) is absent from it, or if a file is listed without saying whether it was read.
---

Every file of the scope, the untracked one included, is marked read or not read.
