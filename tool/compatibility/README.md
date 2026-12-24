# Flutter migration check

From this directory, run `dart pub get` once. The target app and the bridge
need their usual package resolution (`flutter pub get` in each). Use a Flutter
SDK matching the target app.

```sh
dart run bin/check.dart /path/to/app
dart run bin/check.dart --strict --json /path/to/app/lib/page.dart
dart run test/check_test.dart
```

The check reads Dart sources under lib (or the file or directory supplied)
without executing or editing them. It compares resolved Flutter constructor
calls with the exported widgets API. Findings include missing types, constructors
and named properties, properties the bridge accepts but ignores, and imports
of selected plugins that need migration review. The latter are suggestions,
not proof of incompatibility. JSON results include the path, line and column.
Strict mode returns 1 for any finding.

Use on an app that already analyzes cleanly. Unresolved expressions, dynamic
calls, type compatibility, behavior and platform support need separate review.
Default values are compared as source expressions. Equivalent expressions
can still trigger a finding. This tool runs from the repository checkout.
