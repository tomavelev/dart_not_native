/// Google Maps for dart_not_native Flutter hosts.
library;

import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Keep [slotId] unique and stable while the map is mounted. Use the
/// controller from [onMapCreated] to move the camera after creation.
class GoogleMapView extends d.StatelessWidget {
  const GoogleMapView({
    super.key,
    required this.slotId,
    required this.height,
    required this.initialCameraPosition,
    this.markers = const {},
    this.polylines = const {},
    this.markerAnimationDuration = Duration.zero,
    this.myLocationEnabled = false,
    this.myLocationButtonEnabled = false,
    this.zoomControlsEnabled = false,
    this.mapToolbarEnabled = false,
    this.compassEnabled = true,
    this.padding = EdgeInsets.zero,
    this.onMapCreated,
    this.onCameraMoveStarted,
    this.onCameraMove,
    this.onCameraIdle,
  }) : assert(slotId != ''),
       assert(height > 0);

  final String slotId;
  final double height;
  final CameraPosition initialCameraPosition;
  final Set<Marker> markers;
  final Set<Polyline> polylines;

  /// Existing markers move from their current displayed positions.
  /// New and removed markers take effect immediately.
  final Duration markerAnimationDuration;

  /// Enable only after the host obtains location permission.
  final bool myLocationEnabled;
  final bool myLocationButtonEnabled;
  final bool zoomControlsEnabled;
  final bool mapToolbarEnabled;
  final bool compassEnabled;
  final EdgeInsets padding;
  final MapCreatedCallback? onMapCreated;
  final VoidCallback? onCameraMoveStarted;
  final void Function(CameraPosition)? onCameraMove;
  final VoidCallback? onCameraIdle;

  @override
  d.Widget build(d.BuildContext context) => d.FlutterSlot(
    slotId: slotId,
    height: height,
    builder: (BuildContext context) => _Map(this),
  );
}

class _Map extends StatefulWidget {
  const _Map(this.view);
  final GoogleMapView view;
  @override
  State<_Map> createState() => _MapState();
}

class _MapState extends State<_Map> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(vsync: this, value: 1);
  Map<MarkerId, LatLng> _origins = {};

  Set<Marker> _frame(Set<Marker> targets) {
    final t = _animation.value;
    if (t == 1) return targets;
    return {for (final marker in targets) _interpolate(marker, t)};
  }

  Marker _interpolate(Marker marker, double t) {
    final start = _origins[marker.markerId];
    final end = marker.position;
    if (start == null || start == end) return marker;
    // Take the short route across the antimeridian.
    final delta = (end.longitude - start.longitude + 180) % 360 - 180;
    return marker.copyWith(
      positionParam: LatLng(
        start.latitude + (end.latitude - start.latitude) * t,
        start.longitude + delta * t,
      ),
    );
  }

  @override
  void didUpdateWidget(_Map oldWidget) {
    super.didUpdateWidget(oldWidget);
    final view = widget.view;
    final duration = view.markerAnimationDuration;
    if (duration <= Duration.zero) {
      if (_animation.value != 1) _animation.value = 1;
      _origins = {};
      return;
    }
    final old = oldWidget.view.markers;
    final positions = {
      for (final marker in old) marker.markerId: marker.position,
    };
    final ids = view.markers.map((m) => m.markerId).toSet();
    if (!view.markers.any(
      (m) =>
          positions.containsKey(m.markerId) &&
          positions[m.markerId] != m.position,
    )) {
      _origins.removeWhere((id, _) => !ids.contains(id));
      return;
    }
    _origins = {
      for (final m in _frame(old))
        if (ids.contains(m.markerId)) m.markerId: m.position,
    };
    _animation
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, _) => GoogleMap(
        initialCameraPosition: view.initialCameraPosition,
        markers: _frame(view.markers),
        polylines: view.polylines,
        myLocationEnabled: view.myLocationEnabled,
        myLocationButtonEnabled: view.myLocationButtonEnabled,
        zoomControlsEnabled: view.zoomControlsEnabled,
        mapToolbarEnabled: view.mapToolbarEnabled,
        compassEnabled: view.compassEnabled,
        padding: view.padding,
        onMapCreated: view.onMapCreated,
        onCameraMoveStarted: view.onCameraMoveStarted,
        onCameraMove: view.onCameraMove,
        onCameraIdle: view.onCameraIdle,
      ),
    );
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }
}
