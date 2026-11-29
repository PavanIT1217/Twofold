import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/templates.dart';
import '../app_scope.dart';
import '../items/item_tile.dart';
import '../theme.dart';
import '../widgets/ios_primitives.dart';
import 'vault_tab.dart';

/// One category's items, or every item grouped by category when
/// [category] is null.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, this.category});

  final Category? category;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _add(BuildContext context) async {
    final category = widget.category;
    if (category == null) return addItem(context);
    final matching = templates.where((t) => t.category == category).toList();
    if (matching.length == 1) {
      return addItem(context, type: matching.first.type);
    }
    final chosen = await pickTemplate(context, initialCategory: category);
    if (chosen != null && context.mounted) {
      await addItem(context, type: chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = AppScope.of(context).vault!;
    final tf = context.tf;
    final category = widget.category;
    final q = _query.trim().toLowerCase();
    final items =
        vault.items
            .where((i) => category == null || i.template.category == category)
            .where((i) => q.isEmpty || i.searchText.contains(q))
            .toList()
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
    final groups = <Category, List<VaultItem>>{};
    for (final i in items) {
      (groups[i.template.category] ??= []).add(i);
    }

    return TfPage(
      title: category?.label ?? 'All items',
      previousPageTitle: vault.roster.vaultName,
      actions: [
        if (vault.myRole.canEdit)
          TfNavButton(
            icon: CupertinoIcons.add,
            label: 'Add',
            prominent: true,
            onPressed: () => _add(context),
          ),
      ],
      slivers: [
        SliverResponsive(
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: CupertinoSearchTextField(
                  controller: _search,
                  placeholder: category == null
                      ? 'Search all items'
                      : 'Search ${category.label.toLowerCase()}',
                  backgroundColor: tf.inkPrimary.withValues(
                    alpha: context.isDark ? 0.12 : 0.06,
                  ),
                  style: context.type.body,
                  onChanged: (v) => setState(() => _query = v),
                  onSuffixTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _search.clear();
                      _query = '';
                    });
                  },
                ),
              ),
              if (items.isEmpty)
                EmptyState(
                  icon: q.isEmpty
                      ? (category == null
                            ? CupertinoIcons.tray
                            : CupertinoIcons.square_stack_3d_up)
                      : CupertinoIcons.search,
                  title: q.isEmpty ? 'Nothing here yet' : 'Nothing matches.',
                )
              else if (category != null)
                TfSection(
                  topGap: 16,
                  footer:
                      '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                  children: [
                    for (final item in items)
                      ItemTile(
                        item: item,
                        showType:
                            templates
                                .where((t) => t.category == category)
                                .length >
                            1,
                      ),
                  ],
                )
              else
                for (final e in groups.entries)
                  TfSection(
                    header: e.key.label,
                    children: [
                      for (final item in e.value) ItemTile(item: item),
                    ],
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
