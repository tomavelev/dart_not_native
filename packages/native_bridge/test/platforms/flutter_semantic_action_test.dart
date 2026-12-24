import 'package:dart_not_native/platforms/flutter_renderer.dart';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a disabled control keeps its state but offers no tap', (
    tester,
  ) async {
    final app = d.hostApp(
      d.Semantics(
        label: 'Save',
        selected: false,
        enabled: false,
        onTap: () => fail('disabled'),
        child: d.GestureDetector(
          onTap: () {},
          child: const d.SizedBox(width: 80, height: 48),
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
    await tester.pumpAndSettle();
    expect(
      find.semantics.byLabel('Save').evaluate().single,
      isSemantics(
        isSelected: false,
        isEnabled: false,
        isButton: true,
        hasTapAction: false,
      ),
    );
  });

  testWidgets('a semantic tap is independent of the pointer handler', (
    tester,
  ) async {
    final calls = <String>[];
    final app = d.hostApp(
      d.Semantics(
        label: 'Save',
        selected: true,
        enabled: true,
        button: true,
        onTap: () => calls.add('assistive'),
        child: d.GestureDetector(
          onTap: () => calls.add('pointer'),
          child: const d.SizedBox(width: 80, height: 48),
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
    await tester.pumpAndSettle();
    final save = find.semantics.byLabel('Save');
    final node = save.evaluate().single;
    expect(
      node,
      isSemantics(
        isSelected: true,
        isEnabled: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    tester.semantics.tap(save);
    await tester.pump();
    expect(calls, ['assistive']);
    await tester.tap(find.bySemanticsLabel('Save').first);
    await tester.pump();
    expect(calls, ['assistive', 'pointer']);
  });
}
