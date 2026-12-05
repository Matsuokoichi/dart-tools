import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/rules/restricted_import.dart';

final plugin = AnalyzerPlugin();

class AnalyzerPlugin extends Plugin {
  @override
  String get name => 'linters';

  @override
  void register(PluginRegistry registry) {
    registry.registerLintRule(RestrictedImportRule());
  }
}
