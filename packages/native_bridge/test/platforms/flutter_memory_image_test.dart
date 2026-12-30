import 'dart:convert';

import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a foreground avatar decodes its bytes locally over the initial', (
    tester,
  ) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final app = d.hostApp(
      d.CircleAvatar(
        foregroundImage: d.MemoryImage(bytes),
        child: const d.Text('A'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect((image.image as MemoryImage).bytes, bytes);
    await tester.runAsync(
      () => precacheImage(image.image, tester.element(find.byType(Image))),
    );
    await tester.pump();
    expect(tester.widget<RawImage>(find.byType(RawImage)).image?.width, 1);
  });

  testWidgets('a malformed data URI shows the image fallback', (tester) async {
    final app = d.hostApp(
      d.Image.network(
        'data:image/png;base64,!!!',
        errorBuilder: (_, _, _) => const d.Text('Unavailable'),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
    await tester.pumpAndSettle();
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
