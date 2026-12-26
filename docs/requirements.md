# Requirements and trust model

[← Back to the README](../README.md)

## Requirements

No Claude Code plugin needed — skills, four subagents, hooks and settings are all native. Some plugins compete with the loop (`superpowers`, `feature-dev`, `ralph-loop`, `security-guidance`: their own planning, build or review process, or hooks that restart work): the bootstrap lists the ones enabled and offers to switch them off in the project only. Others complement it over a project's life, and the bootstrap suggests them without installing them: at the handover, `claude-security` (a scan of the whole codebase, where the loop's reviewer sees one diff), `session-report` (what each gate costs) and `project-artifact` (a status page for whoever follows the project); before scoping a legacy codebase, `code-modernization`. On the machine: `bash`, `git`, `jq` or `python3` (hooks), `gh` authenticated (PRs, merge checks), and [`mise`](https://mise.jdx.dev), assumed present as the one handler for every runtime and dev tool: projects pin their toolchain in a committed `mise.toml`.

## Trust model

Everything installed runs with the rights of the project that contains it, like any Claude Code hook: the hooks in `.claude/settings.json`, the test command the implementer's test gate reads from `.claude/hooks/gate-tests.cmd`, and the formatter the format hook takes from the project's own `node_modules`. The toolkit adds no boundary beyond Claude Code's workspace trust: only bootstrap a repository you would run `npm install` in, and the git guard is a guardrail for the agent, not a security control (its header lists what it does not catch).
