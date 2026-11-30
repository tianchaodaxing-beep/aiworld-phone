import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'feature_guards.dart';

/// Indexes the actual construction sites of named classes and call/tear-off
/// sites of top-level functions. Unresolved names are treated conservatively:
/// all same-named references must be guarded, including ambiguous ones.
class FeatureUseIndex {
  FeatureUseIndex(
    Map<String, CompilationUnit> units, {
    required this.closedDirectories,
    required this.workshopRequiresMarket,
  }) {
    for (final MapEntry(key: path, value: unit) in units.entries) {
      _files[unit] = path;
      final partOf = unit.directives.whereType<PartOfDirective>().firstOrNull?.uri?.stringValue;
      _libraries[unit] = partOf == null ? path : Uri(path: path).resolve(partOf).path;
      for (final declaration in unit.declarations) {
        final name = _ownerName(declaration);
        if (name != null) _declare(name);
        if (declaration case TopLevelVariableDeclaration(variables: VariableDeclarationList(:final variables))) {
          for (final variable in variables) {
            _declare(variable.name.lexeme);
          }
        }
        if (declaration case ClassDeclaration(body: BlockClassBody(:final members))) {
          final statics = _staticMembers.putIfAbsent(name!, () => {});
          for (final method in members.whereType<MethodDeclaration>().where((method) => method.isStatic)) {
            statics.add(method.name.lexeme);
            _declare('$name.${method.name.lexeme}');
          }
        }
      }
    }
    final visitor = _References(_names, _references, _staticMembers);
    for (final unit in units.values) {
      unit.accept(visitor);
    }
  }

  final Map<String, String> closedDirectories;
  final bool workshopRequiresMarket;
  final _files = <AstNode, String>{};
  final _libraries = <AstNode, String>{};
  final _names = <String>{};
  final _staticMembers = <String, Set<String>>{};
  final _ambiguousNames = <String>{};
  final _references = <String, List<AstNode>>{};

  void _declare(String name) {
    if (!_names.add(name)) _ambiguousNames.add(name);
  }

  bool isGuarded(AstNode node, String gate) {
    final proof = _proof(node, gate, <AstNode>{});
    return proof.safe && proof.hasGate;
  }

  ({bool safe, bool hasGate}) _proof(AstNode node, String gate, Set<AstNode> visited) {
    if (insideFeatureGate(node, gate, workshopRequiresMarket: workshopRequiresMarket)) {
      return (safe: true, hasGate: true);
    }
    for (var owner = node.parent; owner != null; owner = owner.parent) {
      final name = _ownerName(owner);
      if (name == null) continue;
      final metadata = owner is VariableDeclaration ? owner.parent?.parent : owner;
      if (name == 'main' || (metadata is AnnotatedNode && metadata.metadata.any((a) => a.name.name == 'pragma'))) {
        return (safe: false, hasGate: false);
      }
      // Each reachable owner is checked once per proof. Revisiting it adds
      // neither an unguarded entry nor evidence of a gate.
      if (!visited.add(owner)) return (safe: true, hasGate: false);
      final references = _references[name] ?? const <AstNode>[];
      final uses = name.split('.').any((part) => part.startsWith('_'))
          ? references.where((use) => _libraries[use.root] == _libraries[owner!.root])
          : references;
      final callSites = uses.where((use) => !_isUnrelatedStaticCall(use, name));
      if (callSites.isEmpty) {
        final file = _files[owner.root];
        final inClosedDirectory =
            file != null &&
            (gate != 'workshop' || workshopRequiresMarket) &&
            closedDirectories.entries.any((entry) => entry.value == gate && file.startsWith(entry.key));
        return (safe: inClosedDirectory, hasGate: inClosedDirectory);
      }
      var hasGate = false;
      for (final use in callSites) {
        final proof = _proof(use, gate, visited);
        if (!proof.safe) return proof;
        hasGate = hasGate || proof.hasGate;
      }
      return (safe: true, hasGate: hasGate);
    }
    return (safe: false, hasGate: false);
  }

  bool _isUnrelatedStaticCall(AstNode use, String name) {
    if (_ambiguousNames.contains(name)) return false;
    final member = switch (use.parent) {
      MethodInvocation(:final target, :final methodName) when target == use => methodName.name,
      PrefixedIdentifier(:final prefix, :final identifier) when prefix == use => identifier.name,
      _ => null,
    };
    return _staticMembers[name]?.contains(member) ?? false;
  }
}

String? _ownerName(AstNode declaration) => switch (declaration) {
  ClassDeclaration(:final namePart) => namePart.typeName.lexeme,
  FunctionDeclaration(:final name, parent: CompilationUnit()) => name.lexeme,
  VariableDeclaration(:final name, parent: VariableDeclarationList(parent: TopLevelVariableDeclaration())) =>
    name.lexeme,
  MethodDeclaration(isStatic: true, :final name, parent: BlockClassBody(parent: ClassDeclaration(:final namePart))) =>
    '${namePart.typeName.lexeme}.${name.lexeme}',
  _ => null,
};

class _References extends RecursiveAstVisitor<void> {
  _References(this.names, this.references, this.staticMembers);
  final Set<String> names;
  final Map<String, List<AstNode>> references;
  final Map<String, Set<String>> staticMembers;

  void _add(String name, AstNode use) {
    if (names.contains(name)) references.putIfAbsent(name, () => []).add(use);
  }

  @override
  void visitComment(Comment node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    // An unnamed constructor's returnType is an Identifier in the declaration AST.
    if (node.inDeclarationContext() || node.parent is Combinator || node.parent is ConstructorDeclaration) return;
    _add(node.name, node);
    final target = switch (node.parent) {
      MethodInvocation(:final target, :final methodName) when methodName == node => target,
      PrefixedIdentifier(:final prefix, :final identifier) when identifier == node => prefix,
      PropertyAccess(:final target, :final propertyName) when propertyName == node => target,
      _ => null,
    };
    final enclosing = node.thisOrAncestorOfType<ClassDeclaration>()?.namePart.typeName.lexeme;
    final owner = target?.toSource().split('.').last ?? enclosing;
    if (staticMembers[owner]?.contains(node.name) ?? false) _add('$owner.${node.name}', node);
  }

  @override
  void visitNamedType(NamedType node) {
    // Type annotations do not instantiate a class. Subclassing, aliases and
    // constructor names can grant access to its implementation.
    if (node.parent
        case ConstructorName() ||
            ConstructorReference() ||
            ExtendsClause() ||
            WithClause() ||
            ImplementsClause() ||
            GenericTypeAlias() ||
            ClassTypeAlias() ||
            Annotation()) {
      _add(node.name.lexeme, node);
    }
    super.visitNamedType(node);
  }
}
