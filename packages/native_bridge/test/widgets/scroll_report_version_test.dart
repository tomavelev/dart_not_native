import 'package:dart_not_native/core.dart' show EventBindings;
import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final lazy in [false, true]) {
    test('a jump supersedes queued reports (lazy: $lazy)', () async {
      final controller = ScrollController();
      final changes = <double>[];
      controller.addListener(() => changes.add(controller.offset));
      final updates = <double>[];
      final list = lazy
          ? ListView.builder(
              controller: controller,
              itemCount: 100,
              itemExtent: 50,
              itemBuilder: (_, i) => Text('Row $i'),
            )
          : SingleChildScrollView(
              controller: controller,
              child: const SizedBox(height: 5000),
            );
      final app = AppTester.widget(
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (event) {
            updates.add(event.metrics.pixels);
            return false;
          },
          child: list,
        ),
      );
      addTearDown(app.app.unmount);
      final id =
          app.ofType(lazy ? 'LazyList' : 'Scroll').single.props['scrollEventId']
              as String;
      final before = EventBindings.buildOf(app.tree)!;
      Future<void> report(int build, double offset) async {
        final saved = EventBindings.eventBuild;
        try {
          EventBindings.eventBuild = build;
          await app.emit(id, {'offset': offset, 'viewport': offset});
        } finally {
          EventBindings.eventBuild = saved;
        }
      }

      controller.jumpTo(500);
      await report(before, 100);
      expect(controller.offset, 500);
      expect(controller.position.viewportDimension, isNot(100));
      final current = EventBindings.buildOf(app.tree)!;
      expect(current, greaterThan(before));
      app.app.render();
      await report(current, 480); // The renderer clamped the jump.
      expect(controller.offset, 480);
      for (var i = 0; i < 20; i++) {
        app.app.render();
      }
      await report(before, 200); // Even after the callback history rolls over.
      expect(changes, [500, 480]);
      expect(updates, [480]);
    });
  }

  test(
    'an old animation cannot overwrite a second jump without listeners',
    () async {
      final controller = ScrollController();
      final app = AppTester.widget(
        SingleChildScrollView(
          controller: controller,
          child: const SizedBox(height: 1000),
        ),
      );
      addTearDown(app.app.unmount);
      final id = app.ofType('Scroll').single.props['scrollEventId'] as String;
      await controller.animateTo(
        50,
        duration: const Duration(milliseconds: 1),
        curve: Curves.linear,
      );
      final old = EventBindings.buildOf(app.tree)!;
      controller.jumpTo(80);
      try {
        EventBindings.eventBuild = old;
        await app.emit(id, {'offset': 35});
      } finally {
        EventBindings.eventBuild = null;
      }
      expect(controller.offset, 80);
      await app.emit(id, {'offset': 90});
      expect(controller.offset, 90);
    },
  );
}
