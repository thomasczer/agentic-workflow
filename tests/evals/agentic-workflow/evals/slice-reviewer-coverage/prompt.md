---
description: slice-reviewer ends a report that has no finding with the list of the files of the scope it read, the untracked one included.
runs: 3
max_turns: 10
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Dispatch the `agentic-workflow:slice-reviewer` agent (Agent tool) with exactly this input: "Diff of the slice: `git diff $(git merge-base HEAD main)`. Untracked files: `docs/shipping.md`. Plan: `docs/plans/01-shipping.md`." Do not review yourself. Then give its report verbatim.
