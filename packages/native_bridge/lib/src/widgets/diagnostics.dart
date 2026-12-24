part of '../../widgets.dart';

/// Opt-in migration diagnostics. Set [onUnsupportedProperty] to [debugPrint]
/// before mounting an app. With assertions enabled, each widget/property pair
/// is reported once per host. The callback never receives the property's value.
abstract final class WidgetDiagnostics {
  static void Function(String message)? onUnsupportedProperty;
}

bool _checkProperties(_Owner owner, Widget widget) {
  final report = WidgetDiagnostics.onUnsupportedProperty;
  if (report == null) return true;

  void check(String property, Object? value, [Object? fallback]) {
    if (value == fallback) return;
    if ((owner._warnedProperties ??= <String>{}).add(property)) {
      report(
        'dart_not_native: $property is accepted but ignored. '
        'The renderer uses its default behavior.',
      );
    }
  }

  switch (widget) {
    case TextField():
      check('TextField.autocorrect', widget.autocorrect, true);
      check('TextField.enableSuggestions', widget.enableSuggestions, true);
      check(
        'TextField.enableInteractiveSelection',
        widget.enableInteractiveSelection,
      );
      check('TextField.cursorWidth', widget.cursorWidth, 2.0);
      check('TextField.cursorHeight', widget.cursorHeight);
      check('TextField.cursorRadius', widget.cursorRadius);
      check('TextField.showCursor', widget.showCursor);
    case TextFormField():
      check('TextFormField.autocorrect', widget.autocorrect, true);
      check('TextFormField.enableSuggestions', widget.enableSuggestions, true);
      check(
        'TextFormField.enableInteractiveSelection',
        widget.enableInteractiveSelection,
      );
      check('TextFormField.cursorWidth', widget.cursorWidth, 2.0);
      check('TextFormField.cursorHeight', widget.cursorHeight);
      check('TextFormField.cursorRadius', widget.cursorRadius);
      check('TextFormField.showCursor', widget.showCursor);
    case RefreshIndicator():
      check('RefreshIndicator.displacement', widget.displacement, 40.0);
      check('RefreshIndicator.color', widget.color);
      check('RefreshIndicator.backgroundColor', widget.backgroundColor);
      check('RefreshIndicator.strokeWidth', widget.strokeWidth, 2.5);
    case MaterialApp():
      check('MaterialApp.title', widget.title);
      check('MaterialApp.onGenerateTitle', widget.onGenerateTitle);
      check('MaterialApp.color', widget.color);
      check('MaterialApp.scaffoldMessengerKey', widget.scaffoldMessengerKey);
      check(
        'MaterialApp.debugShowCheckedModeBanner',
        widget.debugShowCheckedModeBanner,
        true,
      );
    case AppBar():
      check('AppBar.scrolledUnderElevation', widget.scrolledUnderElevation);
      check('AppBar.shadowColor', widget.shadowColor);
      check('AppBar.surfaceTintColor', widget.surfaceTintColor);
      check('AppBar.iconTheme', widget.iconTheme);
      check('AppBar.titleSpacing', widget.titleSpacing);
      check('AppBar.leadingWidth', widget.leadingWidth);
      check('AppBar.titleTextStyle', widget.titleTextStyle);
    case Drawer():
      check('Drawer.width', widget.width);
      check('Drawer.elevation', widget.elevation);
      check('Drawer.shape', widget.shape);
      check('Drawer.shadowColor', widget.shadowColor);
      check('Drawer.surfaceTintColor', widget.surfaceTintColor);
      check('Drawer.clipBehavior', widget.clipBehavior);
    case PageView():
      check('PageView.pageSnapping', widget.pageSnapping, true);
      check('PageView.padEnds', widget.padEnds, true);
    case PopupMenuButton():
      check('PopupMenuButton.elevation', widget.elevation);
      check('PopupMenuButton.shadowColor', widget.shadowColor);
      check('PopupMenuButton.surfaceTintColor', widget.surfaceTintColor);
      check('PopupMenuButton.menuPadding', widget.menuPadding);
      check('PopupMenuButton.splashRadius', widget.splashRadius);
      check('PopupMenuButton.shape', widget.shape);
      check('PopupMenuButton.color', widget.color);
      check('PopupMenuButton.enableFeedback', widget.enableFeedback);
      check('PopupMenuButton.constraints', widget.constraints);
      check('PopupMenuButton.position', widget.position);
      check('PopupMenuButton.clipBehavior', widget.clipBehavior, Clip.none);
      check('PopupMenuButton.useRootNavigator', widget.useRootNavigator, false);
    case DropdownButton():
      check('DropdownButton.elevation', widget.elevation, 8);
      check('DropdownButton.style', widget.style);
      check('DropdownButton.underline', widget.underline);
      check('DropdownButton.icon', widget.icon);
      check('DropdownButton.isDense', widget.isDense, false);
      check('DropdownButton.dropdownColor', widget.dropdownColor);
      check('DropdownButton.borderRadius', widget.borderRadius);
      check('DropdownButton.padding', widget.padding);
    case BottomNavigationBar():
      check('BottomNavigationBar.elevation', widget.elevation);
      check('BottomNavigationBar.type', widget.type);
      check('BottomNavigationBar.backgroundColor', widget.backgroundColor);
      check('BottomNavigationBar.selectedItemColor', widget.selectedItemColor);
      check(
        'BottomNavigationBar.unselectedItemColor',
        widget.unselectedItemColor,
      );
      check(
        'BottomNavigationBar.showSelectedLabels',
        widget.showSelectedLabels,
      );
      check(
        'BottomNavigationBar.showUnselectedLabels',
        widget.showUnselectedLabels,
      );
    case AlertDialog():
      check('AlertDialog.titlePadding', widget.titlePadding);
      check('AlertDialog.titleTextStyle', widget.titleTextStyle);
      check('AlertDialog.contentPadding', widget.contentPadding);
      check('AlertDialog.contentTextStyle', widget.contentTextStyle);
      check('AlertDialog.actionsPadding', widget.actionsPadding);
      check('AlertDialog.actionsAlignment', widget.actionsAlignment);
      check('AlertDialog.backgroundColor', widget.backgroundColor);
      check('AlertDialog.elevation', widget.elevation);
      check('AlertDialog.insetPadding', widget.insetPadding);
      check('AlertDialog.shape', widget.shape);
      check('AlertDialog.scrollable', widget.scrollable, false);
    case SimpleDialog():
      check('SimpleDialog.backgroundColor', widget.backgroundColor);
      check('SimpleDialog.elevation', widget.elevation);
      check('SimpleDialog.shape', widget.shape);
  }
  return true;
}
