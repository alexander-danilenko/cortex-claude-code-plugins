#!/usr/bin/env bash
# Print a random "<adjective>-<word>" branch suffix, Docker names-generator style.
# Usage: pick-word.sh [--self-test] [ADJECTIVES_FILE WORDS_FILE]
#   The files default to ../assets/adjectives.txt and ../assets/words.txt next to this script.
#   --self-test checks both lists (lowercase ASCII, 3-10 letters, unique, no word in both,
#   at least 100 adjectives and 2048 words) and exits non-zero on a violation.
set -euo pipefail

self_test=0
if [ "${1:-}" = "--self-test" ]; then
  self_test=1
  shift
fi

assets="$(cd "$(dirname "$0")" && pwd)/../assets"
adjectives="${1:-$assets/adjectives.txt}"
words="${2:-$assets/words.txt}"
for f in "$adjectives" "$words"; do
  [ -r "$f" ] || { echo "pick-word: cannot read $f" >&2; exit 2; }
done

# Tag each line with its list so one awk pass sees both.
tagged() { sed 's/^/a /' "$adjectives"; sed 's/^/w /' "$words"; }

if [ "$self_test" -eq 1 ]; then
  tagged | awk '
    { kind = $1; w = $2; n[kind]++ }
    !(w ~ /^[a-z]+$/ && length(w) >= 3 && length(w) <= 10 && NF == 2) { print "bad entry: \"" $0 "\""; bad=1 }
    seen[kind, w]++ == 1 { print "duplicate " (kind == "a" ? "adjective" : "word") ": " w; bad=1 }
    { in_list[kind, w] = 1 }
    END {
      for (k in in_list) { split(k, p, SUBSEP); if (p[1] == "a" && (("w", p[2]) in in_list)) { print "in both lists: " p[2]; bad=1 } }
      if (n["a"] < 100) { print "expected at least 100 adjectives, found " n["a"] + 0; bad=1 }
      if (n["w"] < 2048) { print "expected at least 2048 words, found " n["w"] + 0; bad=1 }
      if (bad) exit 1
      print "ok: " n["a"] " adjectives, " n["w"] " words"
    }'
  exit $?
fi

# shortcut: clock+PID seed, not cryptographic; fine for a memorable branch suffix.
tagged | awk -v seed="$(date +%s)$$" '
  BEGIN { srand(seed % 2147483647) }
  $1 == "a" { a[++na] = $2 }
  $1 == "w" { w[++nw] = $2 }
  END { if (!na || !nw) exit 1; print a[int(rand() * na) + 1] "-" w[int(rand() * nw) + 1] }'
