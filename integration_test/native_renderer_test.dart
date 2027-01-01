/// The native renderers, on the device, drawing the whole protocol.
///
/// Everything else about the Kotlin and Swift renderers is checked by reading
/// their source (`renderer_coverage_test.dart` matches their dispatch against
/// [nodeTypes]) or by compiling them. Neither notices a renderer that compiles,
/// dispatches on every type, and then throws when it is handed one - which is
/// exactly what a wrong `LayoutParams` or an un-themed context does.
///
/// A native render answers with what it could not draw, so this asks for one of
/// everything and expects silence.
///
///   flutter test integration_test/native_renderer_test.dart -d <android|ios>
library;

import 'dart:io';

import 'package:dart_not_native/core.dart';
import 'package:dart_not_native/flutter_slot.dart';
import 'package:dart_not_native/platforms/android_renderer.dart';
import 'package:dart_not_native/platforms/ios_renderer.dart';
import 'package:flutter/material.dart' show Directionality, TextDirection, Text, ColoredBox, Color, Center;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/example_apps.dart';

/// One of every node type the protocol defines, in a place it belongs.
///
/// Two trees rather than one: `NavigationStack` is a screen's root on iOS, not
/// something to nest inside a Column, and the natives are entitled to expect
/// that.
class _EveryNodeApp extends NativeUIApp {
  _EveryNodeApp(this.tree);

  final WidgetNode Function() tree;

  @override
  WidgetNode build() => tree();
}

WidgetNode _screenTree() => UIBuilder.overlay(
      child: UIBuilder.scaffold(
        appBar: UIBuilder.appBar(title: 'Every node'),
        body: UIBuilder.column(
          crossAxisAlignment: 'stretch',
          children: [
            UIBuilder.padding(
              all: 8,
              child: UIBuilder.row(
                spacing: 8,
                children: [
                  UIBuilder.expanded(child: UIBuilder.text('Row text')),
                  UIBuilder.iconButton(
                    icon: 'add',
                    eventId: 'icon',
                    tooltip: 'Add',
                  ),
                  iOSUIBuilder.spacer(),
                ],
              ),
            ),
            UIBuilder.center(child: DSText.h2('Heading')),
            // Padding that differs per edge: one number would not say which
            // edges the app meant.
            UIBuilder.padding(
              left: 32,
              top: 4,
              right: 0,
              bottom: 16,
              child: UIBuilder.text('Unevenly padded'),
            ),
            UIBuilder.wrap(
              spacing: 4,
              children: [
                DSBadge.solid(label: 'Badge'),
                DSBadge.dot(),
                DSLoading.spinner(),
                DSLoading.progressLinear(value: 0.4),
              ],
            ),
            DSDivider.horizontal(),
            DSAlert.info(message: 'Alert', title: 'Info', dismissible: true),
            DSCard.elevated(
              title: 'Card',
              content: UIBuilder.text('Card body'),
            ),
            UIBuilder.image(
              src: 'https://example.invalid/image.png',
              alt: 'An image',
              width: 48,
              height: 48,
            ),
            UIBuilder.button(label: 'Button', eventId: 'button'),
            AndroidUIBuilder.materialButton(
              label: 'Material',
              eventId: 'material',
            ),
            UIBuilder.textField(
              hint: 'Hint',
              eventId: 'field',
              label: 'Label',
            ),
            DSCheckbox.input(eventId: 'check', checked: true, label: 'Check'),
            DSRadio.input(eventId: 'radio', value: 'a', label: 'Radio'),
            DSToggle.input(eventId: 'toggle', enabled: true, label: 'Toggle'),
            UIBuilder.slider(
              eventId: 'slider',
              value: 3,
              min: 0,
              max: 10,
              divisions: 10,
            ),
            AndroidUIBuilder.listView(
              children: [
                AndroidUIBuilder.listItem(text: 'Item', subtitle: 'Subtitle'),
              ],
            ),
            UIBuilder.animatedOpacity(
              opacity: 0.5,
              child: UIBuilder.text('Half faded'),
            ),
            UIBuilder.animatedContainer(
              width: 160,
              height: 48,
              color: '#2196f3',
              child: UIBuilder.text('Animated box'),
            ),
            UIBuilder.tabs(
              eventId: 'tabs',
              tabs: const ['One', 'Two', 'Three'],
              selectedIndex: 1,
            ),
            UIBuilder.grid(
              crossAxisCount: 3,
              spacing: 4,
              runSpacing: 4,
              childAspectRatio: 1.5,
              children: [
                for (var i = 0; i < 5; i++)
                  DSCard.filled(content: UIBuilder.text('Cell $i')),
              ],
            ),
            // Runs with styles of their own, one of which can be tapped: a
            // label that listens for the touch, on both natives.
            UIBuilder.text(
              'Read the terms first',
              spans: const [
                {'text': 'Read the '},
                {
                  'text': 'terms',
                  'decoration': 'underline',
                  'eventId': 'terms_link',
                },
                {'text': ' first', 'italic': true},
              ],
            ),
            UIBuilder.swipeActions(
              child: AndroidUIBuilder.listItem(text: 'Swipe me'),
              actions: [
                (label: 'Delete', color: '#f44336', onPressed: () {}),
              ],
            ),
            UIBuilder.lazyList(
              id: 'lazy',
              itemCount: 200,
              itemExtent: 48,
              itemBuilder: (index) =>
                  AndroidUIBuilder.listItem(text: 'Row $index'),
            ),
            // A list whose rows are not all the same height, which is a
            // different placement path in both natives.
            UIBuilder.lazyList(
              id: 'varied',
              itemCount: 50,
              itemExtentBuilder: (index) => index % 5 == 0 ? 72 : 40,
              itemBuilder: (index) =>
                  AndroidUIBuilder.listItem(text: 'Varied $index'),
              // Room inside the scroller and pull-to-refresh: on Android the
              // second puts the list in a frame of its own.
              padding: const [16, 24, 16, 40],
              onRefresh: () {},
            ),
            UIBuilder.webView(url: 'about:blank', height: 80),
            // No CameraPreview here on purpose: it would put a permission
            // dialog in front of an automated run, and a lane that needs
            // someone to tap Allow is not a lane. Its paths are checked in
            // camera_test.dart and by hand on a device.
            UIBuilder.map(
              latitude: 51.5007,
              longitude: -0.1246,
              zoom: 13,
              height: 120,
              markers: const [
                (latitude: 51.5007, longitude: -0.1246, label: 'Big Ben'),
              ],
            ),
            UIBuilder.sizedBox(height: 8),
          ],
        ),
        floatingActionButton:
            UIBuilder.floatingActionButton(tooltip: 'Add', eventId: 'fab'),
      ),
      overlays: [
        UIBuilder.dialog(
          title: 'Dialog',
          content: [UIBuilder.text('Body')],
          actions: [UIBuilder.button(label: 'OK', eventId: 'ok')],
          dismissEventId: 'dialog_dismiss',
        ),
        UIBuilder.bottomSheet(
          title: 'Sheet',
          content: [UIBuilder.text('Sheet body')],
          dismissEventId: 'sheet_dismiss',
        ),
        UIBuilder.snackbar(message: 'Snackbar', id: 'snack'),
      ],
    );

/// The iOS-flavoured half of the vocabulary, in its own screen.
WidgetNode _navigationTree() => iOSUIBuilder.navigationStack(
      content: iOSUIBuilder.vStack(
        spacing: 8,
        children: [
          iOSUIBuilder.navigationBar(title: 'Navigation'),
          iOSUIBuilder.hStack(
            children: [
              UIBuilder.text('Left'),
              iOSUIBuilder.spacer(),
              UIBuilder.text('Right'),
            ],
          ),
          iOSUIBuilder.list(
            children: [
              iOSUIBuilder.listRow(text: 'Row', subtitle: 'Subtitle'),
            ],
          ),
          iOSUIBuilder.button(label: 'Button', eventId: 'ios_button'),
        ],
      ),
    );

/// The twelve node types the widget layer is built on - boxes, layers, a
/// scroller, an icon, a canvas, the choosers and the bars - which the two
/// trees above were written before.
///
/// The pickers are overlays, and a platform shows one modal picker at a time,
/// so each gets a tree of its own ([_pickerTree]).
WidgetNode _freeFormTree() => UIBuilder.scaffold(
      bodyScrolls: false,
      appBar: UIBuilder.appBar(title: 'Free form'),
      body: UIBuilder.scroll(
        id: 'free_form_scroll',
        padding: const [16, 16, 16, 16],
        child: UIBuilder.column(
          crossAxisAlignment: 'start',
          children: [
            UIBuilder.box(
              padding: const [12, 8, 12, 8],
              color: '#e3f2fd',
              borderRadius: 8,
              child: UIBuilder.text('A box'),
            ),
            // A box with a height and nothing to say how wide it is, around
            // layers one of which expands: the case that came out with no
            // size at all on iOS.
            UIBuilder.box(
              height: 96,
              child: UIBuilder.stack(
                id: 'layers',
                children: [
                  UIBuilder.box(expand: 'both', color: '#fff3e0'),
                  UIBuilder.positioned(
                    left: 12,
                    top: 12,
                    child: UIBuilder.text('Underneath'),
                  ),
                  UIBuilder.positioned(
                    right: 12,
                    bottom: 12,
                    child: UIBuilder.icon(codepoint: 0xe047, size: 24),
                  ),
                ],
              ),
            ),
            UIBuilder.canvas(
              width: 72,
              height: 40,
              semanticLabel: 'Three bars',
              paints: const [
                {'color': '#1976d2'},
                // A gradient, which each native draws its own way - on iOS
                // through a clip.
                {
                  'color': '#1976d2',
                  'gradient': {
                    'type': 'linear',
                    'from': [0, 0],
                    'to': [72, 0],
                    'colors': ['#1976d2', '#f57c00'],
                  },
                },
                {
                  'color': '#1976d2',
                  'style': 'stroke',
                  'strokeWidth': 3,
                  'gradient': {
                    'type': 'radial',
                    'center': [36, 20],
                    'radius': 20,
                    'colors': ['#ffffff', '#1976d2'],
                  },
                },
              ],
              commands: const [
                ['rect', 0, 0, 72, 4, 1],
                ['circle', 36, 20, 12, 2],
                ['rect', 0, 27, 20, 13, 0],
                ['rect', 26, 13, 20, 27, 0],
                ['rect', 52, 0, 20, 40, 0],
              ],
            ),
            UIBuilder.dropdown(
              id: 'fruit',
              items: const ['Apple', 'Banana', 'Cherry'],
              selectedIndex: 0,
              label: 'Fruit',
              onChanged: (_) {},
            ),
            // No Flutter widget is registered under this id, so each renderer
            // draws the hole and what it has to put in it.
            UIBuilder.flutterSlot(
              slotId: 'nothing_registered',
              height: 50,
              fallback: UIBuilder.text('Where a Flutter widget would be'),
            ),
          ],
        ),
      ),
      bottomBar: UIBuilder.bottomBar(
        child: UIBuilder.bottomNavigation(
          id: 'pages',
          selectedIndex: 0,
          onChanged: (_) {},
          items: const [
            (label: 'Home', icon: 0xe318, selectedIcon: null),
            (label: 'Settings', icon: 0xe57f, selectedIcon: null),
          ],
        ),
      ),
    );

/// A rail with something above its destinations and something below, and an
/// extended one beside it: both natives draw these with views of their own,
/// which the rest of this file never reaches.
WidgetNode _railTree() => UIBuilder.scaffold(
      body: UIBuilder.row(
        children: [
          for (final extended in [false, true])
            UIBuilder.bottomNavigation(
              id: extended ? 'wide_rail' : 'rail',
              rail: true,
              extended: extended,
              selectedIndex: 0,
              onChanged: (_) {},
              leading: UIBuilder.text('Above'),
              trailing: UIBuilder.text('Below'),
              items: const [
                (label: 'Home', icon: 0xe318, selectedIcon: null),
                (label: 'Settings', icon: 0xe57f, selectedIcon: null),
              ],
            ),
        ],
      ),
    );

/// A screen with one picker open over it.
WidgetNode _pickerTree(WidgetNode picker) => UIBuilder.overlay(
      child: UIBuilder.scaffold(
        appBar: UIBuilder.appBar(title: 'Choosing'),
        body: UIBuilder.text('Under a picker'),
      ),
      overlays: [picker],
    );

WidgetNode _datePickerTree() => _pickerTree(
      UIBuilder.datePicker(
        id: 'date',
        initial: '2026-10-09',
        first: '2026-01-01',
        last: '2027-12-31',
        title: 'Pick a date',
        onPicked: (_) {},
        onDismiss: () {},
      ),
    );

WidgetNode _timePickerTree() => _pickerTree(
      UIBuilder.timePicker(
        id: 'time',
        hour: 9,
        minute: 30,
        title: 'Pick a time',
        onPicked: (_, _) {},
        onDismiss: () {},
      ),
    );

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final native = Platform.isAndroid || Platform.isIOS;
  late NativeUIRenderer renderer;
  Future<bool> available(NativeUIRenderer platform) async =>
      platform is AndroidNativeRenderer
          ? platform.isAvailable()
          : (platform as iOSNativeRenderer).isAvailable();

  /// Mounts [app], gives the platform a moment to answer, and returns what it
  /// said it could not draw.
  Future<List<RenderError>> drawErrors(NativeUIApp app) async {
    final errors = <RenderError>[];
    final subscription = app.renderErrors.listen(errors.add);
    app.mount(renderer);
    // The render crosses a platform channel; the answer comes back after it.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await subscription.cancel();
    app.unmount();
    return errors;
  }

  String describe(List<RenderError> errors) =>
      errors.map((e) => '${e.kind.name}: ${e.message}').join('\n');

  setUpAll(() async {
    if (!native) return;
    final NativeUIRenderer platform = Platform.isAndroid
        ? AndroidNativeRenderer()
        : iOSNativeRenderer();
    // Not a skip: on a phone the plugin is expected to be there, and its
    // absence is the failure this lane exists to catch.
    expect(
      await available(platform),
      isTrue,
      reason: 'the native renderer plugin did not register',
    );
    renderer = platform;
  });

  testWidgets('lays a Flutter widget over a slot\'s hole', (tester) async {
    // The layer the app runs under, which paints each registered slot's
    // widget where the platform says its hole is.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: FlutterSlotLayer(),
      ),
    );
    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        appBar: UIBuilder.appBar(title: 'A slot'),
        body: UIBuilder.column(
          children: [
            UIBuilder.text('Above the slot'),
            flutterSlotNode(
              slotId: 'lane_slot',
              height: 60,
              builder: (_) => const ColoredBox(
                color: Color(0xFF4CAF50),
                child: Center(child: Text('Drawn by Flutter')),
              ),
              fallback: UIBuilder.text('Not drawn by Flutter'),
            ),
          ],
        ),
      ),
    );
    final errors = <RenderError>[];
    final subscription = app.renderErrors.listen(errors.add);
    app.mount(renderer);
    FlutterSlotRect? rect;
    for (var i = 0; i < 40 && rect == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      rect = FlutterSlots.instance.rectOf('lane_slot');
    }
    await tester.pump();
    await subscription.cancel();
    expect(errors, isEmpty, reason: describe(errors));
    expect(rect, isNotNull, reason: 'the renderer never said where the hole is');
    expect(rect!.height, closeTo(60, 1));
    expect(rect.y, greaterThan(0));
    expect(find.text('Drawn by Flutter'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(ColoredBox).first).dy,
      closeTo(rect.y, 1),
    );
    app.unmount();
  }, skip: !native);

  Future<FlutterSlotRect> slotRect(WidgetTester tester, String id) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final rect = FlutterSlots.instance.rectOf(id);
      if (rect != null) return rect;
    }
    fail('The renderer did not report the position of $id');
  }

  testWidgets('a stretched row gives its nested scaffold the body height', (
    tester,
  ) async {
    // Use the slot as a ruler. A short page must still place its bottom bar
    // at the bottom of the viewport, even with no other tall child in the row.
    const id = 'nested_footer';
    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        bodyScrolls: false,
        body: UIBuilder.row(
          crossAxisAlignment: 'stretch',
          children: [
            UIBuilder.expanded(
              child: UIBuilder.scaffold(
                bodyScrolls: false,
                body: UIBuilder.column(
                  children: [UIBuilder.text('Short page')],
                ),
                bottomBar: UIBuilder.bottomBar(
                  child: flutterSlotNode(
                    slotId: id,
                    height: 40,
                    builder: (_) => const Text('Footer'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    app.mount(renderer);
    addTearDown(app.unmount);
    final rect = await slotRect(tester, id);
    final view = tester.view;
    final bottom =
        (view.physicalSize.height - view.viewPadding.bottom) /
        view.devicePixelRatio;
    expect(rect.y + rect.height, closeTo(bottom, 1));
  }, skip: !Platform.isIOS);

  testWidgets('an empty spacer cannot narrow a stretched iOS list', (
    tester,
  ) async {
    // A dismissed notice leaves a SizedBox.shrink in the scrolling column.
    // Its zero width must not constrain the viewport or the other rows.
    const id = 'list_width';
    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        bodyScrolls: false,
        body: UIBuilder.column(
          children: [
            UIBuilder.expanded(
              child: UIBuilder.scroll(
                padding: const [16, 0, 16, 0],
                child: UIBuilder.column(
                  crossAxisAlignment: 'stretch',
                  children: [
                    UIBuilder.sizedBox(width: 0, height: 0),
                    flutterSlotNode(
                      slotId: id,
                      height: 40,
                      builder: (_) => const Text('Row'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    app.mount(renderer);
    addTearDown(app.unmount);
    final rect = await slotRect(tester, id);
    final view = tester.view;
    final width = view.physicalSize.width / view.devicePixelRatio;
    expect(rect.x, closeTo(16, 1));
    expect(rect.width, closeTo(width - 32, 1));
  }, skip: !Platform.isIOS);

  testWidgets('a spacer in a stretched iOS panel respects its width cap', (
    tester,
  ) async {
    const id = 'panel_spacer';
    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        body: UIBuilder.center(
          child: UIBuilder.box(
            maxWidth: 180,
            child: UIBuilder.column(
              crossAxisAlignment: 'stretch',
              children: [
                UIBuilder.sizedBox(width: 0, height: 0),
                flutterSlotNode(
                  slotId: id,
                  height: 8,
                  builder: (_) => const Text(''),
                ),
                UIBuilder.row(
                  children: [
                    UIBuilder.sizedBox(width: 24),
                    flutterSlotNode(
                      slotId: 'after_gap',
                      height: 8,
                      builder: (_) => const Text(''),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    app.mount(renderer);
    addTearDown(app.unmount);
    final panel = await slotRect(tester, id);
    expect(panel.width, closeTo(180, 1));
    // The horizontal spacer still occupies its requested width.
    final afterGap = await slotRect(tester, 'after_gap');
    expect(afterGap.x - panel.x, closeTo(24, 1));
  }, skip: !Platform.isIOS);

  testWidgets('centered iOS grids fill their panel up to its width limit', (
    tester,
  ) async {
    WidgetNode panel(String id, double cap) => UIBuilder.center(
      child: UIBuilder.box(
        maxWidth: cap,
        child: UIBuilder.column(
          children: [
            UIBuilder.padding(
              top: 4,
              child: UIBuilder.grid(
                crossAxisCount: 2,
                children: [UIBuilder.text('1'), UIBuilder.text('2')],
              ),
            ),
            flutterSlotNode(
              slotId: id,
              height: 8,
              builder: (_) => const Text(''),
            ),
          ],
        ),
      ),
    );
    final view = tester.view;
    final width = view.physicalSize.width / view.devicePixelRatio;
    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        body: UIBuilder.column(
          crossAxisAlignment: 'stretch',
          children: [
            panel('grid_narrow', 180),
            panel('grid_wide', width * 2),
          ],
        ),
      ),
    );
    app.mount(renderer);
    addTearDown(app.unmount);
    final narrow = await slotRect(tester, 'grid_narrow');
    final wide = await slotRect(tester, 'grid_wide');
    expect(narrow.width, closeTo(180, 1));
    expect(narrow.x, closeTo((width - 180) / 2, 1));
    expect(wide.width, closeTo(width, 1));
    // Four points of padding, a row of two square cells and the marker.
    expect(wide.y - narrow.y, closeTo(4 + width / 2 + 8, 1));
  }, skip: !Platform.isIOS);

  testWidgets('a centered iOS panel respects a newly applied width cap', (
    tester,
  ) async {
    // Change the Box in place so the same Center has to start limiting it.
    var capped = false;
    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        body: UIBuilder.column(
          children: [
            UIBuilder.box(
              width: 180,
              child: UIBuilder.center(
                child: UIBuilder.box(
                  width: capped ? null : 48,
                  maxWidth: capped ? 320 : null,
                  child: UIBuilder.column(
                    crossAxisAlignment: 'stretch',
                    children: [
                      UIBuilder.text(
                        'A long heading that needs more than one line',
                      ),
                      flutterSlotNode(
                        slotId: capped ? 'new_panel' : 'old_panel',
                        height: 8,
                        builder: (_) => const Text(''),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    app.mount(renderer);
    addTearDown(app.unmount);
    expect((await slotRect(tester, 'old_panel')).width, closeTo(48, 1));
    app.setState(() => capped = true);
    expect((await slotRect(tester, 'new_panel')).width, closeTo(180, 1));
  }, skip: !Platform.isIOS);

  testWidgets('centered text wraps within a narrow panel', (tester) async {
    // The distance between each pair of slots is the height UIKit gave the
    // intervening content. Test a label both directly and inside a column.
    WidgetNode marker(String id) => flutterSlotNode(
      slotId: id,
      width: 8,
      height: 8,
      builder: (_) => const Text(''),
    );
    WidgetNode label() => UIBuilder.text(
      'One two three four five six',
      fontSize: 20,
      textAlign: 'center',
    );
    WidgetNode panel(WidgetNode child) =>
        UIBuilder.box(width: 120, child: UIBuilder.center(child: child));

    final app = _EveryNodeApp(
      () => UIBuilder.scaffold(
        body: UIBuilder.column(
          mainAxisSize: 'min',
          children: [
            marker('above_label'),
            panel(label()),
            marker('below_label'),
            panel(UIBuilder.column(mainAxisSize: 'min', children: [label()])),
            marker('below_column'),
            panel(
              UIBuilder.column(
                children: [
                  UIBuilder.text('Short title', fontSize: 20),
                  UIBuilder.sizedBox(width: 24, height: 24),
                ],
              ),
            ),
            marker('below_title'),
          ],
        ),
      ),
    );
    app.mount(renderer);
    addTearDown(app.unmount);
    final top = await slotRect(tester, 'above_label');
    final middle = await slotRect(tester, 'below_label');
    final bottom = await slotRect(tester, 'below_column');
    final end = await slotRect(tester, 'below_title');
    expect(middle.y - top.y - top.height, greaterThan(40));
    expect(bottom.y - middle.y - middle.height, greaterThan(40));
    expect(end.y - bottom.y - bottom.height - 24, lessThan(40));
  }, skip: !Platform.isIOS);

  testWidgets('draws one of every node type', (tester) async {
    final errors = await drawErrors(_EveryNodeApp(_screenTree));

    expect(errors, isEmpty, reason: describe(errors));
  }, skip: !native);

  testWidgets('draws the navigation vocabulary too', (tester) async {
    final errors = await drawErrors(_EveryNodeApp(_navigationTree));

    expect(errors, isEmpty, reason: describe(errors));
  }, skip: !native);

  testWidgets('draws a rail with a leading, a trailing and extended', (
    tester,
  ) async {
    final errors = await drawErrors(_EveryNodeApp(_railTree));

    expect(errors, isEmpty, reason: describe(errors));
  }, skip: !native);

  testWidgets('draws the free-form vocabulary too', (tester) async {
    final errors = await drawErrors(_EveryNodeApp(_freeFormTree));

    expect(errors, isEmpty, reason: describe(errors));
  }, skip: !native);

  testWidgets('opens a date picker', (tester) async {
    final errors = await drawErrors(_EveryNodeApp(_datePickerTree));

    expect(errors, isEmpty, reason: describe(errors));
  }, skip: !native);

  testWidgets('opens a time picker', (tester) async {
    final errors = await drawErrors(_EveryNodeApp(_timePickerTree));

    expect(errors, isEmpty, reason: describe(errors));
  }, skip: !native);

  group('every example app', () {
    for (final entry in exampleApps.entries) {
      testWidgets('${entry.key} draws natively', (tester) async {
        final errors = await drawErrors(entry.value());

        expect(errors, isEmpty, reason: describe(errors));
      }, skip: !native);
    }
  });
}
