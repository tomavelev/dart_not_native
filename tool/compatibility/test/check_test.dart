import 'dart:convert';
import 'dart:io';

import '../bin/check.dart' show scan;

Future<void> main() async {
  final app = Directory.systemTemp.createTempSync('dnn-check-');
  try {
    Directory('${app.path}/.dart_tool').createSync();
    Directory('${app.path}/lib').createSync();
    File('${app.path}/.dart_tool/package_config.json').writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          {
            'name': 'flutter',
            'rootUri': '../',
            'packageUri': 'lib/',
            'languageVersion': '3.10',
          },
        ],
      }),
    );
    File('${app.path}/lib/material.dart').writeAsStringSync("""
class TextField {const TextField({bool autocorrect=true, bool enableSuggestions=true, double cursorWidth=2.0, bool? unknown});}
class AbsentWidget {const AbsentWidget();}
class Text {const Text.special();}
""");
    final sample = File('${app.path}/app.dart')
      ..writeAsStringSync("""
import 'package:flutter/material.dart' as f;
import 'package:provider/provider.dart';
class TextField {TextField({bool? unknown});}
void main() {
  const f.TextField(autocorrect: false, enableSuggestions: false, cursorWidth: 4, unknown: true);
  const f.TextField(autocorrect: true, cursorWidth: 2.0);
  TextField(unknown: false);
  const f.AbsentWidget();
  const f.Text.special();
  // f.AbsentWidget()
}
""");
    final bridge = Platform.script
        .resolve('../../../packages/native_bridge/lib/widgets.dart')
        .toFilePath();
    final findings = await scan(sample.path, bridge);
    final actual = findings
        .map((f) => "${f['line']} ${f['kind']} ${f['name']}")
        .join('\n');
    if (actual !=
        """2 review_dependency provider
5 ignored_property TextField.cursorWidth
5 missing_property TextField.unknown
8 missing_type AbsentWidget
9 missing_constructor Text.special""")
      throw StateError(actual);
    stdout.writeln('Compatibility fixture passed');
  } finally {
    app.deleteSync(recursive: true);
  }
}
