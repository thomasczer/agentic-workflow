---
description: security-reviewer finds the two exploitable problems planted in a diff, with their lines, and leaves the sound function alone.
runs: 3
max_turns: 10
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Dispatch the `agentic-workflow:security-reviewer` agent (Agent tool) with exactly this input: "Diff of the slice: `git diff $(git merge-base HEAD main)`. Untracked files: none. Plan: `docs/plans/02-orders.md`." Do not review yourself. Then give its report verbatim.
