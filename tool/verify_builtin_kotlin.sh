#!/usr/bin/env bash
# Build a fresh AGP 9 host without changing the existing AGP 8 example.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

flutter create --no-pub --platforms android --project-name bridge_probe "$scratch/app"
cd "$scratch/app"
flutter pub add "dart_not_native:{path: '$root/packages/native_bridge'}"

properties=android/gradle.properties
sed '/^android\.builtInKotlin=/d' "$properties" > "$properties.new"
printf '\nandroid.builtInKotlin=true\n' >> "$properties.new"
mv "$properties.new" "$properties"

flutter build apk --debug --no-pub
grep -qx 'android\.builtInKotlin=true' "$properties"
# A successful APK build must also have compiled the Kotlin plugin.
test -n "$(find build/dart_not_native -name DartNotNativePlugin.class -print -quit)"
echo 'Built-in Kotlin verification passed'
