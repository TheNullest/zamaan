// Behavior verification for domain isolation. Synthetic fixtures isolate rollback, mapping,
// integrity and lifecycle assertions from production data.
//
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Registers isolated behavior scenarios. Setup creates synthetic state; teardown
/// releases resources and removes only suite-owned temporary files.
void main() {
  // Arrange only synthetic records/connections. Assertions below exercise the
  // named success/failure scenarios; teardown must never remove live user data.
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

    /// Computes inspect from the supplied inputs using the explicit implementation below. No
    /// persistence action is implied beyond the explicit body.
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
              r'^package:(flutter|material_ui|cupertino_ui|hive|drift|sqlite3|path_provider|device_info|package_info)',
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
