import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/templates.dart';
import '../app_scope.dart';
import '../items/item_tile.dart';
import '../theme.dart';
import '../widgets/ios_primitives.dart';
import 'vault_tab.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.category});

  final Category category;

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

  Future<void> _addInCategory(BuildContext context) async {
    final matching = templates
        .where((t) => t.category == widget.category)
        .toList();
    if (matching.length == 1) {
      await addItem(context, type: matching.first.type);
    } else {
      final chosen = await pickTemplate(
        context,
        initialCategory: widget.category,
      );
      if (chosen != null && context.mounted) {
        await addItem(context, type: chosen);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = AppScope.of(context).vault!;
    final canEdit = vault.myRole.canEdit;
    final tf = context.tf;
    final all =
        vault.items
            .where((i) => i.template.category == widget.category)
            .toList()
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
    final q = _query.trim().toLowerCase();
    final items = q.isEmpty
        ? all
        : all.where((i) => i.searchText.contains(q)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CategoryBadge(category: widget.category, size: 30, iconSize: 15),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                widget.category.label,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (canEdit)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: HeaderPillButton(
                icon: Icons.add_rounded,
                label: 'Add',
                onPressed: () => _addInCategory(context),
              ),
            ),
        ],
      ),
      body: ResponsiveBody(
        child: all.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CategoryBadge(
                        category: widget.category,
                        size: 56,
                        iconSize: 26,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Nothing in ${widget.category.label} yet',
                        style: displaySerif(context, size: 22),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Keep these details safe and ready whenever your family needs them.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: tf.inkSecondary, fontSize: 14),
                      ),
                      if (canEdit) ...[
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => _addInCategory(context),
                          icon: const Icon(Icons.add_rounded),
                          label: Text('Add to ${widget.category.label}'),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  if (all.length > 3) ...[
                    SearchBar(
                      controller: _search,
                      hintText: 'Filter ${widget.category.label.toLowerCase()}',
                      leading: Icon(
                        CupertinoIcons.search,
                        size: 18,
                        color: tf.inkSecondary,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                      trailing: [
                        if (_query.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'Nothing matches.',
                          style: TextStyle(color: tf.inkSecondary),
                        ),
                      ),
                    )
                  else
                    InsetGroup(
                      dividerIndent: 68,
                      children: [
                        for (final item in items)
                          ItemTile(item: item, grouped: true),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}
