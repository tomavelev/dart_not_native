import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppTester ui;
  late BuildContext page;
  void mount(Widget form) {
    ui = AppTester.widget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            page = context;
            return Scaffold(body: form);
          },
        ),
      ),
    );
    addTearDown(ui.app.unmount);
  }

  Widget ranked(double rank, Widget child) =>
      FocusTraversalOrder(order: NumericFocusOrder(rank), child: child);
  Widget field(String name) => TextField(key: ValueKey(name));
  Future<void> focus(String name) => ui.emit('${ui.eventIdOf(name)}_focus');
  void links(String name, String? previous, String? next) {
    final props = ui.get(name).props;
    expect(
      props['focusPrevious'],
      previous == null ? '' : ui.eventIdOf(previous),
      reason: 'before $name',
    );
    expect(
      props['focusNext'],
      next == null ? '' : ui.eventIdOf(next),
      reason: 'after $name',
    );
  }

  test(
    'ordinary forms keep platform defaults and track implicit focus',
    () async {
      mount(Column(children: [field('a'), field('b')]));
      expect(ui.get('a').props, isNot(contains('focusNext')));
      await focus('b');
      expect(FocusScope.of(page).previousFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('a').props['focusVersion'], 1);
    },
  );

  test(
    'FocusScope uses rebuilt ranks from the still focused form field',
    () async {
      late StateSetter update;
      var rank = 3.0;
      mount(
        StatefulBuilder(
          builder: (_, setState) {
            update = setState;
            return Column(
              children: [
                ranked(rank, field('changing')),
                ranked(1, TextFormField(key: const ValueKey('start'))),
                ranked(2, field('fixed')),
              ],
            );
          },
        ),
      );
      await focus('start');
      expect(FocusScope.of(page).nextFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('fixed').props['focusVersion'], 1);
      update(() => rank = 1.5);
      await pumpEventQueue();
      links('start', null, 'changing');
      expect(FocusScope.of(page).nextFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('changing').props['focusVersion'], 1);
    },
  );

  test(
    'nested groups move as units, ties and unranked fields stay stable',
    () async {
      mount(
        FocusTraversalGroup(
          policy: const OrderedTraversalPolicy(),
          child: Column(
            children: [
              field('unranked'),
              ranked(2, field('tie')),
              ranked(
                1,
                FocusTraversalGroup(
                  child: Column(
                    children: [
                      ranked(100, field('second')),
                      ranked(-1, field('first')),
                    ],
                  ),
                ),
              ),
              ranked(2, field('alsoTie')),
              FocusTraversalGroup(
                policy: const WidgetOrderTraversalPolicy(),
                child: Column(
                  children: [
                    ranked(10, field('penultimate')),
                    ranked(0, field('last')),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      links('first', null, 'second');
      links('second', 'first', 'tie');
      links('tie', 'second', 'alsoTie');
      links('alsoTie', 'tie', 'unranked');
      links('unranked', 'alsoTie', 'penultimate');
      links('last', 'penultimate', null);
      await focus('first');
      expect(FocusScope.of(page).previousFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('last').props['focusVersion'], 1);
      await focus('second');
      expect(FocusScope.of(page).nextFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('tie').props['focusVersion'], 1);
    },
  );

  test(
    'skips ineligible fields even when starting from a skipped field',
    () async {
      final skipped = FocusNode(skipTraversal: true);
      final blocked = FocusNode(canRequestFocus: false);
      addTearDown(skipped.dispose);
      addTearDown(blocked.dispose);
      mount(
        Column(
          children: [
            field('a'),
            const TextField(key: ValueKey('disabled'), enabled: false),
            const TextField(key: ValueKey('readonly'), readOnly: true),
            TextField(key: const ValueKey('skipped'), focusNode: skipped),
            TextField(key: const ValueKey('blocked'), focusNode: blocked),
            FocusTraversalGroup(
              descendantsAreTraversable: false,
              child: field('excluded'),
            ),
            field('b'),
          ],
        ),
      );
      links('a', null, 'b');
      links('b', 'a', null);
      for (final id in [
        'disabled',
        'readonly',
        'skipped',
        'blocked',
        'excluded',
      ]) {
        expect(ui.get(id).props['focusSkip'], isTrue);
        links(id, 'a', 'b');
      }
      await focus('skipped');
      expect(FocusScope.of(page).nextFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('b').props['focusVersion'], 1);
    },
  );

  test(
    'top modal owns focus even when empty, then restores the previous scope',
    () async {
      mount(Column(children: [field('pageA'), field('pageB')]));
      final dialog = showDialog<void>(
        context: page,
        builder: (_) => Column(
          children: [ranked(2, field('last')), ranked(1, field('first'))],
        ),
      );
      await pumpEventQueue();
      links('first', 'last', 'last');
      links('last', 'first', 'first');
      await focus('first');
      expect(FocusScope.of(page).previousFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('last').props['focusVersion'], 1);
      final sheet = showModalBottomSheet<void>(
        context: page,
        builder: (_) => const Text('No fields'),
      );
      await pumpEventQueue();
      expect(FocusScope.of(page).nextFocus(), isFalse);
      Navigator.pop(page);
      await sheet;
      await pumpEventQueue();
      await focus('last');
      expect(FocusScope.of(page).nextFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('first').props['focusVersion'], 1);
      Navigator.pop(page);
      await dialog;
      await pumpEventQueue();
      expect(FocusScope.of(page).nextFocus(), isTrue);
      await pumpEventQueue();
      expect(ui.get('pageA').props['focusVersion'], 1);
    },
  );
}
