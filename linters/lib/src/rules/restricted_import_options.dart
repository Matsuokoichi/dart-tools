import 'package:analyzer/file_system/file_system.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

class RestrictedImportOptions {
  final _cache = <File, (int, List<ImportRestriction>)>{};

  List<ImportRestriction> forPackage(Folder root) {
    final options = root.getFile('analysis_options.yaml');
    try {
      final stamp = options.modificationStamp;
      final cached = _cache[options];
      if (cached != null && cached.$1 == stamp) return cached.$2;

      final restrictions = _parse(root, options.readAsStringSync());
      _cache[options] = (stamp, restrictions);
      return restrictions;
    } on FileSystemException {
      _cache.remove(options);
      return const [];
    }
  }

  List<ImportRestriction> _parse(Folder root, String content) {
    final Object? yaml;
    try {
      yaml = loadYaml(content);
    } on YamlException {
      // The analyzer reports YAML syntax errors itself.
      return const [];
    }
    if (yaml is! YamlMap) return const [];

    final options = yaml['linters'];
    if (options is! YamlMap) return const [];
    final entries = options['restricted_import'];
    if (entries is! YamlList) return const [];

    final paths = root.provider.pathContext;
    String? packagePath(Object? value) {
      if (value is! String || value.trim().isEmpty) return null;
      // Interpret YAML paths consistently across host platforms.
      final path = value.replaceAll('/', paths.separator);
      if (paths.isAbsolute(path) || paths.isRootRelative(path)) return null;
      final absolute = root.canonicalizePath(path);
      if (!paths.equals(absolute, root.path) &&
          !paths.isWithin(root.path, absolute)) {
        return null;
      }
      return absolute;
    }

    final restrictions = <ImportRestriction>[];
    for (final entry in entries.whereType<YamlMap>()) {
      final from = packagePath(entry['from']);
      final to = packagePath(entry['to']);
      final except = packagePath(entry['except']);
      if (from != null &&
          to != null &&
          (!entry.containsKey('except') || except != null)) {
        restrictions.add(ImportRestriction(from, to, except));
      }
    }
    return restrictions;
  }
}

class ImportRestriction {
  final String from;
  final String to;
  final String? except;

  ImportRestriction(this.from, this.to, this.except);

  bool appliesTo(p.Context paths, String source) {
    final exception = except;
    return _matches(paths, from, source) &&
        (exception == null || !_matches(paths, exception, source));
  }

  bool blocks(p.Context paths, String target) => _matches(paths, to, target);

  bool _matches(p.Context paths, String selector, String file) =>
      paths.equals(selector, file) || paths.isWithin(selector, file);
}
