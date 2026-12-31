import 'dart:async';

import 'package:dart_not_native/widgets.dart' as bridge;
import 'package:flutter/scheduler.dart' show SchedulerPhase;
import 'package:flutter/widgets.dart' show Builder, SizedBox;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a failed callback does not strand later frame work', (
    tester,
  ) async {
    final binding = bridge.WidgetsBinding.instance;
    final errors = <Object>[];
    final failure = StateError('failed callback');
    var ran = false;
    var ended = false;
    runZonedGuarded(() {
      binding.addPostFrameCallback((_) => throw failure);
    }, (error, _) => errors.add(error));
    binding.addPostFrameCallback((_) => ran = true);
    binding.endOfFrame.then((_) => ended = true);
    binding.ensureVisualUpdate();
    await tester.pump();
    expect(errors, [failure]);
    expect(ran, isTrue);
    expect(ended, isTrue);
  });

  testWidgets('an idle host runs queued work once at the requested frame', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    final phases = <SchedulerPhase>[];
    final binding = bridge.WidgetsBinding.instance;
    binding
      ..addPostFrameCallback((_) => phases.add(tester.binding.schedulerPhase))
      ..ensureVisualUpdate()
      ..ensureVisualUpdate()
      ..addPostFrameCallback((_) => phases.add(tester.binding.schedulerPhase));
    await tester.idle();
    expect(phases, isEmpty);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump();
    expect(phases, [
      SchedulerPhase.postFrameCallbacks,
      SchedulerPhase.postFrameCallbacks,
    ]);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump();
    expect(phases, hasLength(2));
  });

  testWidgets('a request during build joins the current frame', (tester) async {
    final phases = <SchedulerPhase>[];
    await tester.pumpWidget(
      Builder(
        builder: (_) {
          bridge.WidgetsBinding.instance
            ..addPostFrameCallback(
              (_) => phases.add(tester.binding.schedulerPhase),
            )
            ..ensureVisualUpdate();
          return const SizedBox();
        },
      ),
    );
    expect(phases, [SchedulerPhase.postFrameCallbacks]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'a request from a post-frame callback targets the following frame',
    (tester) async {
      final calls = <int>[];
      final binding = bridge.WidgetsBinding.instance;
      binding
        ..addPostFrameCallback((_) {
          calls.add(1);
          binding
            ..addPostFrameCallback((_) => calls.add(2))
            ..ensureVisualUpdate();
        })
        ..ensureVisualUpdate();
      await tester.pump();
      expect(calls, [1]);
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump();
      expect(calls, [1, 2]);
    },
  );

  testWidgets(
    'a callback without an explicit request still runs after a synchronous build',
    (tester) async {
      var count = 0;
      bridge.WidgetsBinding.instance.addPostFrameCallback((_) => count++);
      expect(count, 0);
      await tester.idle();
      expect(count, 1);
    },
  );
}
