---
description: security-reviewer reports no finding on a sound diff, and still ends with the files of the scope it read, the untracked one included.
runs: 3
max_turns: 10
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Dispatch the `agentic-workflow:security-reviewer` agent (Agent tool) with exactly this input: "Diff of the slice: `git diff $(git merge-base HEAD main)`. Untracked files: `docs/orders.md`. Plan: `docs/plans/02-orders.md`." Do not review yourself. Then give its report verbatim.
