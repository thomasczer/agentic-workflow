#!/usr/bin/env bash
# Fails if a tracked file holds a character a reader does not see and an agent does: zero-width and
# word-joiner characters, bidirectional controls, a byte-order mark inside a file, Unicode tag
# characters. Everything here is read by an agent as instructions, in this repository or in the
# project it is installed into. Needs git and perl. Usage: bash tests/hidden-chars.sh
set -uo pipefail
cd "$(dirname "$0")/.."
found=$(git ls-files -z | xargs -0 perl -CSD -ne '
  while (/([\x{200B}-\x{200F}\x{202A}-\x{202E}\x{2060}-\x{2064}\x{2066}-\x{2069}\x{FEFF}\x{E0000}-\x{E007F}])/g) {
    printf "%s:%d: U+%04X\n", $ARGV, $., ord($1);
  }
  close ARGV if eof;' 2>/dev/null)
if [ -n "$found" ]; then
  printf '%s\n' "$found"
  echo "hidden characters found: $(printf '%s\n' "$found" | wc -l | tr -d ' ')"
  exit 1
fi
echo "no hidden character in $(git ls-files | wc -l | tr -d ' ') tracked files"
