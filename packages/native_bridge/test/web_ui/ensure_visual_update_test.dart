@TestOn('browser')
library;

import 'dart:async';

import 'package:dart_not_native/src/widgets/binding_web.dart' as browser;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the DOM binding waits for the browser to schedule a frame', () async {
    final frame = Completer<void>();
    browser.ensureVisualUpdate(() => frame.complete());
    await Future<void>.value();
    expect(frame.isCompleted, isFalse);
    await frame.future;
  });
}
