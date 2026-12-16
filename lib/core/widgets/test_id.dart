import 'package:material_ui/material_ui.dart';

/// Gives a widget one id that both kinds of tests can find:
///
/// * Appium (UiAutomator2) sees it as the element's resource-id, through
///   `Semantics.identifier`.
/// * Flutter widget tests find it with `find.byKey(const ValueKey('id'))`.
///
/// Use snake_case ids such as `tx_amount` and keep them stable: renaming one
/// breaks every test that uses it.
class TestId extends StatelessWidget {
  const TestId(this.id, {super.key, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      child: KeyedSubtree(key: ValueKey(id), child: child),
    );
  }
}
