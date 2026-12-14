import 'dart:math';

enum Category {
  hats('Hats', 'Hat'),
  tops('Tops', 'Top'),
  outerwear('Outerwear', 'Outerwear'),
  dresses('Dresses', 'Dress'),
  bottoms('Bottoms', 'Bottoms'),
  shoes('Shoes', 'Shoes'),
  accessories('Accessories', 'Accessory');

  const Category(this.label, this.singular);
  final String label;
  final String singular;

  static Category? fromLabel(String label) {
    for (final c in values) {
      if (c.label == label) return c;
    }
    return null;
  }
}

class ClothingItem {
  ClothingItem({
    required this.id,
    required this.photo,
    required this.category,
    required this.name,
    required this.createdAt,
  });

  final String id;

  /// A file name inside the app's photo folder, or a `data:` URI on web.
  final String photo;
  final Category category;
  final String name;
  final int createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'photo': photo,
        'category': category.label,
        'name': name,
        'createdAt': createdAt,
      };

  static ClothingItem? fromJson(Map<String, dynamic> j) {
    final category = Category.fromLabel(j['category'] as String? ?? '');
    if (category == null) return null;
    return ClothingItem(
      id: j['id'] as String,
      photo: j['photo'] as String,
      category: category,
      name: j['name'] as String? ?? category.singular,
      createdAt: j['createdAt'] as int? ?? 0,
    );
  }
}

/// One item per category: what the model is wearing.
typedef OutfitSlots = Map<Category, String>;

class Outfit {
  Outfit({
    required this.id,
    required this.name,
    required this.slots,
    required this.createdAt,
  });

  final String id;
  final String name;
  final OutfitSlots slots;
  final int createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slots': {for (final e in slots.entries) e.key.label: e.value},
        'createdAt': createdAt,
      };

  static Outfit fromJson(Map<String, dynamic> j) {
    final raw = (j['slots'] as Map?) ?? {};
    final slots = <Category, String>{};
    raw.forEach((k, v) {
      final c = Category.fromLabel(k as String);
      if (c != null && v is String) slots[c] = v;
    });
    return Outfit(
      id: j['id'] as String,
      name: j['name'] as String? ?? 'Outfit',
      slots: slots,
      createdAt: j['createdAt'] as int? ?? 0,
    );
  }

  Outfit copyWith({OutfitSlots? slots}) =>
      Outfit(id: id, name: name, slots: slots ?? this.slots, createdAt: createdAt);
}

final _rand = Random();

String makeId() =>
    '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${_rand.nextInt(1 << 30).toRadixString(36)}';
