import 'package:flutter_test/flutter_test.dart';
import 'package:wardrobe/dates.dart';
import 'package:wardrobe/models.dart';

void main() {
  test('month grid pads to whole Sunday-start weeks', () {
    final weeks = monthGrid(2026, 12); // Dec 1, 2026 is a Tuesday
    expect(weeks.first.take(2), [null, null]);
    expect(weeks.first[2], DateTime(2026, 12, 1));
    expect(weeks.every((w) => w.length == 7), isTrue);
    expect(weeks.expand((w) => w).whereType<DateTime>().length, 31);
  });

  test('date keys round-trip', () {
    expect(toDateKey(DateTime(2026, 3, 7)), '2026-03-07');
    expect(fromDateKey('2026-03-07'), DateTime(2026, 3, 7));
  });

  test('outfit JSON round-trips', () {
    final o = Outfit(id: 'a', name: 'Work', slots: {Category.tops: 't1', Category.shoes: 's1'}, createdAt: 1);
    final back = Outfit.fromJson(o.toJson());
    expect(back.slots, {Category.tops: 't1', Category.shoes: 's1'});
    expect(back.name, 'Work');
  });
}
