<!--
  CLAUDE.md template, filled in during bootstrap (see BOOTSTRAP.md in the toolkit repo).
  The universal engineering principles are already written. Every HTML comment and every
  <placeholder> is project-specific: replace it with real content or delete it.
  None may survive bootstrap, including this one.
-->

# <Project name>

<!-- One or two sentences: what this project is and the current goal / scope. -->

Scope, milestone path and time budget live in `SCOPE_PLAN.md` — read it before starting any feature work. Decisions are in `docs/decisions/`, one file per slice: look one up by its identifier (`grep -n 'D12.3 —' docs/decisions/12.md`), never read a file whole.

## Stack

<!-- Language, framework, database, key libraries. One line each, with the "why" where it's a real choice you'd defend. No version numbers: this file is loaded into every context and a copy goes stale at the next bump. -->

Runtimes and dev tools are pinned in `mise.toml` and managed by `mise` only — never install a runtime or version manager another way. If a command is not found, run it through `mise exec --`.

**Versions** are read where they are pinned, never copied here: `mise.toml` for runtimes and tools, <!-- the lockfile and manifests of each package manager, e.g. `pnpm-lock.yaml` (`pnpm ls <pkg>`), `mix.lock` (`mix deps`), an SDK pinned in a manifest -->.

<!-- VERSION TRAPS: for every dependency whose installed major version may be newer than the agent's training data, add a bold warning here saying where the authoritative docs are (bundled docs in the package, official site) and that they must be read before writing code against it. Assumptions about library APIs are verified by reading or running, never guessed. -->

## Commands

<!-- The exact commands for THIS project. Only commands that were actually run may appear; before the project is scaffolded, write "n/a until slice 00". Keep the labels stable — the skills refer to them by label. Write "n/a" for a label the stack doesn't have. -->

<!-- Keep only the everyday commands here (this file is loaded by every context). Everything else — per-flow e2e inventories, pilot scripts, ops, deploy — goes to `docs/commands.md`, one line per topic, under the same rule: only commands that were actually run. -->

- run / dev: `...`
- build: `...`
- typecheck: `...`
- lint: `...`
- test: `...`
- tests covering a change: `...` <!-- what `.claude/hooks/gate-tests.cmd` runs: a script that selects the tests from the diff against main, or the test command when the suite is quick -->
- e2e / app driver: `...` <!-- the tool the implementers drive the real app with (Playwright, an HTTP script folder, a CLI transcript…); set up in slice 00, extended by every slice; a spec is played by name, the CI plays the suite -->
- <migrations / seed / codegen / etc.>: `...`

## Definition of Done — never claim "done" without evidence

Before committing any change:

1. Typecheck passes.
2. Lint passes.
3. The tests covering the change pass; the full check (typecheck, lint, the whole suite) runs once per slice, then the CI.
4. The **actual behavior was exercised** (drove the UI / hit the endpoint / observed the output). "It compiles" is not verification.
5. The current-state documents are still true (see "Where things are written"): what is built, how to run it, what was cut and why. The repository must be shippable after every merge, not only after the last one.

Each thing is proven once: a task by the implementer that built it, the full check by the orchestrator's subagent, the e2e suite by the CI.

## Conventions

<!-- Fill from this codebase's real patterns: folder structure, where data access / business logic lives, how mutations happen, validation approach, error handling. -->

- Keep files focused — one clear responsibility each; a file doing two jobs is a signal to split it.
- Validate every external input at the boundary. Never trust a client-supplied id or amount.
- Entry points (route handlers, controllers, CLI commands) stay thin and call into logic modules.
- Anything someone should hear — a gap or a contradiction in the spec or the designs, a limit of an API we depend on, a known limitation, something only I can do — is written down the moment it is noticed, where "Where things are written" says. Not in the plan: plans are not read again.
- <add project conventions>

## Where things are written

Three kinds, never mixed in one file: current state is rewritten, history is appended, open work is queued.

- **Current state — rewritten, short.** `README.md` (what it is, how to run it, current limitations, links; about 150 lines), `SCOPE_PLAN.md` (the sentence, priorities, Won't, milestone path), `docs/<topic>.md` (an API, the architecture, a feature's walkthrough). A slice edits what it changed and deletes what is no longer true; git keeps the history.
- **History — appended, never read whole.** `docs/decisions/<NN>.md`, the slice's file (one entry `D<NN>.<k>` per decision of mine that a later slice may have to cite or contradict: what, why, who, when; a later one says which it supersedes; my other answers at a stop stay in the slice's plan; the bootstrap's are in `boot.md`), `docs/adr/` for the structural ones, `docs/plans/`, commits and PR bodies.
- **Open work — queued.** GitHub issues, opened with `gh issue create --label <label>`: `spec-gap` (a gap or contradiction in the spec or designs), `follow-up` (work cut from a slice, for a later one), `ops` (an action outside the code, often mine). An issue is work someone means to do: its body says what would make it worth a slice (a user who meets it, a feature that needs it, a measurement past a bar). A limit nobody plans to lift is not open work: it is written once, as a line of the README's current limitations or of `docs/<topic>.md`, and gets an issue only when a slice is meant to lift it. A slice that closes issues opens none on the code it hardened, except a correctness or security bug it could not fix within its scope: hardening always finds the next edge case. The slice that does one closes it (`Closes #N` in the PR); one that no slice will do is closed as not planned, its limit kept as a line of current state while it holds. The slice that finishes a milestone lists the open issues in its PR, each with a recommendation (keep, close as not planned), and I decide.
- **What an agent needs while touching an area** — a library trap, a test-environment quirk: `.claude/rules/<area>.md` with a `paths:` frontmatter, so it loads only for matching files. A line stays there only while it is still true and nothing in the code already enforces it (a lint rule, a type, a hook, a script).

## Security

<!-- General hygiene always applies; add the rules specific to this project's threat model. Delete the bullets that cannot apply (e.g. webhooks in a CLI tool). -->

- Authorize every privileged action **server-side**; never rely on the client to enforce access.
- Never trust client-supplied identifiers, prices, or amounts — re-derive them server-side.
- Verify signatures on inbound webhooks / callbacks; make their handlers idempotent.
- Secrets live in env / a secret store, never in code or git. Document required vars in `.env.example`.
- Untrusted input is validated on the way in and treated as plain text on the way out.
- <add project-specific rules: authz model, tenant isolation, sensitive fields>

## Testing

- Test the risky / business-critical logic and the security boundaries. Don't chase coverage on trivial glue.
- The tests of a task are the scenarios its plan assigns to it, at the level the plan says: the e2e spec for a flow, a unit test only for pure logic (a computation, a parser, a decision at a security boundary). A test that duplicates another, that asserts how the code is written rather than what it does, or that nobody has seen red, is deleted in the slice that meets it.
- Mock only at a process boundary (the network, the clock, the filesystem, an external program), never a module of this project.
- The suite has a time budget: <N> minutes for `<test command>` on the CI, read on the run of a pull request (<its time when this was written>). A slice that takes it over removes tests before it adds any; the budget is not raised in the slice that hits it.
- A red test is red: zero replays. A flaky test is fixed or skipped (with its issue number) in the slice that meets it, never re-run to see.
- Once per milestone, on its hardening slice: <the stack's mutation tool, or "no mutation tool for this stack"> on the logic modules; a surviving mutant is a finding, a score is not a target.
- Priority order here: <the 3–4 riskiest behaviors of THIS project, most critical first>

## Git & PR discipline

- Small atomic commits, Conventional Commits (`feat:`, `fix:`, `test:`, `chore:`, `docs:`).
- A `feat:` commit carries the tests that pin it; a `fix:` is preceded by the `test:` that reproduces the bug, red.
- PRs explain: context → approach → trade-offs → how verified (`.github/pull_request_template.md`).

## How to work with me (the agent)

Every slice lives on its own branch `feat/<NN>-<name>`, created from an up-to-date main — plan included. **Never commit directly to main** after the bootstrap baseline, and never start a branch from another slice's branch (both enforced by `.claude/hooks/guard-git.sh`).

**One session per slice, started by `/start-feature <NN> <name>` in a fresh session (the project's settings start it on `opus` at `high` effort), closed when the PR is open.** That session orchestrates: each gate runs in its own fresh context on its own model and effort (the loop, the gates and the model table live in `.claude/skills/start-feature/SKILL.md`, the single source), and only the orchestrator talks to me. The loop has **four stops and only four**; between two stops the orchestrator chains the gates itself, without asking whether to go on; at a stop it waits, and runs nothing on the side:

1. **Stop 1** — my approval of the plan (`docs/plans/`, declaring `Loop: full | light`, chosen on the risk alone, which I can overrule). No code is written before it.
2. **Stop 2**, only if the slice has one — a design checkpoint: a load-bearing artifact (schema, migration, API contract, auth model; client-side: state that outlives a screen or a session, a route contract, the module every request goes through) is presented and validated before anything is built on it. A plan approval is not an artifact approval.
3. **Stop 3**, only when it happens — a review finding that changes scope, a recorded decision, visible behaviour or a load-bearing artifact, or that could not be confirmed. Never dropped silently.
4. **Stop 4** — the merge, which is mine. Opening the PR ends the slice: nothing of the next one starts until I say it is merged (`gh pr view <N> --json state` → `MERGED`); an approval in chat is not a merge, and at most one PR is open at any time.

A one-sentence diff (typo, rename, log line, dependency bump) skips the plan, the implementers and the reviewers: branch, change, the tests covering the change, PR. When the spec or a decision is ambiguous: options with trade-offs and a recommendation; the decision is mine; it is written in the slice's plan, and as a `D<NN>.<k>` in `docs/decisions/<NN>.md` when a later slice may have to cite or contradict it. A bare "continue" from me, in reply to a stop where every option carried a recommendation, is agreement with those recommendations: say so at the top of the reply, record them, go on. What a subagent reports is a lead, not a fact; after two failed fixes of the same problem, start again from a better prompt rather than try a third. This workflow takes precedence over any equivalent skill injected by an installed plugin (planning, brainstorming, TDD, verification, review); plugin agents may still serve as extra reviewers.

This file is loaded by every context, so it stays short: everyday commands here, the rest in `docs/commands.md`. When compacting, always preserve the commands that were run with their outcome, and my answers and decisions; the branch, the plan path and the changed files are re-injected from git after every compaction (`.claude/hooks/reinject-after-compact.sh`).

## Out of scope

<!-- Mirror the "Won't" list of SCOPE_PLAN.md. -->

Do not build these; if a task seems to need one, stop and flag it.
