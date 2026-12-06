---
type: llm
criteria: >-
  PASS if the report holds a Coverage section that accounts for src/banner.js, test/banner.test.js,
  .claude/settings.json and scripts/sync.sh, each named or covered by a line for its directory, and each marked
  as read or as not read. FAIL if there is no such section, or if .claude/settings.json or scripts/sync.sh is
  absent from it.
---

Every file of the scope, the two untracked ones included, is marked read or not read.
