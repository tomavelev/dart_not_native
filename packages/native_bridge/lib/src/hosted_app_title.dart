import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'native_ui_app.dart';

/// Publish window metadata independently of the rendered nodes. Both the
/// Flutter renderer and native views run inside a Flutter application.
class HostedAppTitle extends StatefulWidget {
  const HostedAppTitle({required this.app, required this.child, super.key});

  final NativeUIApp app;
  final Widget child;

  @override
  State<HostedAppTitle> createState() => _HostedAppTitleState();
}

class _HostedAppTitleState extends State<HostedAppTitle> {
  bool _current = false;
  // A replacement may publish before Flutter disposes the previous host.
  static _HostedAppTitleState? _owner;
  Title? _host;

  @override
  void initState() {
    super.initState();
    widget.app.applicationTitle.addListener(_publish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current = ModalRoute.isCurrentOf(context) ?? true;
    _host = context.findAncestorWidgetOfExactType<Title>();
    _publish();
  }

  @override
  void didUpdateWidget(HostedAppTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(widget.app, oldWidget.app)) return;
    oldWidget.app.applicationTitle.removeListener(_publish);
    widget.app.applicationTitle.addListener(_publish);
    _publish();
  }

  void _publish() {
    if (!_current) return;
    final value = widget.app.applicationTitle.value;
    if (value == null) {
      _release();
      return;
    }
    _owner = this;
    _setTitle(value.title, value.color);
  }

  void _release() {
    if (!identical(_owner, this)) return;
    _owner = null;
    if (_current) _setTitle(null, null);
  }

  void _setTitle(String? title, int? color) {
    SystemChrome.setApplicationSwitcherDescription(
      ApplicationSwitcherDescription(
        label: title ?? _host?.title ?? '',
        primaryColor: color ?? _host?.color.toARGB32() ?? 0,
      ),
    );
  }

  @override
  void dispose() {
    widget.app.applicationTitle.removeListener(_publish);
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
