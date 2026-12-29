#!/usr/bin/env bash
# Fixed verification targets only. Never forward user arguments to a tool.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
usage='Usage: tool/verify.sh [--all|--web|--ios|--help]'
if (( $# > 1 )); then echo "$usage" >&2; exit 64; fi
mode=${1-local}
case "$mode" in
  local|--all|--web|--ios) ;;
  --help) echo "$usage"; exit 0 ;;
  *) echo "$usage" >&2; exit 64 ;;
esac

export CI=true FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true
for executable in dart flutter; do
  command -v "$executable" >/dev/null || {
    echo "Missing $executable on PATH" >&2
    exit 1
  }
done

if [[ "$mode" == --ios ]]; then
  [[ $(uname -s) == Darwin ]] || { echo "iOS verification requires macOS and Xcode." >&2; exit 1; }
  [[ -s .dart_tool/package_config.json ]] || { echo "Prepare dependencies per TESTING.md." >&2; exit 1; }
  flutter build ios --simulator --debug --no-codesign --no-pub
  test -x build/ios/iphonesimulator/Runner.app/Runner
  echo "iOS simulator build passed for $(git rev-parse --short HEAD)"
  exit 0
fi

bridge=packages/native_bridge
packages=("$bridge" packages/dart_not_native_bloc packages/dart_not_native_local_auth
          packages/dart_not_native_camera packages/dart_not_native_maps
          packages/dart_not_native_riverpod .)
required=("$bridge")
if [[ "$mode" != --web ]]; then
  required=("${packages[@]}" tool/compatibility)
fi
for package in "${required[@]}"; do
  if [[ ! -s "$package/.dart_tool/package_config.json" ]]; then
    echo "Missing dependencies in $package. See TESTING.md for offline setup." >&2
    exit 1
  fi
done

# Retain warnings, failures and summaries without printing every passing case.
# pipefail propagates the tool's exit status through the output filter.
analyze_sources() {
  printf '\nAnalyzing %s\n' "$PWD"
  dart analyze "$@" | awk '!/^[[:space:]]*info - /'
}

run_suite() {
  printf '\nTesting %s %s\n' "$PWD" "$*"
  flutter test --no-pub --reporter=expanded --test-randomize-ordering-seed=0 "$@" |
    awk '!/^[0-9]+:[0-9]+ \+[0-9]+(~[0-9]+)?: / || /All tests passed|\[E\]|Some tests failed/'
}

if [[ "$mode" != --web ]]; then
  for package in "${packages[@]}"; do
    cd "$root/$package"
    analyze_sources lib
  done
  cd "$root/tool/compatibility"
  analyze_sources bin test
  dart test/check_test.dart
  for package in "${packages[@]}"; do
    cd "$root/$package"
    run_suite --concurrency=4
  done
fi
if [[ "$mode" != local ]]; then
  cd "$root/$bridge"
  run_suite --platform chrome test/web_ui
fi
printf '\nVerification passed (%s)\n' "$mode"
