import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/testing.dart' show AppTester;
import 'package:dart_not_native/widgets.dart' as dnn;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppTester taps a keyed ListTile', () async {
    var taps = 0;
    final ui = AppTester.widget(
      dnn.ListTile(
        key: const dnn.ValueKey('trip'),
        title: const dnn.Text('Trip'),
        onTap: () => taps++,
      ),
    );
    addTearDown(ui.app.unmount);
    await ui.tap('trip');
    await ui.tapEvent(ui.eventIds.single);
    expect(taps, 2);
  });

  testWidgets('removing the Flutter host disposes framework state', (
    tester,
  ) async {
    var disposed = false;
    final app = dnn.hostApp(_Probe(() => disposed = true));
    await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
    expect(disposed, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(disposed, isTrue);
  });
}

class _Probe extends dnn.StatefulWidget {
  const _Probe(this.onDispose);
  final VoidCallback onDispose;

  @override
  dnn.State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends dnn.State<_Probe> {
  @override
  dnn.Widget build(dnn.BuildContext context) => const dnn.Text('Probe');

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }
}
