import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'store.dart';

/// Mannequin is laid out on a 200 x 400 grid, then scaled to [height].
const _baseW = 200.0;
const _baseH = 400.0;

/// Where each category's photo sits on the body, in base units.
const zones = <Category, Rect>{
  Category.hats: Rect.fromLTWH(60, -8, 80, 62),
  Category.tops: Rect.fromLTWH(40, 66, 120, 132),
  Category.outerwear: Rect.fromLTWH(22, 62, 156, 156),
  Category.dresses: Rect.fromLTWH(34, 66, 132, 236),
  Category.bottoms: Rect.fromLTWH(52, 178, 96, 170),
  Category.shoes: Rect.fromLTWH(48, 330, 104, 56),
  Category.accessories: Rect.fromLTWH(140, 196, 56, 56),
};

/// Back-to-front draw order.
const _layerOrder = [
  Category.bottoms,
  Category.shoes,
  Category.dresses,
  Category.tops,
  Category.outerwear,
  Category.hats,
  Category.accessories,
];

class Mannequin extends StatelessWidget {
  const Mannequin({
    super.key,
    required this.height,
    required this.worn,
    this.highlight,
    this.onZoneTap,
  });

  final double height;
  final Map<Category, ClothingItem?> worn;
  final Category? highlight;
  final ValueChanged<Category>? onZoneTap;

  /// Picks the smallest zone under the tap. Tapping the same spot again moves
  /// on to the next larger zone there (Top -> Outerwear -> Dress).
  void _handleTap(Offset local, double s) {
    final p = local / s;
    final hits = zones.entries.where((e) => e.value.contains(p)).toList()
      ..sort((a, b) => (a.value.width * a.value.height).compareTo(b.value.width * b.value.height));
    if (hits.isEmpty) return;
    final i = hits.indexWhere((e) => e.key == highlight);
    onZoneTap!(hits[(i + 1) % hits.length].key);
  }

  @override
  Widget build(BuildContext context) {
    final store = WardrobeScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final body = dark ? const Color(0xFF5A4E46) : const Color(0xFFE6D6C8);
    final shade = dark ? const Color(0xFF4A3F38) : const Color(0xFFD6C2B1);
    final s = height / _baseH;

    Widget part(Rect r, Color color, {double radius = 0, double rotate = 0, BorderRadius? br}) {
      Widget box = Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: br ?? BorderRadius.circular(radius * s),
        ),
      );
      if (rotate != 0) box = Transform.rotate(angle: rotate, child: box);
      return Positioned(left: r.left * s, top: r.top * s, width: r.width * s, height: r.height * s, child: box);
    }

    const deg = 3.14159265 / 180;
    final stack = Stack(
      clipBehavior: Clip.none,
      children: [
        // Body
        part(const Rect.fromLTWH(32, 78, 22, 132), body, radius: 11, rotate: 8 * deg),
        part(const Rect.fromLTWH(146, 78, 22, 132), body, radius: 11, rotate: -8 * deg),
        part(const Rect.fromLTWH(64, 186, 34, 160), shade, radius: 14),
        part(const Rect.fromLTWH(102, 186, 34, 160), shade, radius: 14),
        part(const Rect.fromLTWH(56, 340, 42, 18), body, radius: 9),
        part(const Rect.fromLTWH(102, 340, 42, 18), body, radius: 9),
        part(const Rect.fromLTWH(58, 72, 84, 124), body,
            br: BorderRadius.vertical(top: Radius.circular(24 * s), bottom: Radius.circular(12 * s))),
        part(const Rect.fromLTWH(91, 56, 18, 20), shade),
        part(const Rect.fromLTWH(74, 8, 52, 56), body, radius: 26),

        // Clothing
        for (final c in _layerOrder)
          if (worn[c] != null)
            Positioned.fromRect(
              rect: Rect.fromLTWH(zones[c]!.left * s, zones[c]!.top * s, zones[c]!.width * s, zones[c]!.height * s),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10 * s),
                child: Image(image: store.imageFor(worn[c]!), fit: BoxFit.contain, gaplessPlayback: true),
              ),
            ),

        // Selected zone outline
        if (highlight != null && onZoneTap != null)
          Positioned.fromRect(
            rect: Rect.fromLTWH(zones[highlight]!.left * s, zones[highlight]!.top * s,
                zones[highlight]!.width * s, zones[highlight]!.height * s),
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.primary.withValues(alpha: 0.8), width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      label: 'Outfit model',
      child: SizedBox(
        width: _baseW * s,
        height: height,
        child: onZoneTap == null
            ? stack
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _handleTap(d.localPosition, s),
                child: stack,
              ),
      ),
    );
  }
}

/// Horizontal row of category chips, with optional item counts.
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelect,
    this.counts,
    this.allowAll = false,
  });

  /// `null` means "All" when [allowAll] is true.
  final Category? selected;
  final ValueChanged<Category?> onSelect;
  final Map<Category, int>? counts;
  final bool allowAll;

  @override
  Widget build(BuildContext context) {
    String label(Category c) {
      final n = counts?[c];
      return n == null || n == 0 ? c.label : '${c.label} $n';
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          if (allowAll)
            ChoiceChip(label: const Text('All'), selected: selected == null, onSelected: (_) => onSelect(null)),
          for (final c in Category.values)
            ChoiceChip(label: Text(label(c)), selected: selected == c, onSelected: (_) => onSelect(c)),
        ],
      ),
    );
  }
}

/// A clothing photo, cropped to fill its box.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto(this.item, {super.key, this.fit = BoxFit.cover});
  final ClothingItem item;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image(
        image: WardrobeScope.of(context).imageFor(item),
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined)),
      );
}
