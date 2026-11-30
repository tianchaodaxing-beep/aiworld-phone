import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';

/// Returns true only when reaching [node] requires the feature to be enabled.
bool insideFeatureGate(AstNode node, String gate, {required bool workshopRequiresMarket}) {
  bool impliesGate(Expression expression, bool outcome, String gate) =>
      _impliesGate(expression, outcome, gate, workshopRequiresMarket);
  var child = node;
  for (var parent = node.parent; parent != null; child = parent, parent = parent.parent) {
    final branch = switch (parent) {
      IfStatement(:final expression, :final thenStatement, :final elseStatement) => (
        expression,
        child == thenStatement,
        child == elseStatement,
      ),
      IfElement(:final expression, :final thenElement, :final elseElement) => (
        expression,
        child == thenElement,
        child == elseElement,
      ),
      ConditionalExpression(:final condition, :final thenExpression, :final elseExpression) => (
        condition,
        child == thenExpression,
        child == elseExpression,
      ),
      _ => null,
    };
    if (branch case (final condition, final yes, final no)) {
      if ((yes && impliesGate(condition, true, gate)) || (no && impliesGate(condition, false, gate))) return true;
    }
    if (parent is BinaryExpression && child == parent.rightOperand) {
      if (parent.operator.lexeme == '&&' && impliesGate(parent.leftOperand, true, gate)) return true;
      if (parent.operator.lexeme == '||' && impliesGate(parent.leftOperand, false, gate)) return true;
    }
    final statements = switch (parent) {
      Block(:final statements) || SwitchMember(:final statements) => statements,
      _ => null,
    };
    if (statements != null && child is Statement) {
      for (final statement in statements) {
        if (statement == child) break;
        if (statement is IfStatement &&
            _exits(statement.thenStatement) &&
            impliesGate(statement.expression, false, gate)) {
          return true;
        }
      }
    }
  }
  return false;
}

bool _exits(Statement statement) => switch (statement) {
  ReturnStatement() || ContinueStatement() || BreakStatement() => true,
  Block(:final statements) => statements.isNotEmpty && _exits(statements.last),
  _ => false,
};

bool _isProductFeature(Element? element, String member) =>
    element is ExecutableElement &&
    element.isStatic &&
    element.name == member &&
    element.enclosingElement is ClassElement &&
    element.enclosingElement?.name == 'ProductFeatures' &&
    element.library.uri == Uri.parse('package:dsh_app/state/product_features.dart');

bool workshopUsesMarketGate(CompilationUnit unit) {
  final features = unit.declarations
      .whereType<ClassDeclaration>()
      .where((node) => node.namePart.typeName.lexeme == 'ProductFeatures')
      .single;
  final workshop = (features.body as BlockClassBody).members
      .whereType<MethodDeclaration>()
      .where((node) => node.isStatic && node.name.lexeme == 'workshop')
      .single;
  return switch (workshop.body) {
    ExpressionFunctionBody(
      expression: BinaryExpression(
        operator: var and,
        leftOperand: SimpleIdentifier(element: final market),
        rightOperand: BinaryExpression(
          operator: var notEqual,
          leftOperand: SimpleIdentifier(name: 'origin'),
          rightOperand: NullLiteral(),
        ),
      ),
    ) =>
      and.lexeme == '&&' && notEqual.lexeme == '!=' && _isProductFeature(market, 'pluginMarket'),
    _ => false,
  };
}

bool _impliesGate(Expression expression, bool outcome, String gate, bool workshopRequiresMarket) {
  switch (expression) {
    case ParenthesizedExpression(:final expression):
      return _impliesGate(expression, outcome, gate, workshopRequiresMarket);
    case PrefixExpression(:final operator, :final operand) when operator.lexeme == '!':
      return _impliesGate(operand, !outcome, gate, workshopRequiresMarket);
    case BinaryExpression(:final operator, :final leftOperand, :final rightOperand):
      if (operator.lexeme == '&&' || operator.lexeme == '||') {
        final left = _impliesGate(leftOperand, outcome, gate, workshopRequiresMarket);
        final right = _impliesGate(rightOperand, outcome, gate, workshopRequiresMarket);
        return (operator.lexeme == '&&') == outcome ? left || right : left && right;
      }
    case PrefixedIdentifier(:final identifier):
      return outcome && gate != 'workshop' && _isProductFeature(identifier.element, gate);
    case MethodInvocation(:final methodName):
      return outcome &&
          gate == 'workshop' &&
          workshopRequiresMarket &&
          _isProductFeature(methodName.element, 'workshop');
    case PropertyAccess(:final propertyName):
      return outcome && gate != 'workshop' && _isProductFeature(propertyName.element, gate);
  }
  return false;
}
