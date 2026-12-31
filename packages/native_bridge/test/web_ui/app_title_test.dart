@TestOn('browser')
library;

import 'package:dart_not_native/web.dart';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'support/dom.dart';

class _Kit extends PlainKit {
  @override
  List<String> get stylesheets => const [];
}

void main() {
  test('the tab follows the app title and restores the page title', () async {
    final original = web.document.title;
    addTearDown(() => web.document.title = original);
    final root = mountRoot()..id = 'title-test';
    addTearDown(() => root.remove());
    final title = d.ValueNotifier('First');
    addTearDown(title.dispose);
    final app = d.hostApp(
      d.ValueListenableBuilder<String>(
        valueListenable: title,
        builder: (_, value, _) =>
            d.MaterialApp(title: value, home: const d.Text('Body')),
      ),
    );
    await runWebApp(app, kit: _Kit(), rootId: root.id);
    expect(web.document.title, 'First');
    title.value = 'Updated';
    expect(web.document.title, 'Updated');
    app.unmount();
    expect(web.document.title, original);
  });
}
