/// What the widget layer asks of the platform, where there is no platform to
/// ask: a plain Dart program, a test on the VM without `dart:ui`.
library;

import 'dart:async';

import '../../routing/history_sync.dart';

/// No history to mirror into: there is no platform keeping one.
HistoryAdapter platformHistory() => const NoHistoryAdapter();

/// Nothing to initialise: there is no engine behind a pure Dart program.
void ensureInitialized() {}

/// On a headless host rendering is synchronous, with no display clock.
void ensureVisualUpdate(void Function() onFrame) => scheduleMicrotask(onFrame);

/// The language the device is set to, as a `languageCode[_countryCode]` tag.
/// With no device to ask, English.
String platformLocale() => 'en';

String platformName() => 'android';
