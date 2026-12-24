import 'dart:convert';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:dart_not_native_maps/dart_not_native_maps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tiles extends TileProvider {
  final image = MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      image;
}

void main() {
  setUp(
    () => installMapView(
      tileUrl: 'tiles/{z}/{x}/{y}',
      userAgentPackageName: 'example.test',
      attribution: const Text('Credit'),
      tileProvider: _Tiles.new,
    ),
  );
  tearDown(() => d.PlatformViewAdapters.map = null);
  Widget buildMap(d.MapView view) => MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: d.PlatformViewAdapters.map!(view) as WidgetBuilder,
      ),
    ),
  );
  testWidgets(
    'renders pins, attribution, overrides and changed center offline',
    (tester) async {
      await tester.pumpWidget(
        buildMap(
          const d.MapView(
            latitude: 42,
            longitude: 23,
            interactive: false,
            tileUrl: 'custom/{z}/{x}/{y}',
            markers: [d.MapMarker(latitude: 42, longitude: 23, label: 'Home')],
          ),
        ),
      );
      expect(find.text('Credit'), findsOneWidget);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.place)).semanticLabel,
        'Home',
      );
      expect(
        tester.widget<TileLayer>(find.byType(TileLayer)).urlTemplate,
        'custom/{z}/{x}/{y}',
      );
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(map.options.interactionOptions.flags, InteractiveFlag.none);
      await tester.pumpWidget(
        buildMap(const d.MapView(latitude: 43, longitude: 21, zoom: 9)),
      );
      await tester.pump();
      expect(map.mapController!.camera.center.latitude, 43);
      expect(map.mapController!.camera.zoom, 9);
    },
  );
  testWidgets('coalesces gestures and cancels pending callbacks on removal', (
    tester,
  ) async {
    final positions = <double>[];
    await tester.pumpWidget(
      buildMap(
        d.MapView(
          latitude: 42,
          longitude: 23,
          onCameraIdle: (lat, lng, zoom) => positions.add(lat),
        ),
      ),
    );
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    void move() =>
        map.options.onPositionChanged!(map.mapController!.camera, true);
    move();
    await tester.pump(const Duration(milliseconds: 150));
    move();
    await tester.pump(const Duration(milliseconds: 150));
    expect(positions, isEmpty);
    await tester.pump(const Duration(milliseconds: 100));
    expect(positions, [42]);
    move();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 300));
    expect(positions, [42]);
  });
}
