import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'add_item_screen.dart';

/// Every piece in the closet, filterable by category.
class ClosetScreen extends StatefulWidget {
  const ClosetScreen({super.key});

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> {
  Category? _filter;

  void _add() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddItemScreen()));

  Future<void> _confirmDelete(ClothingItem item) async {
    final store = WardrobeScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text('"${item.name}" will be removed from your closet and any outfits.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) store.removeItem(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = WardrobeScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final counts = <Category, int>{};
    for (final i in store.items) {
      counts[i.category] = (counts[i.category] ?? 0) + 1;
    }
    final shown = _filter == null ? store.items : store.items.where((i) => i.category == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Closet')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Add'),
      ),
      body: Column(
        children: [
          CategoryChips(
            selected: _filter,
            onSelect: (c) => setState(() => _filter = c),
            counts: counts,
            allowAll: true,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        store.items.isEmpty
                            ? 'Your closet is empty.\nTap Add to photograph your first piece.'
                            : 'No ${_filter!.label.toLowerCase()} yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 180,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final item = shown[i];
                      return Tooltip(
                        message: 'Long press to delete',
                        waitDuration: const Duration(seconds: 1),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onLongPress: () => _confirmDelete(item),
                          onSecondaryTap: () => _confirmDelete(item),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  clipBehavior: Clip.antiAlias,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: ItemPhoto(item),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(item.category.singular,
                                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
