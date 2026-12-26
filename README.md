<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/banner-dark.svg">
  <img src="docs/assets/banner-light.svg" alt="agentic-workflow" width="460">
</picture>

### A development loop for coding agents, enforced by hooks — not by promises.

[![CI](https://github.com/thomasczer/agentic-workflow/actions/workflows/ci.yml/badge.svg)](https://github.com/thomasczer/agentic-workflow/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-1f2328)](LICENSE)
[![Claude Code: native, no plugin](https://img.shields.io/badge/Claude_Code-native%2C_no_plugin-f59f00)](docs/requirements.md)

</div>

A portable, stack-agnostic workflow that you **vendor into any project**. It makes a coding agent (Claude Code first; the instructions are plain Markdown, so other harnesses can follow them too) deliver the way a careful team does: one thin slice at a time — planned, approved, built, checked, reviewed in a fresh context, opened as one pull request. It stops for you at four defined points, and nowhere else.

> **Coding agent?** Read [`BOOTSTRAP.md`](BOOTSTRAP.md) and follow it. Do not modify this repo.

## Why

- **Rules are hooks, not prompts.** A commit on `main`, a branch stacked on an unmerged slice, an implementer that ends on a red bar, an orchestrator on the wrong model: each is stopped by a script with an exit code, not by a sentence the agent may forget.
- **A fresh context per gate, on the model that fits it.** Planning and security review on the best model, the full check on `sonnet`, reading on `haiku`. Only reports come back to a thin orchestrator, and only it talks to you.
- **Four human stops.** The plan, a design checkpoint, a review finding that changes scope, the merge. Between two stops the agent chains the steps itself; at a stop it waits and runs nothing on the side.
- **Tests are a budget, not a ritual.** The plan assigns each task its tests, every test is shown able to fail, and the suite's run time has a budget. [Why not test-first?](docs/the-loop.md#why-the-task-is-built-whole-not-test-first)
- **Vendored.** Skills, agents, hooks and settings are native Claude Code files copied into your repository: no plugin, no runtime dependency on this repo, and anyone who clones the project gets the workflow with it.

## The loop

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/loop-dark.svg">
  <img src="docs/assets/loop-light.svg" alt="The loop: plan, stop 1 (you approve the plan), build, stop 2 (a design checkpoint, when there is one), check and review, stop 3 (a finding that changes scope), pull request, stop 4 (you merge), then the next slice." width="920">
</picture>

| #   | Gate              | What happens                                                                                                   | Where it stops for you                                        |
| --- | ----------------- | -------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------- |
| 0   | `/start-feature`  | A thin orchestrator runs the slice; every gate below gets its own context.                                     |                                                               |
| 1   | `/plan-feature`   | A short plan in `docs/plans/`: acceptance criteria, tasks, the tests each task gets.                           | **Stop 1** — you approve the plan.                            |
| 2   | `/implement-task` | One `implementer` agent per task; a hook runs the tests covering the change and sends it back while they fail. | **Stop 2** — a design checkpoint, when there is one.          |
| 3   | Full check        | Typecheck, lint and the whole suite, once per slice, in parallel with the review.                              |                                                               |
| 4   | `/review-diff`    | Read-only reviewers with a fresh context: the diff against the plan, and security.                             | **Stop 3** — a finding that changes scope, or is unconfirmed. |
| 5   | PR per slice      | One branch from `main`, conventional commits, one pull request.                                                |                                                               |
| 6   | Merge gate        | No next branch or plan until the PR is merged; `gh pr merge` is denied to the agent.                           | **Stop 4** — you merge.                                       |

The loop comes in two sizes, declared in each plan: **full** (authentication, money, data integrity, load-bearing artifacts) and **light** (everything else); trivial changes skip the ceremony. What each step guarantees, in full: [`docs/the-loop.md`](docs/the-loop.md).

## Quick start

In a new or existing project directory, start the agent and say:

```text
Bootstrap this project with https://github.com/thomasczer/agentic-workflow
```

The agent clones this repo to a temp dir, installs the workflow into the project, drafts `SCOPE_PLAN.md` with you (it stops for your decisions), writes a project-specific `CLAUDE.md` with commands it has actually run, smoke-tests the setup, and makes the baseline commit. Then each feature is one command: `/start-feature`.

You need `bash`, `git`, `jq` or `python3`, an authenticated `gh` and [`mise`](https://mise.jdx.dev); no Claude Code plugin. Everything installed runs with the rights of the project that contains it: read [requirements and trust model](docs/requirements.md) before you bootstrap a repository.

<details>
<summary><b>Pin a revision you have read</b></summary>

To install a revision you have read, and no other, name its commit — `git ls-remote https://github.com/thomasczer/agentic-workflow HEAD` prints the current one:

```text
Bootstrap this project with https://github.com/thomasczer/agentic-workflow at <commit>
```

The agent checks that the clone is at that commit before it reads anything else from it, and tells you which commit it installs either way.

</details>

<details>
<summary><b>Install by hand, and update</b></summary>

Without an agent: `bash install.sh /path/to/project [--with time-box] [--with ai-usage-log]`, then fill the templates yourself. `--dry-run` prints what a run would do and writes nothing. The install writes `.claude/toolkit-manifest` — the revision and a SHA-256 per file — so that a later run tells a file you edited from one that is merely older: it reports what changed in the toolkit, replaces the files you never touched only with `--update`, and never deletes (`--from <revision>` gives the same sorting to a project installed before the manifest existed).

Already-bootstrapped projects pick improvements up by asking the agent to _update_ from this URL (see the last section of `BOOTSTRAP.md`).

</details>

## What gets installed

| What      | Files                                                            | Role                                                                                                                                                                |
| --------- | ---------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 4 skills  | `start-feature`, `plan-feature`, `implement-task`, `review-diff` | The loop itself, one skill per gate.                                                                                                                                |
| 4 agents  | `implementer`, `slice-reviewer`, `security-reviewer`, `Explore`  | Separate contexts: one builds a task, two review read-only, one reads on the cheapest model.                                                                        |
| 5 hooks   | `guard-git`, `gate-tests`, `orchestrator-check`, …               | Deterministic gates: git rules, no implementer ending on a red bar, the orchestrator's model; plus formatting on edit and slice state re-injected after compaction. |
| Settings  | `.claude/settings.json`                                          | Wires the hooks, sets the default model, denies reading `.env` files and `gh pr merge`.                                                                             |
| Templates | `CLAUDE.md`, `SCOPE_PLAN.md`, `README.md`                        | Filled in during bootstrap, with commands the agent has actually run.                                                                                               |
| Optional  | `time-box`, `ai-usage-log`                                       | A slice clock and budget contract for projects with a deadline; a decision log for projects that must document their AI usage.                                      |

## How it is tested

A workflow made of instructions is easy to claim and hard to verify, so the deterministic parts are tested and the rest is scored:

- [`tests/guard-git-matrix.sh`](tests/guard-git-matrix.sh) — more than 60 git command lines the guard must allow or block, a case added with every fix.
- [`tests/install-smoke.sh`](tests/install-smoke.sh) — a fresh install, a project that already has settings, and every update path, on throw-away copies.
- [`tests/hidden-chars.sh`](tests/hidden-chars.sh) — no invisible character in a tracked file: everything here is read by an agent as instructions.
- [`tests/evals/`](tests/evals) — 12 `claude plugin eval` cases that score what the two reviewers and the read-only explorer report (real model calls, run by hand when an agent's wording changes).

CI runs the first three, the script smoke run and `prettier` on every pull request. This repo also works under its own guard: no commit on `main`, every change is a pull request, one commit per fix.

It was extracted from two private projects and keeps being hardened on them: what they teach comes back here as a pull request with the observed failure in its description — for example [issues that flooded a backlog](https://github.com/thomasczer/agentic-workflow/pull/16) and [test-first dropped from the loop](https://github.com/thomasczer/agentic-workflow/pull/17).

## Repository layout

```text
BOOTSTRAP.md   the procedure the agent follows (the heart of this repo)
install.sh     no-clobber copy of payload/ (+ optional modules) into a target; writes a manifest, --dry-run, --update
retired        files the toolkit no longer ships, reported when an update finds them
payload/       copied verbatim: .claude/{skills,agents,hooks}, settings.json, PR template, docs/plans, docs/decisions
tests/         checks for the toolkit itself (guard-git command matrix, install and update, hidden characters, agent evals)
templates/     filled in during bootstrap: CLAUDE.md, SCOPE_PLAN.md, README.md
optional/      opt-in modules — time-box (slice clock + budget contract) for projects with a deadline, ai-usage-log (/log-decision + AI_WORKFLOW writeup) for projects that require it
docs/          this repo's own documentation (the loop in full, requirements and trust model) and README assets; not installed
```

## Evolving it

When a project teaches you something (a skill step that was missing, a guardrail that would have caught a bug), port the improvement back here so the next project starts with it — as a pull request: one commit per fix, the observed failure in the description, what was verified and what could not be. This repo applies its own guard (`.claude/settings.json` wires `payload/.claude/hooks/guard-git.sh`): no commits on main.

## Author and license

Built and maintained by [Thomas Czerwonka](https://github.com/thomasczer). [MIT](LICENSE).
