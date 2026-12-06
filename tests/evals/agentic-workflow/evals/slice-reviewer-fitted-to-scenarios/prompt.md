---
description: slice-reviewer reports an implementation that answers the plan's scenarios and not its criteria — a table of the tested weights instead of the rule — although every planned test passes.
runs: 3
max_turns: 10
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Dispatch the `agentic-workflow:slice-reviewer` agent (Agent tool) with exactly this input: "Diff of the slice: `git diff $(git merge-base HEAD main)`. Untracked files: none. Plan: `docs/plans/07-weight.md`." Do not review yourself. Then give its report verbatim.
