import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showField(WidgetTester tester, d.Widget field) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: d.hostApp(field))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('unspecified widget borders inherit the Flutter input theme', (
    tester,
  ) async {
    const border = UnderlineInputBorder(borderSide: BorderSide(width: 3));
    final app = d.hostApp(
      const d.Column(
        children: [
          d.TextFormField(decoration: d.InputDecoration(labelText: 'Title')),
          d.TextField(decoration: d.InputDecoration(labelText: 'Description')),
          d.TextFormField(
            decoration: d.InputDecoration(border: d.OutlineInputBorder()),
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          inputDecorationTheme: const InputDecorationThemeData(border: border),
        ),
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    final decorators = tester
        .widgetList<InputDecorator>(find.byType(InputDecorator))
        .toList();
    for (final index in [0, 1]) {
      expect(fields[index].decoration!.border, isNull);
      expect(decorators[index].decoration.border, border);
    }
    expect(decorators.last.decoration.border, isA<OutlineInputBorder>());
  });

  testWidgets('Go sends the current value once and closes the keyboard', (
    tester,
  ) async {
    final submissions = <String>[];
    await showField(
      tester,
      d.TextField(
        textInputAction: d.TextInputAction.go,
        onSubmitted: submissions.add,
      ),
    );
    final field = find.byType(TextField);
    await tester.enterText(field, 'ABC');
    expect(tester.widget<TextField>(field).textInputAction, TextInputAction.go);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(submissions, ['ABC']);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('validation keeps the decoration error line limit', (
    tester,
  ) async {
    final key = d.GlobalKey<d.FormState>();
    await showField(
      tester,
      d.Form(
        key: key,
        child: d.TextFormField(
          decoration: const d.InputDecoration(errorMaxLines: 3),
          validator: (_) => 'First\nSecond\nThird',
        ),
      ),
    );
    expect(key.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    final decoration = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!;
    expect(decoration.errorText, 'First\nSecond\nThird');
    expect(decoration.errorMaxLines, 3);
  });

  testWidgets('an ordinary field keeps the default action and error layout', (
    tester,
  ) async {
    await showField(tester, const d.TextField());
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textInputAction, TextInputAction.done);
    expect(field.decoration!.errorMaxLines, isNull);
  });

  testWidgets('a nonpositive error line limit falls back to the default', (
    tester,
  ) async {
    await showField(
      tester,
      const d.TextField(
        decoration: d.InputDecoration(errorText: 'Required', errorMaxLines: 0),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration!.errorMaxLines, isNull);
    expect(find.text('Required'), findsOneWidget);
  });

  final mobile = TargetPlatformVariant(<TargetPlatform>{
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  testWidgets('keyboard actions use supported keys', (tester) async {
    for (final action in d.TextInputAction.values) {
      await showField(
        tester,
        d.TextField(
          textInputAction: action,
          maxLines: action == d.TextInputAction.newline ? 2 : 1,
        ),
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      final unsupported = defaultTargetPlatform == TargetPlatform.iOS
          ? ['none', 'previous']
          : ['continueAction', 'join', 'route', 'emergencyCall'];
      final expected = unsupported.contains(action.name) ? 'done' : action.name;
      expect(field.textInputAction?.name, expected, reason: action.name);
      await tester.showKeyboard(find.byType(TextField));
    }
  }, variant: mobile);

  testWidgets('Previous submits once and returns to the preceding field', (
    tester,
  ) async {
    final submissions = <String>[];
    await showField(
      tester,
      d.Column(
        children: [
          const d.TextField(),
          d.TextFormField(
            textInputAction: d.TextInputAction.previous,
            onFieldSubmitted: submissions.add,
          ),
        ],
      ),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.last, 'reverse');
    final action = defaultTargetPlatform == TargetPlatform.iOS
        ? TextInputAction.done
        : TextInputAction.previous;
    expect(tester.widget<TextField>(fields.last).textInputAction, action);
    await tester.testTextInput.receiveAction(action);
    await tester.pumpAndSettle();
    expect(submissions, ['reverse']);
    expect(tester.widget<TextField>(fields.first).focusNode!.hasFocus, isTrue);
  }, variant: mobile);
}
