import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('only the current title owner restores the enclosing title', (
    tester,
  ) async {
    final labels = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setApplicationSwitcherDescription') {
        labels.add((call.arguments as Map)['label'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final visible = ValueNotifier<String?>('First');
    addTearDown(visible.dispose);
    await tester.pumpWidget(
      MaterialApp(
        title: 'Host',
        home: ValueListenableBuilder<String?>(
          valueListenable: visible,
          builder: (_, title, _) => title == null
              ? const SizedBox()
              : NativeUIAppHost(
                  key: ValueKey(title),
                  app: d.hostApp(
                    d.MaterialApp(title: title, home: const d.Text('Body')),
                  ),
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(labels.last, 'First');
    visible.value = 'Second';
    await tester.pumpAndSettle();
    expect(labels.last, 'Second');
    visible.value = null;
    await tester.pumpAndSettle();
    expect(labels.last, 'Host');
  });


  testWidgets(
    'the Flutter host forwards live titles and restores the host title',
    (tester) async {
      final calls = <Map<Object?, Object?>>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setApplicationSwitcherDescription') {
          calls.add(call.arguments as Map<Object?, Object?>);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final title = d.ValueNotifier<String?>('First');
      addTearDown(title.dispose);
      final app = d.hostApp(
        d.ValueListenableBuilder<String?>(
          valueListenable: title,
          builder: (_, value, _) => d.MaterialApp(
            title: value,
            color: const d.Color(0xff334455),
            home: const d.Text('Body'),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          title: 'Host',
          home: NativeUIAppHost(app: app),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls.last['label'], 'First');
      expect(calls.last['primaryColor'], 0xff334455);
      title.value = 'Second';
      await tester.pumpAndSettle();
      expect(calls.last['label'], 'Second');
      title.value = null;
      await tester.pumpAndSettle();
      expect(calls.last['label'], 'Host');
      expect(calls.last['primaryColor'], 0xff334455);
    },
  );
}
