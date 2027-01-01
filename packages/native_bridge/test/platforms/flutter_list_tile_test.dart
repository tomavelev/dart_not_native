import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showTile(WidgetTester tester, d.Widget tile) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: d.hostApp(tile))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a tile announces its title, subtitle and button state together',
    (tester) async {
      var taps = 0;
      await showTile(
        tester,
        d.ListTile(
          title: const d.Text('Profile'),
          subtitle: const d.Text('Your name'),
          onTap: () => taps++,
        ),
      );
      final node = find.semantics
          .byLabel('Profile\nYour name')
          .evaluate()
          .single;
      expect(
        node,
        isSemantics(
          isButton: true,
          isFocusable: true,
          hasSelectedState: false,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.text('Your name'));
      expect(taps, 1);
    },
  );

  testWidgets('a choice announces both selection states on the same row', (
    tester,
  ) async {
    final active = d.ValueNotifier(false);
    addTearDown(active.dispose);
    await showTile(
      tester,
      d.ValueListenableBuilder<bool>(
        valueListenable: active,
        builder: (_, selected, _) => d.ListTile(
          title: const d.Text('Germany'),
          subtitle: const d.Text('From 16'),
          selected: selected,
          onTap: () => active.value = !selected,
        ),
      ),
    );

    void expectChoice(bool selected) {
      expect(
        tester.getSemantics(find.text('Germany')),
        isSemantics(
          label: 'Germany\nFrom 16',
          isButton: true,
          hasTapAction: true,
          hasSelectedState: true,
          isSelected: selected,
        ),
      );
    }

    expectChoice(false);
    await tester.tap(find.text('Germany'));
    await tester.pumpAndSettle();
    expectChoice(true);
    await tester.tap(find.text('Germany'));
    await tester.pumpAndSettle();
    expectChoice(false);
  });

  testWidgets('a disabled action retains its role without an action', (
    tester,
  ) async {
    await showTile(
      tester,
      d.ListTile(
        title: const d.Text('Edit'),
        enabled: false,
        onTap: () => fail('disabled tile fired'),
      ),
    );
    expect(
      tester.getSemantics(find.text('Edit')),
      isSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
  });

  testWidgets('a long press alone makes a tile actionable', (tester) async {
    await showTile(
      tester,
      d.ListTile(title: const d.Text('Hold'), onLongPress: () {}),
    );
    expect(
      tester.getSemantics(find.text('Hold')),
      isSemantics(
        isButton: true,
        isEnabled: true,
        hasTapAction: false,
        hasLongPressAction: true,
      ),
    );
  });

  testWidgets('a dialog groups passive tile text apart from its action', (
    tester,
  ) async {
    var taps = 0;
    final tile = d.ListTile(
      title: const d.Text('Linked pantry item'),
      subtitle: const d.Text('Pantry item unavailable'),
      trailing: d.IconButton(
        tooltip: 'Unlink pantry item',
        icon: const d.Icon(d.Icons.link_off),
        onPressed: () => taps++,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AlertDialog(content: NativeUIAppHost(app: d.hostApp(tile))),
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.getSemantics(find.text('Linked pantry item'));
    expect(
      title,
      isSemantics(
        label: 'Linked pantry item\nPantry item unavailable',
        isButton: false,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: false,
      ),
    );
    expect(
      tester.getSemantics(find.text('Pantry item unavailable')),
      same(title),
    );
    final unlink = find.byTooltip('Unlink pantry item');
    expect(
      tester.getSemantics(unlink),
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
    );
    await tester.tap(unlink);
    expect(taps, 1);
  });

  testWidgets('a passive tile can still share an enclosing label', (
    tester,
  ) async {
    const tile = d.ListTile(
      title: d.Text('ABC'),
      subtitle: d.Text('Expires today'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Semantics(
          container: true,
          child: Column(
            children: [
              const Text('Active codes'),
              NativeUIAppHost(app: d.hostApp(tile)),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('ABC')),
      isSemantics(
        label: 'Active codes\nABC\nExpires today',
        isButton: false,
        hasTapAction: false,
      ),
    );
  });

  testWidgets('a passive tile has no button role', (tester) async {
    await showTile(tester, const d.ListTile(title: d.Text('Info')));
    expect(
      tester.getSemantics(find.text('Info')),
      isSemantics(isButton: false, hasTapAction: false),
    );
  });

  testWidgets('a disabled passive choice keeps its state and trailing action', (
    tester,
  ) async {
    var taps = 0;
    await showTile(
      tester,
      d.ListTile(
        title: const d.Text('Archive'),
        enabled: false,
        selected: false,
        trailing: d.IconButton(
          tooltip: 'Details',
          icon: const d.Icon(d.Icons.info),
          onPressed: () => taps++,
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Archive')),
      isSemantics(
        hasEnabledState: true,
        isEnabled: false,
        hasSelectedState: true,
        isSelected: false,
        isButton: false,
        hasTapAction: false,
      ),
    );
    final details = find.byTooltip('Details');
    expect(
      tester.getSemantics(details),
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
    );
    await tester.tap(details);
    expect(taps, 1);
  });
}
