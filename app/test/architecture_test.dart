import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The rules CLAUDE.md used to state in prose, as checks that fail the build.
/// Each test names the rule it holds. Change the rule here, not in a document.
final Directory _root = Directory.current.parent;

String _rel(FileSystemEntity e) => e.path.substring(_root.path.length + 1);

bool _skipped(String path) =>
    path.startsWith('.') ||
    path.contains('/.dart_tool/') ||
    path.contains('/build/') ||
    path.contains('/Pods/') ||
    path.contains('/ephemeral/');

Iterable<File> _files(String top, bool Function(String path) keep) sync* {
  final dir = Directory('${_root.path}/$top');
  if (!dir.existsSync()) return;
  for (final e in dir.listSync(recursive: true, followLinks: false)) {
    if (e is! File) continue;
    final path = _rel(e);
    if (!_skipped(path) && keep(path)) yield e;
  }
}

/// Every `lib/` source the app ships.
Iterable<File> _libSources() sync* {
  for (final top in ['app/lib', 'features', 'packages/shared']) {
    yield* _files(top, (p) => p.endsWith('.dart') && p.contains('/lib/'));
  }
}

Iterable<File> _pubspecs() sync* {
  for (final top in ['app', 'features', 'packages', 'packages_native']) {
    yield* _files(top, (p) => p.endsWith('/pubspec.yaml'));
  }
}

/// The package names under `dependencies:` (not dev or override), by the
/// `name:` keys at two-space indent.
Set<String> _dependencies(File pubspec, {bool dev = false}) {
  final names = <String>{};
  var inSection = false;
  for (final line in pubspec.readAsLinesSync()) {
    if (line.isNotEmpty && !line.startsWith(' ') && !line.startsWith('#')) {
      inSection =
          line.startsWith('dependencies:') ||
          dev && line.startsWith('dev_dependencies:');
      continue;
    }
    final m = RegExp('^  ([a-z0-9_]+):').firstMatch(line);
    if (inSection && m != null) names.add(m.group(1)!);
  }
  return names;
}

void main() {
  test('the sources were found', () {
    expect(_libSources().length, greaterThan(500));
    expect(_pubspecs().length, greaterThan(50));
  });

  test('screens use shadcn_flutter, never Material (§5, App shell)', () {
    final found = [
      for (final f in _libSources())
        if (f.readAsStringSync().contains('package:flutter/material.dart'))
          _rel(f),
    ];
    expect(found, isEmpty);
  });

  test('no spinner: waits use SteadyLoading (docs/ux_practices.md)', () {
    final found = [
      for (final f in _libSources())
        if (f.readAsStringSync().contains('CircularProgressIndicator')) _rel(f),
    ];
    expect(found, isEmpty);
  });

  test('no bloc and no get_it anywhere (§4, §9)', () {
    final found = <String>[];
    for (final p in _pubspecs()) {
      final used = _dependencies(
        p,
        dev: true,
      ).intersection({'bloc', 'flutter_bloc', 'get_it'});
      if (used.isNotEmpty) found.add('${_rel(p)}: $used');
    }
    expect(found, isEmpty);
  });

  test('constructors use `const Name(`, not `const new(` (§5)', () {
    final found = [
      for (final f in _libSources())
        if (f.readAsStringSync().contains('const new(')) _rel(f),
    ];
    expect(found, isEmpty);
  });

  test('a feature package may depend only on what FFCA allows (§2, §3)', () {
    // domain: no feature layer. data: its own domain and other domains.
    // presentation: its own domain and other features' domains, never a
    // `_data` or another `_presentation`.
    final found = <String>[];
    for (final p in _pubspecs()) {
      final path = _rel(p);
      if (!path.startsWith('features/')) continue;
      final name = path.split('/')[2];
      final feature = path.split('/')[1];
      final layer = RegExp(r'_(domain|data|presentation)$').firstMatch(name);
      if (layer == null) continue;
      for (final dep in _dependencies(p)) {
        final depLayer = RegExp(r'_(domain|data|presentation)$')
            .firstMatch(dep)
            ?.group(1);
        if (depLayer == null) continue;
        // Packages under packages/shared share these suffixes.
        final isFeature = Directory('${_root.path}/features')
            .listSync()
            .whereType<Directory>()
            .any((d) => Directory('${d.path}/$dep').existsSync());
        if (!isFeature) continue;
        final own = dep.startsWith('${feature}_');
        final ok = switch (layer.group(1)) {
          'domain' => depLayer == 'domain' && !own,
          'data' => depLayer == 'domain',
          _ => depLayer == 'domain',
        };
        if (!ok) found.add('$path -> $dep');
      }
    }
    expect(found, isEmpty);
  });

  test('generated files are committed next to their sources (§9)', () {
    final part = RegExp(
      r"^part '([^']+\.(?:g|freezed)\.dart)';",
      multiLine: true,
    );
    final found = <String>[];
    for (final f in _libSources()) {
      for (final m in part.allMatches(f.readAsStringSync())) {
        if (!File('${f.parent.path}/${m.group(1)}').existsSync()) {
          found.add('${_rel(f)} -> ${m.group(1)}');
        }
      }
    }
    expect(found, isEmpty);
  });
}
