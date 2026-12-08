#!/usr/bin/env bash
# Print one random word from the factory-local word list.
# Usage: pick-word.sh [--self-test] [WORDS_FILE]
#   WORDS_FILE defaults to ../assets/words.txt next to this script.
#   --self-test checks the list (2048 unique lowercase ASCII words, 3-10 letters) and exits non-zero on a violation.
set -euo pipefail

self_test=0
if [ "${1:-}" = "--self-test" ]; then
  self_test=1
  shift
fi

words_file="${1:-$(cd "$(dirname "$0")" && pwd)/../assets/words.txt}"
[ -r "$words_file" ] || { echo "pick-word: cannot read $words_file" >&2; exit 2; }

if [ "$self_test" -eq 1 ]; then
  grep -v '^#' "$words_file" | awk '
    { n++ }
    !(/^[a-z]+$/ && length($0) >= 3 && length($0) <= 10) { print "bad word on data line " n ": \"" $0 "\""; bad=1 }
    seen[$0]++ == 1 { print "duplicate word: " $0; bad=1 }
    END {
      if (n != 2048) { print "expected 2048 words, found " n; bad=1 }
      if (bad) exit 1
      print "ok: 2048 unique words"
    }'
  exit $?
fi

# shortcut: clock+PID seed, not cryptographic; fine for a memorable branch suffix.
grep -v '^#' "$words_file" | awk -v seed="$(date +%s)$$" '
  BEGIN { srand(seed % 2147483647) }
  { w[NR] = $0 }
  END { if (NR == 0) exit 1; print w[int(rand() * NR) + 1] }'
