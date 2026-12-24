#!/usr/bin/env bash
# Run every tester, package (including golden), and native integration test.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: tool/test_all.sh [integration-device]

Runs tester tests, package tests (including golden comparisons), then all native
integration tests. Defaults to macos, linux, or windows on the corresponding host.
Pass a device ID from `flutter devices` to use a simulator or connected device.

Set FLUTTER to a Flutter executable path if it is not on PATH.
All suites are attempted; the exit status is nonzero if any suite fails.
EOF
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  usage
  exit 0
fi
if (( $# > 1 )); then
  usage >&2
  exit 2
fi

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
flutter_bin="${FLUTTER:-flutter}"
if ! command -v "$flutter_bin" >/dev/null 2>&1; then
  printf 'Flutter executable not found: %s\n' "$flutter_bin" >&2
  exit 2
fi
flutter_bin="$(command -v "$flutter_bin")"
if [[ "$flutter_bin" != /* ]]; then
  flutter_bin="$(cd "$(dirname "$flutter_bin")" && pwd)/$(basename "$flutter_bin")"
fi

device="${1:-}"
if [[ -z "$device" ]]; then
  case "$(uname -s)" in
    Darwin) device=macos ;;
    Linux) device=linux ;;
    MINGW*|MSYS*|CYGWIN*) device=windows ;;
    *)
      printf 'Pass a native integration device ID from `flutter devices`.\n' >&2
      exit 2
      ;;
  esac
fi

trap 'exit 130' INT
trap 'exit 143' TERM

results=()
failed=0
run_suite() {
  local label="$1" directory="$2" status
  shift 2
  printf '\n== %s ==\n' "$label"
  if (cd "$directory" && "$@"); then
    results+=("PASS: $label")
  else
    status=$?
    if [[ "$status" == 130 || "$status" == 143 ]]; then
      exit "$status"
    fi
    results+=("FAIL: $label (exit $status)")
    failed=1
  fi
}

run_suite 'Tester tests' "$repo_dir" "$flutter_bin" test test
run_suite 'Package tests and goldens' "$repo_dir/packages/item_dropper" \
  "$flutter_bin" test test
run_suite "Integration tests ($device)" "$repo_dir" \
  "$flutter_bin" test integration_test -d "$device"

printf '\n== Results ==\n'
printf '%s\n' "${results[@]}"
exit "$failed"
