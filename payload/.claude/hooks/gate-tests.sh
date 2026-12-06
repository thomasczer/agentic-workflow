#!/usr/bin/env bash
# Stop hook of the `implementer` agent, and PreToolUse hook on its SubagentHandback call (both
# declared in .claude/agents/implementer.md): the deterministic version of "never end on a red bar".
#   - The command that runs the tests covering the change (a script that selects them from the diff,
#     else the test suite) is the first non-comment line of `.claude/hooks/gate-tests.cmd`, written
#     in slice 00 once the project has tests. No file, or an empty one: the gate is OFF (exit 0).
#   - The command runs at the root of the repository the agent is working in — its worktree when it
#     has one (`cwd` of the hook input follows the agent; $CLAUDE_PROJECT_DIR does not).
#   - A non-zero exit blocks the agent from stopping: exit 2, and stderr (the tail of the output) is
#     fed back to it.
#   - The way out of a bar the agent cannot turn green (the command cannot run here, a dependency or
#     a credential is missing, a test was red before its change): a report with a line that starts
#     with `GATE RED:`. The gate lets that report through (exit 0) and the orchestrator stops the
#     slice on it. Without a declared exit an agent sent back has only workarounds left: Claude
#     Code's own cap (8 blocks in a row) starts again at every tool call, so an agent that keeps
#     trying is never released by it.
#   - Two events, one gate. Outside auto mode the report is the agent's last message
#     (`last_assistant_message` at SubagentStop). In auto mode it goes through the SubagentHandback
#     tool, which ends the run: the gate is also declared as a PreToolUse hook on that tool, reads
#     the report in `tool_input.message`, and a block there returns it to the agent. An agent that
#     keeps handing back the same report ends without one, and its caller is told so.
# Needs jq or python3 to read its input; without them the gate is inert.
# Not loaded at all, without a word, where the folder's workspace trust dialog was never accepted:
# Claude Code skips a project agent's frontmatter hooks there, and a `claude -p` run does not count
# as trust (a CI job, a fresh clone). The hooks of settings.json still run in such a folder.
set -uo pipefail

input=$(cat)

field() { # field <jq-path> <python-expr>
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null
  elif command -v python3 >/dev/null 2>&1; then
    printf '%s' "$input" | python3 -c "import json,sys
try:
    j=json.load(sys.stdin); print($2 or '')
except Exception: pass" 2>/dev/null
  fi
}

cwd=$(field '.cwd' "j.get('cwd')")
cwd=${cwd:-$PWD}
[ -d "$cwd" ] || exit 0
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$cwd")

# The command file of the checkout the agent works in, else the project's (a worktree is a checkout
# of the same repository, so the two are normally identical).
cmdfile=""
for d in "$root" "${CLAUDE_PROJECT_DIR:-}"; do
  [ -n "$d" ] && [ -f "$d/.claude/hooks/gate-tests.cmd" ] && { cmdfile="$d/.claude/hooks/gate-tests.cmd"; break; }
done
[ -n "$cmdfile" ] || exit 0
cmd=$(grep -v -E '^[[:space:]]*(#|$)' "$cmdfile" | head -1)
[ -n "$cmd" ] || exit 0

# Hooks run in a non-interactive shell: make mise-managed tools reachable.
mise_shims="${MISE_DATA_DIR:-$HOME/.local/share/mise}/shims"
[ -d "$mise_shims" ] && PATH="$mise_shims:$PATH"

# The report this stop is about. In auto mode (2.1.271+) an agent delivers it through the
# SubagentHandback tool, and that call ends its run: a block at SubagentStop comes too late to send
# it back. The gate therefore also runs before that call (PreToolUse), where a block returns the
# report to the agent; the stop that follows has nothing left to judge.
event=$(field '.hook_event_name' "j.get('hook_event_name')")
if [ "$event" = "PreToolUse" ]; then
  report=$(field '.tool_input.message' "(j.get('tool_input') or {}).get('message')")
else
  transcript=$(field '.agent_transcript_path' "j.get('agent_transcript_path')")
  transcript=${transcript/#\~/$HOME}
  if [ -f "$transcript" ]; then
    if command -v jq >/dev/null 2>&1; then
      last_tool=$(jq -r 'select(.message.role == "assistant") | .message.content[]? | select(.type == "tool_use") | .name' "$transcript" 2>/dev/null | tail -n 1)
    else
      last_tool=$(python3 -c "import json,sys
last=''
for line in open(sys.argv[1], errors='replace'):
    try: m=json.loads(line).get('message') or {}
    except Exception: continue
    if m.get('role') == 'assistant' and isinstance(m.get('content'), list):
        for b in m['content']:
            if isinstance(b, dict) and b.get('type') == 'tool_use': last=b.get('name') or ''
print(last)" "$transcript" 2>/dev/null)
    fi
    [ "$last_tool" = "SubagentHandback" ] && exit 0
  fi
  report=$(field '.last_assistant_message' "j.get('last_assistant_message')")
fi

out=$(cd "$root" && bash -c "$cmd" 2>&1)
code=$?
[ "$code" -eq 0 ] && exit 0

# The declared exit: the report says the bar is red, and why.
printf '%s\n' "$report" | grep -q -E '^[[:space:]]*(\*\*)?GATE RED:' && exit 0

{
  echo "Blocked by .claude/hooks/gate-tests.sh: \`$cmd\` exited $code in $root — the task is not done while the bar is red. Find out whether the test or the code is wrong, fix it, re-run, and only then end with your report. If the red does not come from your task (the command cannot run here, a dependency, a service or a credential is missing, a test was red before your change), or if turning it green would take weakening, skipping or deleting a test or getting around this gate: change nothing more and end with your report, a line of it starting with \`GATE RED:\` followed by the reason, with this output — the gate lets that report through and the orchestrator stops the slice on it. Last lines:"
  printf '%s\n' "$out" | tail -n 30
} >&2
exit 2
