import 'dart:async';
import 'package:camera/camera.dart' as camera;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:dart_not_native_camera/dart_not_native_camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final log = <String>[];
  setUp(log.clear);
  tearDown(() => d.PlatformViewAdapters.camera = null);
  Widget preview({
    bool active = true,
    d.CameraFacing facing = d.CameraFacing.back,
  }) {
    final build =
        d.PlatformViewAdapters.camera!(
              d.CameraPreview(
                active: active,
                facing: facing,
                onStatus: (status, _) => log.add(status),
              ),
            )
            as WidgetBuilder;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(builder: build),
    );
  }

  PreviewSession session(String name) => PreviewSession(
    preview: Text(name),
    close: () async {
      log.add('closed $name');
    },
  );

  testWidgets('inactive, lens changes and removal release the camera', (
    tester,
  ) async {
    installCameraPreview(open: (facing) async => session(facing.name));
    await tester.pumpWidget(preview(active: false));
    await tester.pumpWidget(preview());
    await tester.pump();
    expect(find.text('back'), findsOneWidget);
    await tester.pumpWidget(preview(facing: d.CameraFacing.front));
    await tester.pump();
    expect(find.text('front'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(log, ['stopped', 'ready', 'closed back', 'ready', 'closed front']);
  });

  testWidgets('late permission response cannot reopen a stopped camera', (
    tester,
  ) async {
    final opened = Completer<PreviewSession>();
    installCameraPreview(open: (_) => opened.future);
    await tester.pumpWidget(preview());
    await tester.pumpWidget(preview(active: false));
    opened.complete(session('late'));
    await tester.pump();
    expect(log, ['closed late', 'stopped']);
    expect(find.text('late'), findsNothing);
  });

  testWidgets('permission denial and unavailable lens are distinct', (
    tester,
  ) async {
    installCameraPreview(
      open: (facing) async {
        if (facing == d.CameraFacing.back) {
          throw camera.CameraException('CameraAccessDenied', 'Denied');
        }
        return null;
      },
    );
    await tester.pumpWidget(preview());
    await tester.pumpWidget(preview(facing: d.CameraFacing.front));
    expect(log, ['denied', 'unavailable']);
  });
  testWidgets('backgrounding releases the session until resume', (
    tester,
  ) async {
    installCameraPreview(open: (_) async => session('back'));
    await tester.pumpWidget(preview());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(log, ['ready', 'closed back', 'stopped']);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(log.last, 'ready');
  });
}
