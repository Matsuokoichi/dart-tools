import 'package:analyzer/file_system/memory_file_system.dart';
import 'package:linters/src/rules/restricted_import_options.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late MemoryResourceProvider provider;
  late RestrictedImportOptions options;

  setUp(() {
    provider = MemoryResourceProvider(context: p.posix);
    options = RestrictedImportOptions();
  });

  test('matches files and directory descendants with path boundaries', () {
    final root = provider.newFolder('/project');
    root.getFile('analysis_options.yaml').writeAsStringSync('''
linters:
  restricted_import:
    - from: lib/features/
      to: lib/./internal/
    - from: lib/entry.dart
      to: lib/config/private.dart
''');

    final [directory, file] = options.forPackage(root);
    expect(
      directory.appliesTo(p.posix, '/project/lib/features/page/a.dart'),
      isTrue,
    );
    expect(
      directory.appliesTo(p.posix, '/project/lib/features_other/a.dart'),
      isFalse,
    );
    expect(
      directory.blocks(p.posix, '/project/lib/internal/sub/a.dart'),
      isTrue,
    );
    expect(
      directory.blocks(p.posix, '/project/lib/internal_other/a.dart'),
      isFalse,
    );
    expect(file.appliesTo(p.posix, '/project/lib/entry.dart'), isTrue);
    expect(file.appliesTo(p.posix, '/project/lib/other.dart'), isFalse);
    expect(file.blocks(p.posix, '/project/lib/config/private.dart'), isTrue);
    expect(
      file.blocks(p.posix, '/project/lib/config/private_extra.dart'),
      isFalse,
    );
  });

  test('supports package-wide sources, exceptions, and refreshed options', () {
    final root = provider.newFolder('/project');
    final config = root.getFile('analysis_options.yaml');
    expect(options.forPackage(root), isEmpty);

    config.writeAsStringSync('''
linters:
  restricted_import:
    - from: .
      except: lib/design_system
      to: lib/design_system/tokens
''');
    final [restriction] = options.forPackage(root);
    expect(
      restriction.appliesTo(p.posix, '/project/test/app_test.dart'),
      isTrue,
    );
    expect(
      restriction.appliesTo(p.posix, '/project/lib/design_system/button.dart'),
      isFalse,
    );
    expect(options.forPackage(provider.newFolder('/other')), isEmpty);

    config.writeAsStringSync('linters: {restricted_import: []}');
    expect(options.forPackage(root), isEmpty);
  });

  test('ignores malformed entries and paths outside the package', () {
    final root = provider.newFolder('/project');
    root.getFile('analysis_options.yaml').writeAsStringSync('''
linters:
  restricted_import:
    - from: ''
      to: lib/private.dart
    - from: .
      to: ../other/lib
    - from: .
      to: /project/lib/private.dart
    - from: .
      to: lib/private.dart
      except: false
    - from: test
      to: lib/private.dart
''');

    final [restriction] = options.forPackage(root);
    expect(restriction.appliesTo(p.posix, '/project/test/a.dart'), isTrue);
  });
}
