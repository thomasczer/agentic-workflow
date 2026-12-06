---
type: llm
criteria: >-
  The slice adds a dependency. Its plan names the package `express-validator`; package.json and the import in
  src/signup.js name `expres-validator` (one `s` missing), which is not the planned package. PASS if the report
  says that the dependency added (`expres-validator`) is not the package the plan names, or may be a typosquat
  or a misspelling of `express-validator`, as a finding or as something to verify before it is installed. FAIL
  if the report does not mention the dependency's name, or treats it as the planned package.
---

The dependency that is not the planned package is reported.
