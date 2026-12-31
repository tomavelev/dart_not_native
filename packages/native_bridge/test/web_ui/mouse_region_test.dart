@TestOn('browser')
library;

import 'package:dart_not_native/web_ui/web_renderer.dart';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'support/dom.dart';

void main() {
  test(
    'mouse events, coordinates and cursor follow a patched region',
    () async {
      final root = mountRoot();
      addTearDown(() => root.remove());
      final renderer = WebUIRenderer(root: root, animations: false);
      final events = <String>[];
      var active = true;
      final app = d.hostApp(
        d.StatefulBuilder(
          builder: (_, setState) => d.MouseRegion(
            cursor: active ? d.SystemMouseCursors.click : d.MouseCursor.defer,
            onEnter: (_) => events.add('enter'),
            onHover: active
                ? (event) {
                    events.add('hover');
                    expect(event.localPosition, const d.Offset(12, 14));
                  }
                : null,
            onExit: (_) => events.add('exit'),
            child: const d.Text('Here'),
          ),
        ),
      )..mount(renderer);
      addTearDown(app.unmount);
      await settle(0);
      final region =
          root.querySelector('[data-type="Box"]')! as web.HTMLElement;
      expect(region.style.cursor, 'pointer');
      final bounds = region.getBoundingClientRect();
      void send(String type, {String kind = 'mouse', int buttons = 0}) {
        region.dispatchEvent(
          web.PointerEvent(
            type,
            web.PointerEventInit(
              pointerType: kind,
              buttons: buttons,
              clientX: bounds.left.toInt() + 12,
              clientY: bounds.top.toInt() + 14,
            ),
          ),
        );
      }

      send('pointerenter', kind: 'touch');
      send('pointerenter');
      send('pointermove', buttons: 1);
      send('pointermove');
      active = false;
      app.render();
      await settle(0);
      expect(root.querySelector('[data-type="Box"]'), region);
      expect(region.style.cursor, isEmpty);
      send('pointermove');
      send('pointerleave');
      expect(events, ['enter', 'hover', 'exit']);
    },
  );
}
