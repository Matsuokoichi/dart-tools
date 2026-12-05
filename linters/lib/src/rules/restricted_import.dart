import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import 'restricted_import_options.dart';

class RestrictedImportRule extends AnalysisRule {
  static const code = LintCode(
    'restricted_import',
    'This file cannot be imported from here.',
  );

  RestrictedImportRule()
    : super(
        name: 'restricted_import',
        description:
            'Restricts imports between configured files or directories.',
      );

  final _options = RestrictedImportOptions();

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final root = context.package?.root;
    if (root == null) return;

    final restrictions = _options.forPackage(root);
    if (restrictions.isEmpty) return;

    registry.addImportDirective(this, _Visitor(this, context, restrictions));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final RestrictedImportRule rule;
  final RuleContext context;
  final List<ImportRestriction> restrictions;

  _Visitor(this.rule, this.context, this.restrictions);

  @override
  void visitImportDirective(ImportDirective node) {
    final file = context.currentUnit?.file;
    final import = node.libraryImport;
    if (file == null || import == null) return;

    final paths = file.provider.pathContext;
    final sourcePath = paths.normalize(file.path);
    final applicable = restrictions
        .where((restriction) => restriction.appliesTo(paths, sourcePath))
        .toList();
    if (applicable.isEmpty) return;

    void check(StringLiteral literal, String? targetPath) {
      if (targetPath == null) return;
      final normalizedTarget = paths.normalize(targetPath);
      if (applicable.any(
        (restriction) => restriction.blocks(paths, normalizedTarget),
      )) {
        rule.reportAtNode(literal);
      }
    }

    final selected = import.uri;
    final primary = node.uri.stringValue;
    if (selected is DirectiveUriWithSource &&
        selected.relativeUriString == primary) {
      check(node.uri, selected.source.fullName);
    } else if (node.configurations.isNotEmpty && primary != null) {
      // The import element's URI points to the selected conditional branch.
      final uri = Uri.tryParse(primary);
      final library = context.libraryElement;
      if (uri != null && library != null) {
        final absoluteUri = import.libraryFragment.source.uri.resolveUri(uri);
        check(node.uri, library.session.uriConverter.uriToPath(absoluteUri));
      }
    }

    for (final configuration in node.configurations) {
      final uri = configuration.resolvedUri;
      if (uri is DirectiveUriWithSource) {
        check(configuration.uri, uri.source.fullName);
      }
    }
  }
}
