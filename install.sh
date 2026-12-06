#!/usr/bin/env bash
# Copies the workflow payload into a target project. Deterministic and NO-CLOBBER: a file the
# project already has is never overwritten — it is reported as a conflict for the agent (or human)
# to merge by hand. One exception, on request only: `--update` replaces a file that the manifest
# shows untouched since the toolkit installed it. Nothing is ever deleted.
#
#   bash install.sh <target-dir> [--with <optional-module>]... [--dry-run] [--update] [--merged <path>]...
#                              [--from <revision>]
#
#   --dry-run        print what a run would do; write nothing
#   --update         also replace the files that changed in the toolkit and are untouched in the project
#   --merged <path>  a conflict on this file was merged by hand: record the toolkit's current version
#                    as the one the project's file is based on, so the conflict is not reported again
#   --from <rev>     for a project installed before the manifest existed: the toolkit revision it was
#                    installed from (its baseline commit names it), read from this clone's history
#
# Writes <target>/.claude/toolkit-manifest: the toolkit revision, the optional modules, and for each
# file the SHA-256 of the toolkit version the project's file is based on. A later run reads it to
# tell apart a file that is merely older (updatable), one the project edited while the toolkit left
# it alone (kept, no noise), and one both changed (a conflict); to report the files the toolkit no
# longer ships; and to re-apply the modules. `retired` lists the files retired before the manifest
# existed.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
target=""
modules=() merged=()
dry=0 update=0 from=""

while [ $# -gt 0 ]; do
  case "$1" in
    --with) modules+=("${2:?--with needs a module name}"); shift 2 ;;
    --dry-run) dry=1; shift ;;
    --update) update=1; shift ;;
    --from) from=${2:?--from needs a toolkit revision}; shift 2 ;;
    --merged) merged+=("${2:?--merged needs a path, relative to the target}"); shift 2 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) target=$1; shift ;;
  esac
done

[ -n "$target" ] || { echo "usage: install.sh <target-dir> [--with <module>]... [--dry-run] [--update] [--merged <path>]... [--from <revision>]" >&2; exit 2; }
[ -d "$target" ] || { echo "target is not a directory: $target" >&2; exit 2; }
target=$(cd "$target" && pwd)
[ "$target" != "$here" ] || { echo "refusing to install the toolkit into itself" >&2; exit 2; }

# sha [<file>] — of the file, or of standard input.
if command -v sha256sum >/dev/null 2>&1; then sha() { sha256sum ${1+"$1"} | cut -c1-64; }
elif command -v shasum >/dev/null 2>&1; then sha() { shasum -a 256 ${1+"$1"} | cut -c1-64; }
elif command -v openssl >/dev/null 2>&1; then sha() { openssl dgst -sha256 -r ${1+"$1"} | cut -c1-64; }
else echo "no sha256sum, shasum or openssl: cannot write or read a manifest" >&2; exit 2
fi

manifest_rel=.claude/toolkit-manifest
manifest="$target/$manifest_rel"
# A manifest line is `<64 hex>  <path>`, the format `shasum -c` reads; `#` lines are its header.
# recorded <path> — the hash of the toolkit version the project's file is based on: from the
# manifest, else from the toolkit as it was at --from.
recorded() {
  local h="" root
  [ ! -f "$manifest" ] || h=$(awk -v p="$1" '!/^#/ && substr($0, 67) == p { print substr($0, 1, 64); exit }' "$manifest")
  if [ -z "$h" ] && [ -n "$from" ]; then
    for root in payload ${modules[@]+"${modules[@]/#/optional/}"}; do
      git -C "$here" cat-file -e "$from:$root/$1" 2>/dev/null || continue
      h=$(git -C "$here" show "$from:$root/$1" | sha); break
    done
  fi
  printf '%s' "$h"
}
if [ -n "$from" ]; then
  from=$(git -C "$here" rev-parse --verify -q "$from^{commit}") || { echo "--from: not a revision of this toolkit clone" >&2; exit 2; }
fi
previous=""
if [ -f "$manifest" ]; then
  previous=$(sed -n 's/^# revision: //p' "$manifest" | head -1)
  # The modules of the earlier runs are part of what the project holds: re-apply them.
  for m in $(sed -n 's/^# modules: //p' "$manifest" | head -1); do
    case " ${modules[*]-} " in *" $m "*) ;; *) modules+=("$m") ;; esac
  done
fi
for m in ${modules[@]+"${modules[@]}"}; do
  [ -d "$here/optional/$m" ] || { echo "unknown optional module: $m" >&2; exit 2; }
done

installed=() updated=() updatable=() kept=() conflicts=() retired=() runs=()
entries="" older="" unrecorded="" shipped=""
nl='
'

# copy_tree <src> [<find-filter>...] — extra args are passed to find.
copy_tree() {
  local src=$1 f rel dest new was now; shift
  while IFS= read -r -d '' f; do
    rel=${f#"$src"/}
    dest="$target/$rel"
    shipped="$shipped$rel$nl"
    new=$(sha "$f")
    case "$rel" in *.sh) runs+=("$rel") ;; esac
    if [ ! -e "$dest" ]; then
      [ "$dry" -eq 1 ] || { mkdir -p "$(dirname "$dest")"; cp "$f" "$dest"; }
      installed+=("$rel"); entries="$entries$new  $rel$nl"
    elif cmp -s "$f" "$dest"; then
      entries="$entries$new  $rel$nl"
    else
      was=$(recorded "$rel"); now=$(sha "$dest")
      case "$nl${merged[*]+$(printf '%s\n' "${merged[@]}")}$nl" in *"$nl$rel$nl"*) was=$new ;; esac
      if [ "$was" = "$now" ]; then # the version the toolkit installed, which the toolkit has changed since
        if [ "$update" -eq 1 ]; then
          [ "$dry" -eq 1 ] || cp "$f" "$dest"
          updated+=("$rel"); entries="$entries$new  $rel$nl"
        else
          updatable+=("$rel"); older="$older$was  $rel$nl"
        fi
      elif [ "$was" = "$new" ]; then # edited in the project, on the version the toolkit still ships
        kept+=("$rel"); entries="$entries$new  $rel$nl"
      elif [ -n "$was" ]; then # edited in the project and changed in the toolkit
        conflicts+=("$rel  (edited in the project; toolkit version: $f)"); older="$older$was  $rel$nl"
      else # no record: the project had it before the toolkit, or was installed before the manifest
        conflicts+=("$rel  (toolkit version: $f)"); unrecorded="$unrecorded# not recorded, the project's own version: $rel$nl"
      fi
    fi
  done < <(find "$src" -type f "$@" -print0 | sort -z)
}

copy_tree "$here/payload"
# `${arr[@]+"${arr[@]}"}`: an empty array is "unbound" for bash 3.2 (macOS) under `set -u`.
for m in ${modules[@]+"${modules[@]}"}; do
  copy_tree "$here/optional/$m" ! -path "$here/optional/$m/README.md"
done

# Retired: what an earlier run recorded and the toolkit no longer ships, then the files retired
# before the manifest existed. Reported while they are in the project; never removed.
if [ -f "$manifest" ]; then
  while IFS= read -r line; do
    case "$line" in '#'*|'') continue ;; esac
    rel=${line:66}
    printf '%s' "$shipped" | grep -qxF -- "$rel" && continue
    [ -e "$target/$rel" ] || continue
    if [ "$(sha "$target/$rel")" = "${line:0:64}" ]; then retired+=("$rel  (untouched since the toolkit installed it)")
    else retired+=("$rel  (edited in the project)"); fi
    older="$older$line$nl"
  done < "$manifest"
fi
if [ -n "$from" ]; then
  for root in payload ${modules[@]+"${modules[@]/#/optional/}"}; do
    while IFS= read -r f; do
      rel=${f#"$root"/}
      printf '%s' "$shipped" | grep -qxF -- "$rel" && continue
      [ -e "$target/$rel" ] || continue
      printf '%s' "$older" | grep -qF -- "  $rel" && continue
      was=$(git -C "$here" show "$from:$f" | sha)
      if [ "$(sha "$target/$rel")" = "$was" ]; then retired+=("$rel  (untouched since the toolkit installed it)")
      else retired+=("$rel  (edited in the project)"); fi
      older="$older$was  $rel$nl"
    done < <(git -C "$here" ls-tree -r --name-only "$from" -- "$root" | grep -v "^optional/[^/]*/README.md$")
  done
fi
if [ -f "$here/retired" ]; then
  while IFS= read -r line; do
    case "$line" in '#'*|'') continue ;; esac
    rel=${line%%  *}
    [ -e "$target/$rel" ] || continue
    printf '%s' "$older" | grep -qF -- "  $rel" && continue
    retired+=("$rel  (${line#*  })")
  done < "$here/retired"
fi

rev=$(git -C "$here" rev-parse HEAD 2>/dev/null || echo unknown)
[ -z "$(git -C "$here" status --porcelain -- install.sh payload optional retired 2>/dev/null)" ] || rev="$rev+local-changes"

if [ "$dry" -eq 0 ]; then
  chmod +x "$target"/.claude/hooks/*.sh 2>/dev/null || true
  mkdir -p "$(dirname "$manifest")"
  {
    echo "# agentic-workflow manifest, written by install.sh. Each line: the SHA-256 of the toolkit version a"
    echo "# file of the project is based on. Files the project edited show as FAILED in:"
    echo "#   grep -v '^#' $manifest_rel | shasum -a 256 -c    (or: … | sha256sum -c -)"
    echo "# revision: $rev"
    echo "# modules:${modules[*]+ ${modules[*]}}"
    printf '%s' "$entries"
    if [ -n "$older$unrecorded" ]; then
      echo "# Based on an older revision, or not from the toolkit — left as the project has them:"
      printf '%s%s' "$older" "$unrecorded"
    fi
  } > "$manifest"
fi

list() { # list <title> <item>...
  local title=$1; shift
  echo "$title ($#):"; [ $# -eq 0 ] || printf '  %s\n' "$@"
}
echo "toolkit revision: $rev"
[ -z "$previous" ] || echo "previous revision: $previous"
[ -z "$from" ] || echo "files without a record are compared with the toolkit at: $from"
[ -z "${modules[*]-}" ] || echo "modules: ${modules[*]}"
list "installed" ${installed[@]+"${installed[@]}"}
[ ${#updated[@]} -eq 0 ] || list "updated — changed in the toolkit, untouched in the project, replaced" "${updated[@]}"
[ ${#updatable[@]} -eq 0 ] || list "UPDATABLE — changed in the toolkit, untouched in the project since it was installed; NOT replaced without --update" "${updatable[@]}"
[ ${#kept[@]} -eq 0 ] || list "kept — edited in the project, unchanged in the toolkit since" "${kept[@]}"
[ ${#conflicts[@]} -eq 0 ] || list "CONFLICTS — already exist and differ, NOT overwritten, merge by hand" "${conflicts[@]}"
[ ${#retired[@]} -eq 0 ] || list "RETIRED — no longer part of the toolkit, still in the project; never removed by install.sh" "${retired[@]}"
list "runs code once installed (wired by .claude/settings.json and the agents' frontmatter) — read before trusting" ${runs[@]+"${runs[@]}"}
if [ "$dry" -eq 1 ]; then echo "dry run: nothing was written"; else echo "manifest: $manifest_rel"; fi
