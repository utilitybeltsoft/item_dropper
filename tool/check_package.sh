#!/usr/bin/env bash
# Check the publishable Flutter package independently of its desktop tester.
set -euo pipefail

if (( $# > 1 )) || [[ $# == 1 && $1 != --pana ]]; then
  echo "Usage: tool/check_package.sh [--pana]" >&2
  exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/../packages/item_dropper"
flutter pub get
flutter analyze --no-pub --fatal-infos --fatal-warnings
dart format --output=none --set-exit-if-changed lib test example/lib

if [[ ${1:-} == --pana ]]; then
  echo "Checking pub.dev static analysis points with Pana..."
  # Include local edits and new source files, excluding ignored build outputs
  # and the library lockfile so Pana resolves dependencies from scratch.
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  mkdir "$tmp/package"
  git ls-files --cached --others --exclude-standard -z |
    tar -cf - --null -T - | tar -xf - -C "$tmp/package"

  if ! dart run pana@ --no-dartdoc --json "$tmp/package" > "$tmp/report.json" 2> "$tmp/pana.log"; then
    cat "$tmp/pana.log" >&2
    exit 1
  fi
  # Pana's exit status alone does not guarantee full static analysis points.
  python3 -c '
import json, sys
sections = json.load(sys.stdin)["report"]["sections"]
analysis = next(s for s in sections if s["id"] == "analysis")
print(analysis["summary"])
sys.exit(analysis["grantedPoints"] != analysis["maxPoints"])
' < "$tmp/report.json"
fi
