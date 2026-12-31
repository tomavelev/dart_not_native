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

# Check the host Gradle actually configured. Older templates can ignore
# the flag and a user-level gradle.properties can override the project.
cat >> android/app/build.gradle.kts <<'KOTLIN'

check(androidComponents.pluginVersion.major >= 9) {
    "The built-in Kotlin probe requires an AGP 9+ template"
}
check(providers.gradleProperty("android.builtInKotlin").orNull == "true") {
    "The effective android.builtInKotlin setting must be true"
}
KOTLIN

flutter build apk --debug --no-pub
# A successful APK build must also have compiled the Kotlin plugin.
if [[ -z "$(find build/dart_not_native -name DartNotNativePlugin.class -print -quit)" ]]; then
  echo 'The APK built without compiling DartNotNativePlugin.class' >&2
  exit 1
fi
echo 'Built-in Kotlin verification passed'
