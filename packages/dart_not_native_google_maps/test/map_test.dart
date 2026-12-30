import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:dart_not_native_google_maps/dart_not_native_google_maps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart'
    as api;

class _Platform extends api.GoogleMapsFlutterPlatform {
  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required api.MapWidgetConfiguration widgetConfiguration,
    api.MapConfiguration mapConfiguration = const api.MapConfiguration(),
    api.MapObjects mapObjects = const api.MapObjects(),
  }) => const SizedBox.expand();
}

void main() {
  setUp(() {
    final original = api.GoogleMapsFlutterPlatform.instance;
    api.GoogleMapsFlutterPlatform.instance = _Platform();
    addTearDown(() => api.GoogleMapsFlutterPlatform.instance = original);
  });

  testWidgets(
    'updates pins immediately by default and preserves route overlays',
    (tester) async {
      var longitude = 2.0;
      late void Function(VoidCallback) update;
      const route = Polyline(
        polylineId: PolylineId('route'),
        points: [LatLng(1, 2), LatLng(1, 3)],
      );
      final body = d.StatefulBuilder(
        builder: (_, setState) {
          update = setState;
          return GoogleMapView(
            slotId: 'route',
            height: 200,
            initialCameraPosition: const CameraPosition(target: LatLng(1, 2)),
            markers: {pin(longitude)},
            polylines: {route},
          );
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: d.hostApp(body))),
        ),
      );
      await tester.pumpAndSettle();
      update(() => longitude = 3);
      await tester.pump();
      final map = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(map.markers.single.position, const LatLng(1, 3));
      expect(map.polylines.single, route);
      expect(map.myLocationEnabled, isFalse);
    },
  );

  testWidgets(
    'camera events, permission changes and marker updates keep the same map',
    (tester) async {
      var enabled = false;
      var moving = false;
      var markers = {pin(179)};
      late void Function(VoidCallback) update;
      final body = d.StatefulBuilder(
        builder: (_, setState) {
          update = setState;
          return GoogleMapView(
            slotId: 'live',
            height: 320,
            initialCameraPosition: const CameraPosition(
              target: LatLng(1, 179),
              zoom: 10,
            ),
            markers: markers,
            markerAnimationDuration: const Duration(seconds: 1),
            myLocationEnabled: enabled,
            padding: const EdgeInsets.only(bottom: 60),
            onCameraMoveStarted: () => moving = true,
            onCameraIdle: () => moving = false,
          );
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: d.hostApp(body))),
        ),
      );
      await tester.pumpAndSettle();
      final finder = find.byType(GoogleMap);
      GoogleMap map() => tester.widget<GoogleMap>(finder);
      final state = tester.state(finder);
      expect(tester.getSize(finder).height, 320);
      expect(map().padding.bottom, 60);
      expect(map().myLocationEnabled, isFalse);
      map().onCameraMoveStarted!();
      expect(moving, isTrue);
      map().onCameraIdle!();
      expect(moving, isFalse);
      update(() {
        enabled = true;
        markers = {pin(-179)};
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(map().myLocationEnabled, isTrue);
      expect(
        map().markers.single.position.longitude.abs(),
        closeTo(180, 0.001),
      );
      update(() => markers = {pin(-176)});
      await tester.pump();
      expect(
        map().markers.single.position.longitude.abs(),
        closeTo(180, 0.001),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(map().markers.single.position.longitude, closeTo(-178, 0.001));
      expect(map().markers.single.alpha, 0.4);
      expect(map().markers.single.infoWindow.title, 'Member');
      update(() {
        markers = {};
        enabled = false;
      });
      await tester.pumpAndSettle();
      expect(map().markers, isEmpty);
      expect(map().myLocationEnabled, isFalse);
      expect(tester.state(finder), same(state));
    },
  );
}

Marker pin(double longitude) => Marker(
  markerId: const MarkerId('a'),
  position: LatLng(1, longitude),
  alpha: 0.4,
  infoWindow: const InfoWindow(title: 'Member'),
);
