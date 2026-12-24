/// Camera plugin support for Android native slots and Flutter hosts.
library;

import 'dart:async';

import 'package:camera/camera.dart' as camera;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/widgets.dart';

/// Installs the adapter before runApp. Supply [open] for specialized devices
/// or tests. A null result means the requested lens is unavailable.
void installCameraPreview({CameraOpener open = _open}) {
  d.PlatformViewAdapters.camera = (view) =>
      (BuildContext context) => _Preview(view, open);
}

typedef CameraOpener = Future<PreviewSession?> Function(d.CameraFacing facing);

class PreviewSession {
  const PreviewSession({required this.preview, required this.close});
  final Widget preview;
  final Future<void> Function() close;
}

Future<PreviewSession?> _open(d.CameraFacing facing) async {
  final lens = facing == d.CameraFacing.front
      ? camera.CameraLensDirection.front
      : camera.CameraLensDirection.back;
  final devices = await camera.availableCameras();
  final device = devices.where((d) => d.lensDirection == lens).firstOrNull;
  if (device == null) return null;
  final controller = camera.CameraController(
    device,
    camera.ResolutionPreset.medium,
    enableAudio: false,
  );
  try {
    await controller.initialize();
    return PreviewSession(
      preview: Center(child: camera.CameraPreview(controller)),
      close: controller.dispose,
    );
  } catch (_) {
    await controller.dispose();
    rethrow;
  }
}

class _Preview extends StatefulWidget {
  const _Preview(this.view, this.open);
  final d.CameraPreview view;
  final CameraOpener open;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> with WidgetsBindingObserver {
  PreviewSession? _session;
  Future<void> _pending = Future.value();
  bool _foreground = true;
  bool _visible = false;
  int _revision = 0;
  String? _status;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_revision == 0 || _visible != visible) {
      _visible = visible;
      _schedule();
    }
  }

  @override
  void didUpdateWidget(_Preview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.view.active != oldWidget.view.active ||
        widget.view.facing != oldWidget.view.facing ||
        widget.open != oldWidget.open) {
      _schedule();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground == foreground) return;
    _foreground = foreground;
    _schedule();
  }

  // Serialise opens and closes. A permission prompt can outlive a page or
  // even cause a pause/resume while the original open is in flight.
  void _schedule() {
    final revision = ++_revision;
    final active = _foreground && _visible && widget.view.active;
    final facing = widget.view.facing;
    final open = widget.open;
    final previous = _session;
    _session = null;
    _pending = _pending.then((_) async {
      String status;
      String? message;
      try {
        await previous?.close();
        if (!mounted || revision != _revision) return;
        if (active) {
          final session = await open(facing);
          if (!mounted || revision != _revision) {
            await session?.close();
            return;
          }
          _session = session;
          status = session == null ? 'unavailable' : 'ready';
        } else {
          status = 'stopped';
        }
      } on camera.CameraException catch (error) {
        status =
            error.code.startsWith('CameraAccessDenied') ||
                error.code == 'CameraAccessRestricted'
            ? 'denied'
            : 'error';
        message = error.description ?? error.code;
      } catch (error) {
        status = 'error';
        message = error.toString();
      }
      if (!mounted || revision != _revision) return;
      setState(() => _status = status);
      widget.view.onStatus?.call(status, message);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _revision++;
    final last = _session;
    if (last != null) unawaited(last.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session != null) return session.preview;
    final status = _status;
    if (status == null || status == 'stopped' || status == 'ready') {
      return const SizedBox.expand();
    }
    return Center(child: Text('Camera: $status'));
  }
}
