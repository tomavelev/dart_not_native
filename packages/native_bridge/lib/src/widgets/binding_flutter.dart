/// What the widget layer asks of the platform, on a Flutter host.
///
/// An app migrated from Flutter calls plugins - shared_preferences, a
/// database - before `runApp`, and a plugin talks over a platform channel
/// that only exists once Flutter's own binding does. So here
/// `WidgetsFlutterBinding.ensureInitialized()` has to be the real one.
library;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/widgets.dart' as flutter;

import '../../routing/history_sync.dart';

/// No history to mirror into. A Flutter host has a back gesture and no stack
/// of its own - and on the web, where there is one, it is Flutter's to keep.
HistoryAdapter platformHistory() => const NoHistoryAdapter();

/// Starts Flutter's binding, so platform channels work before `runApp`.
void ensureInitialized() => flutter.WidgetsFlutterBinding.ensureInitialized();

/// Join the current frame if it is still building, or wake an idle host.
void ensureVisualUpdate(void Function() onFrame) {
  flutter.WidgetsFlutterBinding.ensureInitialized()
    ..addPostFrameCallback((_) => onFrame())
    ..ensureVisualUpdate();
}

/// The language the device is set to, as a `languageCode[_countryCode]` tag.
String platformLocale() {
  // The binding supplies the host dispatcher, including locale overrides
  // used by Flutter's widget tests. The caller handles a missing binding.
  final dispatcher = flutter.WidgetsBinding.instance.platformDispatcher;
  final locale = dispatcher.locales.firstOrNull ?? dispatcher.locale;
  final country = locale.countryCode;
  return country == null || country.isEmpty
      ? locale.languageCode
      : '${locale.languageCode}_$country';
}

String platformName() => defaultTargetPlatform.name;
