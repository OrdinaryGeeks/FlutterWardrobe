import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const _kItems = 'wardrobe.items';
const _kOutfits = 'wardrobe.outfits';
const _kSchedule = 'wardrobe.schedule';

/// All app state. Saved to shared_preferences; photos go in the app's
/// documents folder (or inline as data URIs on web).
class WardrobeStore extends ChangeNotifier {
  WardrobeStore._(this._prefs, this._photoDir);

  final SharedPreferences _prefs;
  final Directory? _photoDir;
  final Map<String, Uint8List> _decoded = {};

  List<ClothingItem> items = [];
  List<Outfit> outfits = [];

  /// Date key (YYYY-MM-DD) -> outfit id.
  Map<String, String> schedule = {};

  /// What's currently on the model in the Mirror.
  OutfitSlots mirrorSlots = {};

  static Future<WardrobeStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    Directory? dir;
    if (!kIsWeb) {
      final docs = await getApplicationDocumentsDirectory();
      dir = Directory('${docs.path}${Platform.pathSeparator}wardrobe_photos');
      await dir.create(recursive: true);
    }
    final store = WardrobeStore._(prefs, dir);
    store._read();
    return store;
  }

  void _read() {
    List<dynamic> list(String key) {
      try {
        return jsonDecode(_prefs.getString(key) ?? '[]') as List<dynamic>;
      } catch (_) {
        return [];
      }
    }

    items = list(_kItems)
        .map((j) => ClothingItem.fromJson(j as Map<String, dynamic>))
        .whereType<ClothingItem>()
        .toList();
    outfits = list(_kOutfits).map((j) => Outfit.fromJson(j as Map<String, dynamic>)).toList();
    try {
      schedule = Map<String, String>.from(jsonDecode(_prefs.getString(_kSchedule) ?? '{}') as Map);
    } catch (_) {
      schedule = {};
    }
  }

  void _save() {
    _prefs.setString(_kItems, jsonEncode(items.map((i) => i.toJson()).toList()));
    _prefs.setString(_kOutfits, jsonEncode(outfits.map((o) => o.toJson()).toList()));
    _prefs.setString(_kSchedule, jsonEncode(schedule));
    notifyListeners();
  }

  // ---- Photos ----

  ImageProvider imageFor(ClothingItem item) {
    if (item.photo.startsWith('data:')) {
      final bytes = _decoded.putIfAbsent(
          item.id, () => base64Decode(item.photo.substring(item.photo.indexOf(',') + 1)));
      return MemoryImage(bytes);
    }
    return FileImage(File('${_photoDir!.path}${Platform.pathSeparator}${item.photo}'));
  }

  // ---- Closet ----

  ClothingItem? getItem(String? id) {
    if (id == null) return null;
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  Future<void> addItem({required XFile photo, required Category category, String name = ''}) async {
    final id = makeId();
    final bytes = await photo.readAsBytes();
    final String stored;
    if (_photoDir == null) {
      stored = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    } else {
      stored = '$id.jpg';
      await File('${_photoDir.path}${Platform.pathSeparator}$stored').writeAsBytes(bytes);
    }
    items.insert(
      0,
      ClothingItem(
        id: id,
        photo: stored,
        category: category,
        name: name.trim().isEmpty ? category.singular : name.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    _save();
  }

  void removeItem(String id) {
    final item = getItem(id);
    if (item == null) return;
    if (_photoDir != null && !item.photo.startsWith('data:')) {
      final f = File('${_photoDir.path}${Platform.pathSeparator}${item.photo}');
      f.delete().catchError((_) => f);
    }
    _decoded.remove(id);
    items.removeWhere((i) => i.id == id);
    OutfitSlots strip(OutfitSlots s) => Map.of(s)..removeWhere((_, v) => v == id);
    outfits = [for (final o in outfits) o.copyWith(slots: strip(o.slots))];
    mirrorSlots = strip(mirrorSlots);
    _save();
  }

  // ---- Mirror ----

  void setMirrorSlots(OutfitSlots slots) {
    mirrorSlots = Map.of(slots);
    notifyListeners();
  }

  void toggleMirrorItem(ClothingItem item) {
    final next = Map.of(mirrorSlots);
    if (next[item.category] == item.id) {
      next.remove(item.category);
    } else {
      next[item.category] = item.id;
      // A dress replaces separates, and separates replace a dress.
      const clears = {
        Category.dresses: [Category.tops, Category.bottoms],
        Category.tops: [Category.dresses],
        Category.bottoms: [Category.dresses],
      };
      for (final c in clears[item.category] ?? const <Category>[]) {
        next.remove(c);
      }
    }
    mirrorSlots = next;
    notifyListeners();
  }

  Map<Category, ClothingItem?> wornFrom(OutfitSlots slots) =>
      {for (final c in Category.values) c: getItem(slots[c])};

  // ---- Outfits & schedule ----

  Outfit? getOutfit(String? id) {
    if (id == null) return null;
    for (final o in outfits) {
      if (o.id == id) return o;
    }
    return null;
  }

  Outfit saveOutfit(String name, OutfitSlots slots) {
    final outfit = Outfit(
      id: makeId(),
      name: name,
      slots: Map.of(slots),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    outfits.insert(0, outfit);
    _save();
    return outfit;
  }

  void removeOutfit(String id) {
    outfits.removeWhere((o) => o.id == id);
    schedule.removeWhere((_, v) => v == id);
    _save();
  }

  void scheduleOutfit(String dateKey, String outfitId) {
    schedule[dateKey] = outfitId;
    _save();
  }

  void unschedule(String dateKey) {
    schedule.remove(dateKey);
    _save();
  }
}

/// Makes the store available to the widget tree and rebuilds dependents on change.
class WardrobeScope extends InheritedNotifier<WardrobeStore> {
  const WardrobeScope({super.key, required WardrobeStore store, required super.child})
      : super(notifier: store);

  static WardrobeStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WardrobeScope>()!.notifier!;
}
