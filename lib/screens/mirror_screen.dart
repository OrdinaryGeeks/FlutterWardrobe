import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'add_item_screen.dart';

/// Dress the model: pick a category (chip or tap the body), then tap items.
class MirrorScreen extends StatefulWidget {
  const MirrorScreen({super.key, required this.onGoToOutfits});

  final VoidCallback onGoToOutfits;

  @override
  State<MirrorScreen> createState() => _MirrorScreenState();
}

class _MirrorScreenState extends State<MirrorScreen> {
  Category _category = Category.tops;

  Future<void> _save(WardrobeStore store) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save outfit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Name this outfit'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save')),
        ],
      ),
    );
    if (name == null || !mounted) return;
    final now = DateTime.now();
    final outfit = store.saveOutfit(
      name.trim().isEmpty ? 'Outfit ${now.month}/${now.day}' : name.trim(),
      store.mirrorSlots,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('"${outfit.name}" saved.'),
      action: SnackBarAction(label: 'Schedule it', onPressed: widget.onGoToOutfits),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = WardrobeScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final worn = store.wornFrom(store.mirrorSlots);
    final wornCount = worn.values.whereType<ClothingItem>().length;
    final counts = <Category, int>{};
    for (final i in store.items) {
      counts[i.category] = (counts[i.category] ?? 0) + 1;
    }
    final options = store.items.where((i) => i.category == _category).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mirror'),
        actions: [
          if (wornCount > 0)
            TextButton(onPressed: () => store.setMirrorSlots({}), child: const Text('Clear')),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              // Stage
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: LayoutBuilder(
                    builder: (_, box) => Center(
                      child: Mannequin(
                        height: box.maxHeight.clamp(160.0, 480.0),
                        worn: worn,
                        highlight: _category,
                        onZoneTap: (c) => setState(() => _category = c),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CategoryChips(
                selected: _category,
                onSelect: (c) => setState(() => _category = c!),
                counts: counts,
              ),
              const SizedBox(height: 8),

              // Rack
              SizedBox(
                height: 100,
                child: options.isEmpty
                    ? Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const AddItemScreen())),
                          child: Text('No ${_category.label.toLowerCase()} in your closet. Add some'),
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: options.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final item = options[i];
                          final selected = store.mirrorSlots[item.category] == item.id;
                          return Semantics(
                            button: true,
                            selected: selected,
                            label: '${selected ? 'Take off' : 'Put on'} ${item.name}',
                            child: GestureDetector(
                              onTap: () => store.toggleMirrorItem(item),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 80,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: scheme.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected ? scheme.primary : scheme.outlineVariant,
                                    width: selected ? 3 : 1,
                                  ),
                                ),
                                child: ItemPhoto(item),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: wornCount > 0 ? () => _save(store) : null,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(wornCount > 0
                          ? 'Save outfit ($wornCount ${wornCount == 1 ? 'piece' : 'pieces'})'
                          : 'Tap clothes to dress the model'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
