#!/usr/bin/env bash
# Print the four suite counts for issue and PR reports.
set -euo pipefail

if [[ "${1:-}" == --write ]]; then
  echo "The backlog moved to GitHub Issues. Printing counts only." >&2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# The last "+N" a run prints is the number of tests that passed.
count() { grep -oE '\+[0-9]+' | tail -1 | tr -d '+'; }

echo "counting - this runs all four suites, so it takes a minute" >&2

app=$(flutter test 2>&1 | count)
pkg=$(cd packages/native_bridge && flutter test 2>&1 | count)
web=$(cd packages/native_bridge && flutter test --platform chrome test/web_ui 2>&1 | count)
bloc=$(cd packages/dart_not_native_bloc && flutter test 2>&1 | count)

for n in "$app" "$pkg" "$web" "$bloc"; do
  [[ "$n" =~ ^[0-9]+$ ]] || { echo "a suite did not report a count - is it red?" >&2; exit 1; }
done

total=$((app + pkg + web + bloc))
echo "package: $pkg"
echo "example apps and goldens: $app"
echo "browser: $web"
echo "bloc package: $bloc"
echo "total: $total"
