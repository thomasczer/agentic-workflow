#!/usr/bin/env bash
# Smoke test of slice-clock.sh (sub-directory, "2 h" limit, projection from the budget table, unreadable
# limit, no default branch), of the format hook (repository boundary, mix from the nearest mix.exs), of the implementer's red-bar
# gate (gate-tests.sh: off without a command file, blocks on red unless the report declares it, at the stop or at the hand-back of auto mode, passes on green, runs at the repo root)
# of the post-compaction re-injection (reinject-after-compact.sh: branch, plan and its recorded stops, commits, changed and untracked files; silent when a subagent compacted) and of the orchestrator check (orchestrator-check.sh: records the model — under claude -p from the --model flag or ANTHROPIC_MODEL —, blocks /start-feature off-model, records a /model switch and notes it when the session is orchestrating). Read the output; needs git, jq.
# Usage: bash tests/scripts-smoke.sh
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
K="$here/optional/time-box/.claude/scripts/slice-clock.sh"
H="$here/payload/.claude/hooks/format-edited-file.sh"
G="$here/payload/.claude/hooks/gate-tests.sh"
O="$here/payload/.claude/hooks/orchestrator-check.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
# T0 = 100 minutes ago: GNU date (-d), else BSD/macOS date (-v).
t0=$(date -d '-100 min' '+%F %H:%M' 2>/dev/null || date -v-100M '+%F %H:%M')
mkdir -p "$T/repo/web" && cd "$T/repo" && git init -q -b main . &&
  git -c user.email=a@b.invalid -c user.name=t commit -q --allow-empty -m init
cat > SCOPE_PLAN.md <<EOF
## Time budget

- **T0**: $t0
- **Limit**: 2 h (hard)

| #   | Slice    | Loop  | Estimate (min) | Measured (min) | Cumulative measured / limit |
| --- | -------- | ----- | -------------- | -------------- | --------------------------- |
| 00  | Scaffold | light | 15             | 14             | 14 / 120                    |
| 01  | Auth     | full  | 25             | 32             | 46 / 120                    |
| 02  | Orders   | full  | 40             |                |                             |
| 03  | Reports  | light | 25             |                |                             |
|     | Buffer   |       | 10             |                |                             |

**Checkpoint rule.** text
EOF
echo "--- from a sub-directory, '2 h' limit, projection from the table:"
(cd web && bash "$K")
echo "--- unreadable limit:"
# -i.bak: in-place editing that both GNU and BSD sed accept (bare -i is GNU only).
sed -i.bak 's/2 h (hard)/soon (hard)/' SCOPE_PLAN.md && rm SCOPE_PLAN.md.bak && bash "$K" | head -2
echo "--- no default branch:"
git branch -q -m main trunk && bash "$K" | tail -2
echo "--- format hook must not use a node_modules above the repository:"
mkdir -p "$T/node_modules/.bin" && printf '#!/bin/sh\necho CALLED >> %s/calls\n' "$T" > "$T/node_modules/.bin/prettier" && chmod +x "$T/node_modules/.bin/prettier"
echo 'x' > "$T/repo/web/a.ts"
jq -n --arg f "$T/repo/web/a.ts" '{tool_input:{file_path:$f}}' | bash "$H"; echo "hook exit $?; stray prettier called: $([ -f "$T/calls" ] && echo YES || echo no)"
echo "--- format hook runs mix format from the nearest mix.exs (a stub mix records its directory):"
mkdir -p "$T/bin" "$T/repo/backend/lib" && printf '#!/bin/sh\necho "$(pwd -P) $*" >> %s/mix-calls\n' "$T" > "$T/bin/mix" && chmod +x "$T/bin/mix"
touch "$T/repo/backend/mix.exs" && echo 'x' > "$T/repo/backend/lib/a.ex"
# MISE_DATA_DIR off: the hook puts mise shims first in PATH, and a real mix there would shadow the stub.
jq -n --arg f "$T/repo/backend/lib/a.ex" '{tool_input:{file_path:$f}}' | (cd "$T/repo" && MISE_DATA_DIR="$T/no-mise" PATH="$T/bin:$PATH" bash "$H"); rc=$?
Tp=$(cd "$T" && pwd -P); got=$(cut -d' ' -f1 "$T/mix-calls" 2>/dev/null)
echo "hook exit $rc; mix ran in: ${got#"$Tp"/} (expect repo/backend) — $([ "$got" = "$Tp/repo/backend" ] && echo ok || echo WRONG)"
echo "--- gate-tests hook, from a sub-directory of the checkout:"
gate() { jq -n --arg c "$T/repo/web" '{cwd:$c}' | CLAUDE_PROJECT_DIR="$T/repo" bash "$G" > "$T/gate.out" 2>&1; echo "exit $? — $(head -c 90 "$T/gate.out")"; }
mkdir -p "$T/repo/.claude/hooks"
printf 'no command file: '; gate
printf '# the test command\ntest -f SCOPE_PLAN.md && echo at-root && false\n' > "$T/repo/.claude/hooks/gate-tests.cmd"
printf 'red (expect exit 2, Blocked…): '; gate
# The declared exit: a report with a line starting `GATE RED:` ends the agent on a red bar.
gater() { jq -n --arg c "$T/repo/web" --arg m "$1" --arg t "${2:-}" '{cwd:$c,hook_event_name:"SubagentStop",last_assistant_message:$m,agent_transcript_path:$t}' | CLAUDE_PROJECT_DIR="$T/repo" MISE_DATA_DIR="$T/no-mise" PATH="${3:-$PATH}" "$BASH" "$G" > "$T/gate.out" 2>&1; echo "exit $? — $(head -c 90 "$T/gate.out")"; }
printf 'red, the report declares it (expect exit 0): '; gater $'**GATE RED:** the database is not reachable here\n…'
printf 'red, the words inside a sentence (expect exit 2): '; gater 'All green, no GATE RED: to declare.'
# Auto mode: the report goes through the SubagentHandback tool, which ends the run, so the gate judges it
# before the call (PreToolUse, the report in tool_input.message) and the stop that follows runs nothing.
gateh() { jq -n --arg c "$T/repo/web" --arg m "$1" '{cwd:$c,hook_event_name:"PreToolUse",tool_name:"SubagentHandback",tool_input:{message:$m}}' | CLAUDE_PROJECT_DIR="$T/repo" MISE_DATA_DIR="$T/no-mise" PATH="${2:-$PATH}" "$BASH" "$G" > "$T/gate.out" 2>&1; echo "exit $? — $(head -c 90 "$T/gate.out")"; }
call() { jq -nc --arg n "$1" '{message:{role:"assistant",content:[{type:"text",text:"…"},{type:"tool_use",name:$n,input:{}}]}}'; }
call SubagentHandback > "$T/handed-back.jsonl"; { call SubagentHandback; call Bash; } > "$T/worked-since.jsonl"
printf 'echo run >> %s/runs; false\n' "$T" > "$T/repo/.claude/hooks/gate-tests.cmd"
runs() { echo "$(wc -l < "$T/runs" 2>/dev/null | tr -d ' ') run(s) of the command so far"; }
printf 'hand-back on a red bar (expect exit 2, Blocked…): '; gateh 'Task 2 done.'
printf 'hand-back that declares it (expect exit 0): '; gateh $'Task 2.\nGATE RED: no credential for the registry'
printf 'the stop after a hand-back (expect exit 0 and still 2 runs): '; gater '' "$T/handed-back.jsonl"; runs
printf 'a stop after more work since an old hand-back (expect exit 2, 3 runs): '; gater 'Report: done.' "$T/worked-since.jsonl"; runs
# The same without jq: python3 reads the input and the transcript (MISE_DATA_DIR off: the hook puts mise shims first in PATH).
nojq="$T/nojq"; mkdir -p "$nojq"; for b in python3 git grep head tail cat bash; do ln -s "$(command -v "$b")" "$nojq/$b"; done
printf 'without jq — the report declares it (expect exit 0): '; gater 'GATE RED: a test was red before this task' '' "$nojq"
printf 'without jq — hand-back on a red bar (expect exit 2): '; gateh 'Task 2 done.' "$nojq"
printf 'without jq — hand-back that declares it (expect exit 0): '; gateh 'GATE RED: the database is down' "$nojq"
printf 'without jq — the stop after a hand-back (expect exit 0 and still 6 runs): '; gater '' "$T/handed-back.jsonl" "$nojq"; runs
printf 'without jq — a stop after more work since an old hand-back (expect exit 2, 7 runs): '; gater '' "$T/worked-since.jsonl" "$nojq"; runs
printf 'test -f SCOPE_PLAN.md\n' > "$T/repo/.claude/hooks/gate-tests.cmd"
printf 'green at the repo root (expect exit 0): '; gate
echo "--- orchestrator check (marker in the session scratchpad):"
mkdir -p "$T/scratch"
oc() { jq -n --arg e "$1" --arg m "$2" --arg p "$3" --arg s "$T/scratch" '{hook_event_name:$e,session_id:"smoke-1",model:$m,prompt:$p,scratchpad_dir:$s}' | bash "$O" > "$T/oc.out" 2>&1; echo "exit $? — $(head -c 70 "$T/oc.out")"; }
printf 'prompt before any SessionStart (expect exit 0, a note): '; oc UserPromptSubmit "" "/start-feature 01 x"
printf 'SessionStart on sonnet (expect exit 0): '; oc SessionStart claude-sonnet-5-5 ""
printf 'ordinary prompt on sonnet (expect exit 0): '; oc UserPromptSubmit "" "fix the typo in README"
printf '/start-feature on sonnet (expect exit 2, Blocked…): '; oc UserPromptSubmit "" "/start-feature 01 x"
printf 'expanded skill on sonnet (expect exit 2): '; oc UserPromptSubmit "" "Slice to run: 01 x. You are the **orchestrator**: you dispatch"
printf 'SessionStart without a model keeps the record (expect exit 2 after): '; oc SessionStart "" "" >/dev/null; oc UserPromptSubmit "" "/start-feature 01 x"
printf 'SessionStart on opus, then /start-feature (expect exit 0): '; oc SessionStart claude-opus-5-5 "" >/dev/null; oc UserPromptSubmit "" "/start-feature 01 x"
printf 'ORCHESTRATOR_MODEL=fable on fable (expect exit 0): '; oc SessionStart claude-fable-5-1 "" >/dev/null; ORCHESTRATOR_MODEL=fable oc UserPromptSubmit "" "/start-feature 01 x"
ms() { jq -n --arg s "$1" --arg m "$2" --arg d "$T/scratch" '{hook_event_name:"PostModelSwitch",session_id:$s,to_model:$m,source:"command",scratchpad_dir:$d}' | bash "$O" > "$T/oc.out" 2>&1; echo "exit $? — $(head -c 70 "$T/oc.out")"; }
printf 'orchestrating, /model sonnet (expect exit 0, a note: now runs on…): '; ms smoke-1 claude-sonnet-5-5
printf '…then /start-feature again (expect exit 2: the switch was recorded): '; oc UserPromptSubmit "" "/start-feature 01 x"
printf 'orchestrating, /model opus (expect exit 0, silent): '; ms smoke-1 claude-opus-5-5
printf 'not orchestrating, /model sonnet (expect exit 0, silent): '; ms smoke-3 claude-sonnet-5-5
printf '…and that switch is recorded: /start-feature (expect exit 2): '; jq -n --arg d "$T/scratch" '{hook_event_name:"UserPromptSubmit",session_id:"smoke-3",prompt:"/start-feature 01 x",scratchpad_dir:$d}' | bash "$O" >/dev/null 2>&1; echo "exit $?"
echo "victim" > "$T/victim"; ln -s "$T/victim" "$T/scratch/orchestrator-model-smoke-4.orchestrating"
printf 'planted symlink at the orchestrating flag: /start-feature must not write through it: '; jq -n --arg d "$T/scratch" '{hook_event_name:"UserPromptSubmit",session_id:"smoke-4",prompt:"/start-feature 01 x",scratchpad_dir:$d}' | bash "$O" >/dev/null 2>&1; echo "victim still says: $(cat "$T/victim")"
echo "victim" > "$T/victim"; rm -f "$T/scratch/orchestrator-model-smoke-1"; ln -s "$T/victim" "$T/scratch/orchestrator-model-smoke-1"
printf 'planted symlink at the marker: SessionStart must not write through it: '; oc SessionStart claude-sonnet-5-5 ""; echo "   victim still says: $(cat "$T/victim")"
printf 'planted symlink at the marker: /start-feature must not read through it (expect exit 0): '; oc UserPromptSubmit "" "/start-feature 01 x"
printf 'no scratchpad in the input: falls back to a 0700 dir under HOME/.cache (expect exit 2): '; HOME="$T/home" XDG_CACHE_HOME= bash -c 'jq -n "{hook_event_name:\"SessionStart\",session_id:\"smoke-2\",model:\"claude-sonnet-5-5\"}" | bash "$0" >/dev/null; jq -n "{hook_event_name:\"UserPromptSubmit\",session_id:\"smoke-2\",prompt:\"/start-feature 01 x\"}" | bash "$0" >/dev/null 2>&1; echo "exit $? — mode $(stat -f %Lp "$HOME/.cache/agentic-workflow/sessions" 2>/dev/null || stat -c %a "$HOME/.cache/agentic-workflow/sessions")"' "$O"
echo "--- orchestrator check under claude -p (SessionStart has no model; the hook reads the launch command line):"
unset ANTHROPIC_MODEL
# A stand-in for the claude process: its command line carries the flags, CLAUDE_PID points at it.
fake() { bash -c 'sleep 30; :' claude "$@" >/dev/null 2>&1 & echo $!; }
stop() { pkill -P "$1" 2>/dev/null; kill "$1" 2>/dev/null; }
hp() { # hp <session> <source> <pid> → SessionStart without a model, then /start-feature
  jq -n --arg s "$1" --arg src "$2" '{hook_event_name:"SessionStart",session_id:$s,source:$src}' | CLAUDE_PID="$3" bash "$O" >/dev/null 2>&1
  jq -n --arg s "$1" '{hook_event_name:"UserPromptSubmit",session_id:$s,prompt:"/start-feature 00 wiring"}' | bash "$O" > "$T/oc.out" 2>&1
  echo "exit $? — $(head -c 70 "$T/oc.out")"
}
# Markers land in the HOME cache here: -p inputs carry no scratchpad_dir.
export HOME="$T/home" XDG_CACHE_HOME=
p=$(fake --model sonnet -p "/start-feature 00 wiring")
printf -- '--model sonnet -p (expect exit 2, Blocked…): '; hp p-1 startup "$p"
printf -- 'same command line after /clear (source clear: not trusted, expect exit 0, a note): '; hp p-2 clear "$p"
stop "$p"
p=$(fake --model=claude-opus-5-5 -p "/start-feature 00 wiring")
printf -- '--model=claude-opus-5-5 -p (expect exit 0): '; hp p-3 startup "$p"
stop "$p"
p=$(fake --model best -p "/start-feature 00 wiring")
printf -- '--model best -p, an alias without a family (expect exit 0, a note): '; hp p-4 startup "$p"
stop "$p"
p=$(fake -p "/start-feature 00 wiring")
printf -- 'no flag, ANTHROPIC_MODEL=claude-sonnet-5-5 (expect exit 2): '; ANTHROPIC_MODEL=claude-sonnet-5-5 hp p-5 startup "$p"
printf -- 'no flag, no ANTHROPIC_MODEL: the settings model is not seen (expect exit 0, a note): '; hp p-6 startup "$p"
stop "$p"
printf -- 'no CLAUDE_PID in the hook environment (expect exit 0, a note): '; hp p-7 startup ""
echo "--- re-injection after compaction (reinject-after-compact.sh):"
R="$here/payload/.claude/hooks/reinject-after-compact.sh"
mkdir -p "$T/rc" && cd "$T/rc" && git init -q -b main . && git -c user.email=a@b.invalid -c user.name=t commit -q --allow-empty -m init &&
  git switch -q -c feat/03-cart && mkdir -p docs/plans && echo plan > docs/plans/03-cart.md && git add . &&
  git -c user.email=a@b.invalid -c user.name=t commit -q -m "docs: plan slice 03" && echo wip > cart.js && echo x >> docs/plans/03-cart.md
echo 'on feat/03-cart (expect the branch, docs/plans/03-cart.md, one commit, the plan as A, cart.js untracked):'
CLAUDE_PROJECT_DIR="$T/rc" bash "$R" < /dev/null; echo "exit $?"
printf '%s\n' '## Tasks' '1. cart' '' '## Stops' '' '- Stop 1 (2026-12-06): plan approved → yes' '- Stop 2 (2026-12-06): the cart schema → validated → D03.1' >> docs/plans/03-cart.md
echo 'with a Stops section in the plan (expect its two lines after the plan, and not the Tasks line):'
jq -n '{hook_event_name:"SessionStart",source:"compact"}' | CLAUDE_PROJECT_DIR="$T/rc" bash "$R" | sed -n '1,6p'
printf 'when a subagent compacted — agent_id in the input (expect no output, exit 0): '; jq -n '{hook_event_name:"SessionStart",source:"compact",agent_id:"a1b2",agent_type:"implementer"}' | CLAUDE_PROJECT_DIR="$T/rc" bash "$R"; echo "exit $?"
printf 'an empty agent_id is the main session (expect a first line): '; jq -n '{source:"compact",agent_id:""}' | CLAUDE_PROJECT_DIR="$T/rc" bash "$R" | head -1
printf 'outside a git work tree (expect no output, exit 0): '; mkdir -p "$T/nogit"; CLAUDE_PROJECT_DIR="$T/nogit" bash "$R" < /dev/null; echo "exit $?"
