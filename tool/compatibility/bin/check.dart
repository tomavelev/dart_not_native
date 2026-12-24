import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:path/path.dart' as p;

/// Read the diagnostic calls themselves so debug and migration checks agree.
class _Options extends RecursiveAstVisitor<void> {
  final defaults = <String, String>{};
  @override
  void visitMethodInvocation(MethodInvocation node) {
    final args = node.argumentList.arguments;
    if (node.methodName.name == 'check' &&
        args.length >= 2 &&
        args.first is SimpleStringLiteral) {
      final key = (args.first as SimpleStringLiteral).value;
      defaults[key] = args.length == 3 ? args.last.toSource() : 'null';
    }
    super.visitMethodInvocation(node);
  }
}

typedef Finding = Map<String, Object>;

class _Calls extends RecursiveAstVisitor<void> {
  _Calls(this.unit, this.api, this.options, this.findings);
  final ResolvedUnitResult unit;
  final LibraryElement api;
  final _Options options;
  final List<Finding> findings;

  void report(AstNode node, String kind, String name) {
    final location = unit.lineInfo.getLocation(node.offset);
    findings.add({
      'file': unit.path,
      'line': location.lineNumber,
      'column': location.columnNumber,
      'kind': kind,
      'name': name,
    });
  }

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = Uri.tryParse(node.uri.stringValue ?? '');
    if (uri != null && uri.scheme == 'package' && uri.pathSegments.isNotEmpty) {
      final package = uri.pathSegments.first;
      if (const {
        'flutter_bloc',
        'go_router',
        'camera',
        'google_maps_flutter',
        'webview_flutter',
        'flutter_riverpod',
        'provider',
        'flutter_svg',
      }.contains(package)) {
        report(node, 'review_dependency', package);
      }
    }
    if (node.uri.stringValue?.startsWith('package:flutter/') == true &&
        node.libraryImport?.importedLibrary == null) {
      report(node, 'unresolved_import', node.uri.stringValue!);
    }
    super.visitImportDirective(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    final ctor = node.constructorName.element;
    if (ctor == null) return;
    final type = ctor.enclosingElement;
    final origin = type.library.uri.toString();
    if (!origin.startsWith('package:flutter/') &&
        origin != 'dart:ui' &&
        origin != 'package:dart_not_native/widgets.dart')
      return;
    final name = type.name!;
    final bridge = api.exportNamespace.get2(name);
    if (bridge is! InterfaceElement) {
      report(node.constructorName, 'missing_type', name);
      return;
    }
    final target = bridge.constructors
        .where((c) => c.name == ctor.name)
        .firstOrNull;
    if (target == null) {
      report(
        node.constructorName,
        'missing_constructor',
        ctor.name == 'new' ? name : '$name.${ctor.name}',
      );
      return;
    }
    final supported = target.formalParameters
        .where((p) => p.isNamed)
        .map((p) => p.name)
        .toSet();
    for (final arg
        in node.argumentList.arguments.whereType<NamedExpression>()) {
      final property = arg.name.label.name;
      final key = '$name.$property';
      final fallback = options.defaults[key];
      if (!supported.contains(property)) {
        report(arg, 'missing_property', key);
      } else if (fallback != null && arg.expression.toSource() != fallback) {
        report(arg, 'ignored_property', key);
      }
    }
  }
}

Future<List<Finding>> scan(String input, String bridge) async {
  final path = p.normalize(p.absolute(input));
  final target = Directory(p.join(path, 'lib')).existsSync()
      ? p.join(path, 'lib')
      : path;
  final files = File(target).existsSync()
      ? [target]
      : Directory(target)
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()
            .where(
              (f) =>
                  f.path.endsWith('.dart') &&
                  !p.split(f.path).contains('.dart_tool'),
            )
            .map((f) => f.path)
            .toList();
  files.sort();
  if (files.isEmpty) throw ArgumentError('No Dart sources found in $target');
  final library = AnalysisContextCollection(includedPaths: [bridge]);
  final project = AnalysisContextCollection(includedPaths: [target]);
  try {
    final api = await library
        .contextFor(bridge)
        .currentSession
        .getResolvedLibrary(bridge);
    if (api is! ResolvedLibraryResult)
      throw StateError('Cannot resolve $bridge');
    final options = _Options();
    api.units
        .singleWhere((u) => p.basename(u.path) == 'diagnostics.dart')
        .unit
        .accept(options);
    if (options.defaults.isEmpty)
      throw StateError('Missing widget diagnostic definitions');
    final findings = <Finding>[];
    for (final file in files) {
      final unit = await project
          .contextFor(file)
          .currentSession
          .getResolvedUnit(file);
      if (unit is! ResolvedUnitResult) throw StateError('Cannot resolve $file');
      unit.unit.accept(_Calls(unit, api.element, options, findings));
    }
    return findings;
  } finally {
    await project.dispose();
    await library.dispose();
  }
}

Future<void> main(List<String> args) async {
  final paths = args.where((a) => !a.startsWith('--')).toList();
  if (paths.length != 1 ||
      args.any(
        (a) => a.startsWith('--') && !const {'--json', '--strict'}.contains(a),
      )) {
    stderr.writeln(
      'Usage: dart run bin/check.dart [--json] [--strict] <app or Dart file>',
    );
    exitCode = 64;
    return;
  }
  final bridge = Platform.script
      .resolve('../../../packages/native_bridge/lib/widgets.dart')
      .toFilePath();
  final findings = await scan(paths.single, bridge);
  if (args.contains('--json')) {
    stdout.writeln(jsonEncode(findings));
  } else {
    for (final f in findings) {
      stdout.writeln(
        "${f['file']}:${f['line']}:${f['column']}  ${f['kind']}  ${f['name']}",
      );
    }
    stdout.writeln('${findings.length} migration findings');
  }
  if (args.contains('--strict') && findings.isNotEmpty) exitCode = 1;
}
