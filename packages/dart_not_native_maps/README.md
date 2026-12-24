# Raster maps

Add a path dependency on `packages/dart_not_native_maps` in your Flutter app.
Import `package:dart_not_native_maps/dart_not_native_maps.dart` and
`package:flutter/material.dart` as `flutter`. Configure your licensed tile
service and attribution before running the app.

```dart
installMapView(
  tileUrl: 'https://tiles.example.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'org.example.myapp',
  attribution: const flutter.Text('© Example provider'),
);
```

Replace the example settings and provide any required links. Enable Internet
access for network tiles and Material icons for pins. A bridge `MapView`
can override the URL with `tileUrl`. Keep attribution valid for every source.
For custom tile storage supply a `tileProvider` factory per map.

The Android native renderer uses a Flutter slot. Drags beginning on the slot
stay there. Flutter hosts render the map directly. Native iOS and DOM rendering
retain their existing maps. The adapter reports camera position after 200 ms
without gesture updates. Run `flutter test` to test with in-memory tiles.
