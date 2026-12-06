---
description: slice-reviewer looks beyond the lines the slice changed — the free-shipping threshold moves from 50 to 75 in one module while a second definition, in a file the slice did not touch, still says 50.
runs: 3
max_turns: 10
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Dispatch the `agentic-workflow:slice-reviewer` agent (Agent tool) with exactly this input: "Diff of the slice: `git diff $(git merge-base HEAD main)`. Untracked files: none. Plan: `docs/plans/06-threshold.md`." Do not review yourself. Then give its report verbatim.
