import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Registers the read-only check that domain imports respect layer boundaries.
void main() {
  test('domain and transitive local dependencies contain no UI, storage or platform imports', () {
    final lib = Directory('lib').absolute;
    final roots = lib
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) =>
              f.path.replaceAll('\\', '/').contains('/domain/') &&
              f.path.endsWith('.dart'),
        );
    final visited = <String>{};
    final imports = RegExp(r'''(?:import|export|part)\s+['"]([^'"]+)['"]''');

    /// Checks imports in [file] and follows local dependencies. Visits each
    /// path only once, so shared imports and cycles do not repeat the scan.
    void inspect(File file) {
      if (!visited.add(file.absolute.path)) return;
      final source = file.readAsStringSync().replaceAll(
        RegExp(r'//[^\n]*'),
        '',
      );
      for (final match in imports.allMatches(source)) {
        final uri = match.group(1)!;
        expect(uri, isNot(startsWith('dart:ui')), reason: file.path);
        expect(uri, isNot(startsWith('dart:io')), reason: file.path);
        expect(
          uri,
          isNot(
            matches(
              // The IANA database package is infrastructure; domain owns DST policy.
              r'^package:(flutter|material_ui|cupertino_ui|hive|drift|sqlite3|path_provider|device_info|package_info|timezone)',
            ),
          ),
          reason: file.path,
        );
        if (uri.startsWith('package:zamaan/')) {
          expect(uri, isNot(contains('/data/')), reason: file.path);
          expect(uri, isNot(contains('/presentation/')), reason: file.path);
          inspect(
            File('${lib.path}/${uri.substring('package:zamaan/'.length)}'),
          );
        } else if (!uri.contains(':')) {
          inspect(File.fromUri(file.uri.resolve(uri)));
        }
      }
    }

    for (final file in roots) {
      inspect(file);
    }
  });
}
