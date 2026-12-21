#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
engine="${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}"
mkdir -p build/checks
for name in phase1 combat bag run growth license content playthrough; do
  log="build/checks/$name.log"
  "$engine" --headless --path . --quit-after 600 --script "res://tests/$name.gd" >"$log" 2>&1 || { cat "$log"; exit 1; }
  cat "$log"
  if grep -Eq 'ERROR:|Assertion failed|실패 [1-9]' "$log" || ! grep -Eq '검사 통과|실패 0건|기본 출격 완료|기본 마당 10회 완료' "$log"; then exit 1; fi
done
for mode in write read; do
  log="build/checks/compat-$mode.log"
  "$engine" --headless --path . --quit-after 60 --script res://tests/persistence.gd -- "$mode" "$$" >"$log" 2>&1 || { cat "$log"; exit 1; }
  cat "$log"
  if grep -Eq 'ERROR:|Assertion failed' "$log" || ! grep -q '검사 통과' "$log"; then exit 1; fi
done
