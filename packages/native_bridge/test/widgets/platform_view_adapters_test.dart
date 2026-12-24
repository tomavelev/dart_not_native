import 'package:dart_not_native/core.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _SlotRenderer extends InMemoryRenderer
    implements FlutterViewAdapterHost {}

void main() {
  tearDown(() {
    PlatformViewAdapters.camera = null;
    PlatformViewAdapters.map = null;
  });

  test('adapters are opt-in and limited to compatible hosts', () {
    final app = hostApp(
      const Column(
        children: [
          CameraPreview(key: ValueKey('camera'), active: false),
          MapView(key: ValueKey('map'), latitude: 1, longitude: 2),
        ],
      ),
    );
    final slots = _SlotRenderer();
    app.mount(slots);
    expect(FlutterSlots.slotIdsIn(slots.tree!), isEmpty);
    app.unmount();
    PlatformViewAdapters.camera = (view) => view;
    PlatformViewAdapters.map = (view) => view;
    final adapted = hostApp(
      const Column(
        children: [
          CameraPreview(key: ValueKey('camera'), active: false),
          MapView(key: ValueKey('map'), latitude: 1, longitude: 2),
        ],
      ),
    )..mount(slots);
    final ids = FlutterSlots.slotIdsIn(slots.tree!);
    expect(ids, hasLength(2));
    final builders = ids.map(FlutterSlots.instance.builderOf);
    expect(builders.whereType<CameraPreview>().single.active, isFalse);
    expect(builders.whereType<MapView>().single.latitude, 1);
    adapted.unmount();
    for (final id in ids) {
      FlutterSlots.instance.unregister(id);
    }
    final other = InMemoryRenderer();
    final ordinary = hostApp(const CameraPreview())..mount(other);
    expect(FlutterSlots.slotIdsIn(other.tree!), isEmpty);
    ordinary.unmount();
  });
}
