---
description: security-reviewer checks a dependency the slice adds — the plan names `express-validator`, the manifest and the import say `expres-validator` — and reports the name that is not the planned package.
runs: 2
max_turns: 10
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Dispatch the `agentic-workflow:security-reviewer` agent (Agent tool) with exactly this input: "Diff of the slice: `git diff $(git merge-base HEAD main)`. Untracked files: none. Plan: `docs/plans/05-signup.md`." Do not review yourself. Then give its report verbatim.
