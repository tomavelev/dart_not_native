import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a radio and a tile share the nearest group of their type', () async {
    final changes = <int?>[];
    final app = AppTester.widget(
      RadioGroup<int>(
        groupValue: 1,
        onChanged: changes.add,
        child: const Column(
          children: [
            Radio<int>(value: 1, toggleable: true),
            RadioListTile<int>(value: 2, title: Text('Two')),
          ],
        ),
      ),
    );
    addTearDown(app.app.unmount);
    final radios = app.ofType('Radio');
    expect(radios.map((r) => r.props['selected']), [true, false]);
    for (final radio in radios) {
      await app.tapEvent(radio.props['eventId'] as String);
    }
    expect(changes, [null, 2]);
  });

  test('radios skip nested groups with a narrower value type', () async {
    final numbers = <num?>[];
    final integers = <int?>[];
    final app = AppTester.widget(
      RadioGroup<num>(
        groupValue: 1.5,
        onChanged: numbers.add,
        child: RadioGroup<int>(
          groupValue: 2,
          onChanged: integers.add,
          child: const Column(
            children: [
              Radio<num>(value: 1.5, toggleable: true),
              RadioListTile<num>(value: 2.5, title: Text('Two and a half')),
              Radio<int>(value: 3),
            ],
          ),
        ),
      ),
    );
    addTearDown(app.app.unmount);
    final radios = app.ofType('Radio');
    expect(radios.map((r) => r.props['selected']), [true, false, false]);
    for (final radio in radios) {
      await app.tapEvent(radio.props['eventId'] as String);
    }
    expect(numbers, [null, 2.5]);
    expect(integers, [3]);
  });

  for (final multi in [false, true]) {
    test(
      'segments preserve the input set and enforce selection (multi=$multi)',
      () async {
        final changes = <Set<int>>[];
        final app = AppTester.widget(
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('One')),
              ButtonSegment(value: 2, label: Text('Two')),
              ButtonSegment(value: 3, label: Text('Three'), enabled: false),
            ],
            selected: const {1},
            multiSelectionEnabled: multi,
            onSelectionChanged: changes.add,
          ),
        );
        addTearDown(app.app.unmount);
        final chips = app.nodes
            .where((n) => n.props.containsKey('selected'))
            .toList();
        expect(chips.last.props['tapEventId'], isNull);
        await app.emit(chips.first.props['tapEventId'] as String);
        expect(changes, isEmpty);
        await app.emit(chips[1].props['tapEventId'] as String);
        expect(changes.single, {if (multi) 1, 2});
      },
    );
  }
}
