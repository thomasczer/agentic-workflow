#!/usr/bin/env bash
# Checks install.sh on throw-away copies: a fresh install and its manifest, a second run, --dry-run, a
# target that already has a settings.json, then an update from a toolkit that changed a file the project
# left alone, changed one the project edited, added one and retired one — without and with --update —
# and --merged, a project installed before the manifest (--from), the modules remembered, the files retired
# before the manifest. Needs git and shasum or
# sha256sum. Usage: bash tests/install-smoke.sh — exits 1 if a check fails.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0 fail=0
ok() { # ok <what> <command...> — the command must succeed
  local what=$1; shift
  if "$@" >/dev/null 2>&1; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $what"; fi
}
has() { grep -qF -- "$2" "$1"; }   # has <file> <text>
hasnt() { ! grep -qF -- "$2" "$1"; }
g() { git -C "$T/tk" -c user.name=t -c user.email=t@example.invalid "$@"; }
if command -v shasum >/dev/null 2>&1; then check() { shasum -a 256 -c; } else check() { sha256sum -c -; }; fi
verify() { (cd "$1" && grep -v '^#' .claude/toolkit-manifest | check); } # prints OK / FAILED per file
tree() { (cd "$1" && find . -type f ! -path './.git/*' -exec cksum {} + | sort); }
run() { bash "$T/tk/install.sh" "$@" > "$T/out" 2>&1; }

# A toolkit clone at a first revision.
mkdir "$T/tk" && cp -R "$here/install.sh" "$here/retired" "$here/payload" "$here/optional" "$T/tk/" &&
  git -C "$T/tk" init -q -b main && g add -A && g commit -qm one
rev1=$(g rev-parse HEAD)

echo "--- fresh install"
mkdir "$T/a"
run "$T/a" --dry-run
ok "dry run exits 0 and says so" has "$T/out" "dry run: nothing was written"
ok "dry run lists what it would install" has "$T/out" ".claude/hooks/guard-git.sh"
ok "dry run wrote nothing" test -z "$(find "$T/a" -type f)"
run "$T/a"
ok "prints the full revision" has "$T/out" "toolkit revision: $rev1"
ok "the revision is 40 hex digits" test "${#rev1}" -eq 40
ok "names what runs code" has "$T/out" "runs code once installed"
ok "no conflict on an empty target" hasnt "$T/out" "CONFLICTS"
ok "hooks are executable" test -x "$T/a/.claude/hooks/guard-git.sh"
ok "manifest records the revision" has "$T/a/.claude/toolkit-manifest" "# revision: $rev1"
verify "$T/a" > "$T/verify" 2>&1
ok "every recorded file verifies" hasnt "$T/verify" "FAILED"
ok "the manifest covers the settings" has "$T/verify" ".claude/settings.json: OK"
cp "$T/a/.claude/toolkit-manifest" "$T/m1"
run "$T/a"
ok "second run installs nothing" has "$T/out" "installed (0):"
ok "second run leaves the manifest as it was" cmp -s "$T/m1" "$T/a/.claude/toolkit-manifest"

echo "--- a target that already has a settings.json"
mkdir -p "$T/b/.claude" && echo '{"permissions":{"allow":["Bash(ls *)"]}}' > "$T/b/.claude/settings.json"
run "$T/b"
ok "the existing file is a conflict" has "$T/out" "CONFLICTS — already exist and differ, NOT overwritten, merge by hand (1):"
ok "it is not overwritten" has "$T/b/.claude/settings.json" 'Bash(ls *)'
ok "it is not recorded as the toolkit's" has "$T/b/.claude/toolkit-manifest" "# not recorded, the project's own version: .claude/settings.json"
run "$T/b" --merged .claude/settings.json
ok "--merged ends the conflict" hasnt "$T/out" "CONFLICTS"
ok "--merged lists the file as kept" has "$T/out" "kept — edited in the project, unchanged in the toolkit since (1):"
run "$T/b"
ok "the merge is remembered" hasnt "$T/out" "CONFLICTS"

echo "--- the project edits two files, then the toolkit moves"
echo '# tailored by the project' >> "$T/a/.claude/hooks/guard-git.sh"
echo 'tailored by the project' >> "$T/a/.claude/skills/review-diff/SKILL.md"
run "$T/a"
ok "an edit of a file the toolkit left alone is no conflict" hasnt "$T/out" "CONFLICTS"
ok "it is listed as kept" has "$T/out" "kept — edited in the project, unchanged in the toolkit since (2):"
verify "$T/a" > "$T/verify" 2>&1
ok "the manifest check shows the edited file" has "$T/verify" ".claude/hooks/guard-git.sh: FAILED"
# A project installed before the manifest existed: the same install, without its manifest.
mkdir "$T/f"; run "$T/f"; rm "$T/f/.claude/toolkit-manifest"; echo '# tailored' >> "$T/f/.claude/hooks/guard-git.sh"
# Revision two: changes a file the project left alone, changes one it edited, adds one, retires one.
echo '# changed in the toolkit' >> "$T/tk/payload/.claude/hooks/gate-tests.sh"
echo 'changed in the toolkit' >> "$T/tk/payload/.claude/skills/review-diff/SKILL.md"
mkdir -p "$T/tk/payload/.claude/skills/new-skill" && echo new > "$T/tk/payload/.claude/skills/new-skill/SKILL.md"
g rm -q payload/docs/plans/README.md && g add -A && g commit -qm two
rev2=$(g rev-parse HEAD)
tree "$T/a" > "$T/before"
run "$T/a" --dry-run
tree "$T/a" > "$T/after"
ok "dry run of an update changes nothing" cmp -s "$T/before" "$T/after"
ok "dry run names the previous revision" has "$T/out" "previous revision: $rev1"
ok "dry run lists the updatable file" has "$T/out" "  .claude/hooks/gate-tests.sh"
run "$T/a"
ok "the new file is installed" test -f "$T/a/.claude/skills/new-skill/SKILL.md"
ok "the untouched file is updatable, not replaced" hasnt "$T/a/.claude/hooks/gate-tests.sh" "changed in the toolkit"
ok "it is listed as updatable" has "$T/out" "UPDATABLE — changed in the toolkit, untouched in the project since it was installed; NOT replaced without --update (1):"
ok "the file both changed is the only conflict" has "$T/out" "merge by hand (1):"
ok "the conflict says who edited" has "$T/out" ".claude/skills/review-diff/SKILL.md  (edited in the project;"
ok "the edited hook stays kept" has "$T/out" "kept — edited in the project, unchanged in the toolkit since (1):"
ok "the retired file is reported" has "$T/out" "docs/plans/README.md  (untouched since the toolkit installed it)"
ok "the retired file is not removed" test -f "$T/a/docs/plans/README.md"
ok "the manifest moves to the new revision" has "$T/a/.claude/toolkit-manifest" "# revision: $rev2"
run "$T/a" --update
ok "--update replaces the untouched file" has "$T/a/.claude/hooks/gate-tests.sh" "changed in the toolkit"
ok "--update lists it" has "$T/out" "updated — changed in the toolkit, untouched in the project, replaced (1):"
ok "--update leaves the edited skill alone" hasnt "$T/a/.claude/skills/review-diff/SKILL.md" "changed in the toolkit"
ok "--update leaves the edited hook alone" has "$T/a/.claude/hooks/guard-git.sh" "tailored by the project"
ok "--update removes nothing" test -f "$T/a/docs/plans/README.md"
cat "$T/tk/payload/.claude/skills/review-diff/SKILL.md" > "$T/a/.claude/skills/review-diff/SKILL.md" && echo 'tailored by the project' >> "$T/a/.claude/skills/review-diff/SKILL.md"
run "$T/a" --merged .claude/skills/review-diff/SKILL.md
ok "--merged ends the conflict on the merged skill" hasnt "$T/out" "CONFLICTS"
run "$T/a"
ok "a later run stays quiet on it" hasnt "$T/out" "CONFLICTS"
ok "the retired file is still reported" has "$T/out" "RETIRED"
rm "$T/a/docs/plans/README.md"; run "$T/a"
ok "once removed by the project it is no longer reported" hasnt "$T/out" "RETIRED"
ok "nor reinstalled" test ! -e "$T/a/docs/plans/README.md"

echo "--- a project installed before the manifest existed"
run "$T/f" --dry-run
ok "without a record, a file the toolkit changed is a conflict" has "$T/out" ".claude/hooks/gate-tests.sh  (toolkit version:"
ok "and so is the file the project tailored" has "$T/out" ".claude/hooks/guard-git.sh  (toolkit version:"
run "$T/f" --from "$rev1" --dry-run
ok "--from makes the two untouched files updatable" has "$T/out" "NOT replaced without --update (2):"
ok "--from shows the tailored file as kept" has "$T/out" "kept — edited in the project, unchanged in the toolkit since (1):"
ok "--from leaves no conflict" hasnt "$T/out" "CONFLICTS"
ok "--from reports the file retired since" has "$T/out" "docs/plans/README.md  (untouched since the toolkit installed it)"
run "$T/f" --from "$rev1" --update
ok "--from with --update replaces the untouched file" has "$T/f/.claude/hooks/gate-tests.sh" "changed in the toolkit"
ok "and keeps the tailored one" has "$T/f/.claude/hooks/guard-git.sh" "# tailored"
run "$T/f"
ok "the manifest it wrote is enough for the next run" hasnt "$T/out" "CONFLICTS"
ok "a revision the clone does not have is refused" test "$(bash "$T/tk/install.sh" "$T/f" --from 0123456789abcdef >/dev/null 2>&1; echo $?)" -eq 2

echo "--- modules, old layouts, refusals"
mkdir "$T/c"; run "$T/c" --with time-box
ok "the module is installed" test -f "$T/c/.claude/scripts/slice-clock.sh"
ok "the manifest names it" has "$T/c/.claude/toolkit-manifest" "# modules: time-box"
run "$T/c"
ok "a later run without --with keeps the module" has "$T/out" "modules: time-box"
ok "its files are not reported as retired" hasnt "$T/out" "RETIRED"
mkdir -p "$T/d/.claude/skills/tdd" && echo old > "$T/d/.claude/skills/tdd/SKILL.md"; run "$T/d"
ok "a file retired before the manifest is reported" has "$T/out" ".claude/skills/tdd/SKILL.md  (replaced by implement-task"
ok "and left in place" test -f "$T/d/.claude/skills/tdd/SKILL.md"
ok "an unknown module is refused" test "$(bash "$T/tk/install.sh" "$T/d" --with nope >/dev/null 2>&1; echo $?)" -eq 2
ok "an unknown option is refused" test "$(bash "$T/tk/install.sh" "$T/d" --force >/dev/null 2>&1; echo $?)" -eq 2
ok "installing into the toolkit is refused" test "$(bash "$T/tk/install.sh" "$T/tk" >/dev/null 2>&1; echo $?)" -eq 2
echo '# local' >> "$T/tk/payload/.claude/hooks/guard-git.sh"; mkdir "$T/e"; run "$T/e"
ok "a clone with local changes says so" has "$T/out" "toolkit revision: $rev2+local-changes"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
