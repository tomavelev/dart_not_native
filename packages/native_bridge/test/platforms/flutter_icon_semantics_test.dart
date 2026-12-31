import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a standard icon button announces its tooltip and selection together',
    (tester) async {
      final active = d.ValueNotifier(false);
      addTearDown(active.dispose);
      final app = d.hostApp(
        d.ValueListenableBuilder<bool>(
          valueListenable: active,
          builder: (_, selected, _) => d.IconButton(
            tooltip: selected ? 'Stop shopping' : 'Shopping now',
            isSelected: selected,
            icon: const d.Icon(d.Icons.shopping_cart_outlined),
            selectedIcon: const d.Icon(d.Icons.shopping_cart),
            onPressed: () => active.value = !selected,
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      for (final selected in [false, true]) {
        final tooltip = selected ? 'Stop shopping' : 'Shopping now';
        final icon = selected
            ? Icons.shopping_cart
            : Icons.shopping_cart_outlined;
        expect(
          tester.getSemantics(find.byIcon(icon)),
          isSemantics(
            tooltip: tooltip,
            isButton: true,
            isEnabled: true,
            hasSelectedState: true,
            isSelected: selected,
            hasTapAction: true,
          ),
        );
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
        expect(active.value, !selected);
      }
    },
  );

  testWidgets('a popup trigger has a named action without toggle semantics', (
    tester,
  ) async {
    final app = d.hostApp(
      d.PopupMenuButton<int>(
        tooltip: 'List actions',
        itemBuilder: (_) => const [],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    expect(
      tester.getSemantics(find.byIcon(Icons.more_vert)),
      isSemantics(
        tooltip: 'List actions',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
        hasSelectedState: false,
      ),
    );
  });
}
