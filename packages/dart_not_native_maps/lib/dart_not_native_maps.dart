/// Raster tile maps for Android native slots and Flutter hosts.
library;

import 'dart:async';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Install before runApp. Supply a fresh provider per map if overriding
/// the network provider. TileLayer owns and disposes that provider.
void installMapView({
  required String tileUrl,
  required String userAgentPackageName,
  required Widget attribution,
  TileProvider Function()? tileProvider,
}) {
  d.PlatformViewAdapters.map = (view) =>
      (BuildContext context) =>
          _Map(view, tileUrl, userAgentPackageName, attribution, tileProvider);
}

class _Map extends StatefulWidget {
  const _Map(
    this.view,
    this.url,
    this.packageName,
    this.attribution,
    this.provider,
  );
  final d.MapView view;
  final String url;
  final String packageName;
  final Widget attribution;
  final TileProvider Function()? provider;
  @override
  State<_Map> createState() => _MapState();
}

class _MapState extends State<_Map> {
  final _controller = MapController();
  late final _tiles = widget.provider?.call() ?? NetworkTileProvider();
  Timer? _idle;
  LatLng get _center => LatLng(widget.view.latitude, widget.view.longitude);

  @override
  void didUpdateWidget(_Map oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.view;
    final view = widget.view;
    if (!view.interactive) _idle?.cancel();
    if (old.latitude != view.latitude ||
        old.longitude != view.longitude ||
        old.zoom != view.zoom) {
      _idle?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.move(_center, widget.view.zoom);
      });
    }
  }

  void _position(MapCamera camera, bool gesture) {
    _idle?.cancel();
    if (!gesture ||
        !widget.view.interactive ||
        widget.view.onCameraIdle == null) {
      return;
    }
    _idle = Timer(const Duration(milliseconds: 200), () {
      widget.view.onCameraIdle?.call(
        camera.center.latitude,
        camera.center.longitude,
        camera.zoom,
      );
    });
  }

  @override
  void dispose() {
    _idle?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: _center,
        initialZoom: view.zoom,
        interactionOptions: InteractionOptions(
          flags: view.interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onPositionChanged: _position,
      ),
      children: [
        TileLayer(
          urlTemplate: view.tileUrl ?? widget.url,
          userAgentPackageName: widget.packageName,
          tileProvider: _tiles,
        ),
        MarkerLayer(
          markers: [
            for (final pin in view.markers)
              Marker(
                point: LatLng(pin.latitude, pin.longitude),
                child: Icon(
                  Icons.place,
                  color: Colors.red,
                  semanticLabel: pin.label,
                ),
              ),
          ],
        ),
        Align(alignment: Alignment.bottomRight, child: widget.attribution),
      ],
    );
  }
}
