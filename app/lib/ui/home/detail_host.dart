import 'package:flutter/widgets.dart';

/// On iPad and wide windows the Vault tab shows items in a detail pane next
/// to the list instead of pushing them. Screens inside the list column find
/// this and set the selected item.
class DetailHost extends InheritedNotifier<ValueNotifier<String?>> {
  const DetailHost({
    super.key,
    required ValueNotifier<String?> selected,
    required super.child,
  }) : super(notifier: selected);

  /// The selected item id, or null when there is no detail pane.
  static ValueNotifier<String?>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DetailHost>()?.notifier;

  static String? watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DetailHost>()?.notifier?.value;
}
