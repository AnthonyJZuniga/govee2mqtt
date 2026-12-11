#!/usr/bin/env bash
# Warn-only file size check for .rs files changed vs upstream/main.
# info over 300 lines, WARNING over 500. Always exits 0.
base="${1:-upstream/main}"
git diff --name-only "$base" -- '*.rs' | while read -r f; do
  [ -f "$f" ] || continue
  n=$(wc -l < "$f")
  if [ "$n" -gt 500 ]; then echo "WARNING: $f has $n lines (>500)"
  elif [ "$n" -gt 300 ]; then echo "info: $f has $n lines (>300)"; fi
done
exit 0
