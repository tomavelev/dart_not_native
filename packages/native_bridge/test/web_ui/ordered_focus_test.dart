@TestOn('browser')
library;

import 'package:dart_not_native/web_ui/web_renderer.dart';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import '../support/ordered_form.dart';
import 'support/dom.dart';

void main() {
  Future<void> key(String key, {bool reverse = false}) async {
    web.document.activeElement!.dispatchEvent(
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(
          key: key,
          shiftKey: reverse,
          cancelable: true,
          bubbles: true,
        ),
      ),
    );
    await settle(0);
  }

  test(
    'Tab, Shift+Tab and Enter use updated links without duplicate submits',
    () async {
      final root = mountRoot();
      addTearDown(() => root.remove());
      final renderer = WebUIRenderer(root: root, animations: false);
      final submits = <String>[];
      final app = d.hostApp(OrderedForm(onSubmit: submits.add))
        ..mount(renderer);
      addTearDown(app.unmount);
      await settle(0);
      web.HTMLElement field(int i) =>
          root.querySelectorAll('input').item(i)! as web.HTMLElement;
      final first = field(1);
      first.focus();
      await settle(0);
      await key('Tab');
      expect(web.document.activeElement, field(4));
      await key('Tab', reverse: true);
      expect(web.document.activeElement, first);
      expect(field(3).tabIndex, -1);
      expect(first.tabIndex, lessThan(field(4).tabIndex));
      expect(field(4).tabIndex, lessThan(field(0).tabIndex));
      await key('Enter');
      expect(web.document.activeElement, field(4));
      await key('Tab');
      expect(web.document.activeElement, field(0));
      await key('Enter');
      expect(web.document.activeElement, field(4));
      expect(submits, ['First', 'Last']);
      (root.querySelector('button')! as web.HTMLElement).click();
      await settle(0);
      expect(field(1), first);
      expect(field(0).tabIndex, lessThan(field(4).tabIndex));
      first.focus();
      await key('Tab');
      expect(web.document.activeElement, field(0));
    },
  );

  test('Tab and Next stay in the dialog with reused field keys', () async {
    final root = mountRoot();
    addTearDown(() => root.remove());
    late d.BuildContext page;
    final app = d.hostApp(
      d.MaterialApp(
        home: d.Builder(
          builder: (context) {
            page = context;
            // The dialog may reuse a key already on the page behind it.
            return const d.TextField(key: d.ValueKey('last'));
          },
        ),
      ),
    )..mount(WebUIRenderer(root: root, animations: false));
    addTearDown(app.unmount);
    await settle(0);
    final answer = showOrderedDialog(page);
    await settle(0);
    final surface = root.querySelector('[role="dialog"]')!;
    final first = surface.querySelectorAll('input').item(1)!;
    final last = surface.querySelector('input')!;
    final close = surface.querySelector('button')! as web.HTMLElement;
    await key('Tab');
    expect(web.document.activeElement, first);
    await key('Enter');
    expect(web.document.activeElement, last);
    await key('Tab', reverse: true);
    expect(web.document.activeElement, first);
    await key('Tab');
    expect(web.document.activeElement, last);
    await key('Tab');
    expect(web.document.activeElement, close);
    await key('Tab');
    expect(web.document.activeElement, first);
    await key('Tab', reverse: true);
    expect(web.document.activeElement, close);
    close.click();
    await answer;
  });
}
