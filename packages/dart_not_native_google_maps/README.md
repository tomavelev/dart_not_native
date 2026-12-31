# Google Maps for dart_not_native

Add this package and `google_maps_flutter` to a Flutter host. Configure
the Google Maps SDK and credentials in the host as described in the
[plugin setup guide](https://pub.dev/packages/google_maps_flutter).
The core bridge and raster map adapter do not depend on this package.

Import `package:dart_not_native_google_maps/dart_not_native_google_maps.dart`
and `package:google_maps_flutter/google_maps_flutter.dart`. In a bridge widget,
return a map with a stable slot ID unique among mounted views.

```dart
GoogleMapView(
  slotId: 'live-map',
  height: 360,
  initialCameraPosition: const CameraPosition(
    target: LatLng(42.7, 23.3),
    zoom: 12,
  ),
  markers: markers,
  markerAnimationDuration: const Duration(milliseconds: 900),
  onMapCreated: (controller) => mapController = controller,
)
```

Supply fresh marker sets with stable marker IDs. Animation defaults to off.
Use the controller to move the camera after creation. Camera callbacks report
both gestures and programmatic motion. In a Flutter host, a dialog over the
map keeps the same controller while its slot stays in the tree. Removing the
map lets the plugin dispose the controller.

The location layer defaults to off. Obtain permission in the host before
enabling it. The adapter does not request permissions or publish locations.
It uses a Flutter slot and requires a platform supported by the plugin.

Run `flutter test` in this directory. The tests replace the plugin platform
so they need neither credentials nor a network connection.
