#!/usr/bin/env bash
# The village slice played in real Godot: eight launches side by side, each with
# its own data folder (XDG_DATA_HOME), so the developer's save is never touched.
# Fails on any FAIL line, any SCRIPT ERROR, or a part that does not finish.
# Usage: GODOT=/path/to/Godot_v4.7.2 [PROJECT=<dir>] [PARTS="a b"] tools/fixtures/run_village_check.sh
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
project="${PROJECT:-$(cd "$here/../.." && pwd)}"
godot="${GODOT:-godot}"
parts="${PARTS:-a b c d e f g h}"
work="$(mktemp -d)"
failed=0
if [ ! -d "$project/.godot" ]; then timeout 600 "$godot" --headless --editor --quit --path "$project" > "$work/import.log" 2>&1; fi
for p in $parts; do
  XDG_DATA_HOME="$work/$p" timeout 170 "$godot" --headless --fixed-fps 60 --path "$project" -s res://tools/fixtures/village_check.gd -- "part=$p" > "$work/$p.log" 2>&1 &
done
wait
for p in $parts; do
  grep -E "^(PASS|FAIL) " "$work/$p.log" | sed "s/^/  [$p] /"
  if ! grep -q "^PART $p: ALL PASS" "$work/$p.log" || grep -q "SCRIPT ERROR" "$work/$p.log"; then
    echo "FAIL part $p ($work/$p.log)"; grep -A1 "SCRIPT ERROR" "$work/$p.log" | head -6; failed=1
  fi
done
echo "logs: $work"
if [ $failed -eq 0 ]; then echo "THE VILLAGE PLAYS THROUGH IN GODOT"; else echo "VILLAGE CHECK FAILED"; fi
exit $failed
