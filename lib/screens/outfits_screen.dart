import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Month calendar: select a day, then tap a saved outfit to plan it.
class OutfitsScreen extends StatefulWidget {
  const OutfitsScreen({super.key, required this.onGoToMirror});

  final VoidCallback onGoToMirror;

  @override
  State<OutfitsScreen> createState() => _OutfitsScreenState();
}

class _OutfitsScreenState extends State<OutfitsScreen> {
  late String _todayKey;
  late String _selectedKey;
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _goToToday();
  }

  void _goToToday() {
    final now = DateTime.now();
    _todayKey = toDateKey(now);
    _selectedKey = _todayKey;
    _year = now.year;
    _month = now.month;
  }

  void _shiftMonth(int delta) {
    final d = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = d.year;
      _month = d.month;
    });
  }

  void _tryOn(WardrobeStore store, Outfit outfit) {
    store.setMirrorSlots(outfit.slots);
    widget.onGoToMirror();
  }

  Future<void> _confirmDelete(WardrobeStore store, Outfit outfit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete outfit?'),
        content: Text('"${outfit.name}" will also be removed from the calendar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) store.removeOutfit(outfit.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = WardrobeScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant);
    final scheduled = store.getOutfit(store.schedule[_selectedKey]);

    BoxDecoration card() =>
        BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(24));

    return Scaffold(
      appBar: AppBar(title: const Text('Outfits')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              // Calendar
              Container(
                padding: const EdgeInsets.all(12),
                decoration: card(),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'Previous month',
                          onPressed: () => _shiftMonth(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        TextButton(
                          onPressed: () => setState(_goToToday),
                          child: Text(formatMonth(_year, _month),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        IconButton(
                          tooltip: 'Next month',
                          onPressed: () => _shiftMonth(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        for (final d in weekdays)
                          Expanded(child: Text(d, textAlign: TextAlign.center, style: muted)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    for (final week in monthGrid(_year, _month))
                      Row(
                        children: [
                          for (final date in week)
                            Expanded(
                              child: date == null
                                  ? const SizedBox(height: 46)
                                  : _DayCell(
                                      date: date,
                                      selected: toDateKey(date) == _selectedKey,
                                      today: toDateKey(date) == _todayKey,
                                      hasOutfit: store.schedule.containsKey(toDateKey(date)),
                                      onTap: () => setState(() => _selectedKey = toDateKey(date)),
                                    ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Selected day
              Container(
                padding: const EdgeInsets.all(16),
                decoration: card(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_selectedKey == _todayKey ? 'Today · ' : ''}${formatLongDate(fromDateKey(_selectedKey))}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    if (scheduled != null)
                      Row(
                        children: [
                          Mannequin(height: 180, worn: store.wornFrom(scheduled.slots)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 8,
                              children: [
                                Text(scheduled.name, style: Theme.of(context).textTheme.titleMedium),
                                OutlinedButton(
                                    onPressed: () => _tryOn(store, scheduled), child: const Text('Try on in Mirror')),
                                OutlinedButton(
                                    onPressed: () => store.unschedule(_selectedKey), child: const Text('Unschedule')),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        store.outfits.isEmpty
                            ? 'Nothing planned. Build and save an outfit in the Mirror first.'
                            : 'Nothing planned. Pick an outfit below to wear this day.',
                        style: muted,
                      ),
                  ],
                ),
              ),

              // Saved outfits
              if (store.outfits.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('SAVED OUTFITS', style: Theme.of(context).textTheme.labelLarge?.copyWith(letterSpacing: 0.5)),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    mainAxisExtent: 220,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: store.outfits.length,
                  itemBuilder: (_, i) {
                    final outfit = store.outfits[i];
                    final here = store.schedule[_selectedKey] == outfit.id;
                    return Material(
                      color: scheme.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: here ? scheme.primary : Colors.transparent, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => store.scheduleOutfit(_selectedKey, outfit.id),
                        onLongPress: () => _confirmDelete(store, outfit),
                        onSecondaryTap: () => _confirmDelete(store, outfit),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Mannequin(height: 150, worn: store.wornFrom(outfit.slots)),
                              const SizedBox(height: 6),
                              Text(outfit.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(here ? 'Planned ✓' : 'Tap to plan',
                                  style: muted.copyWith(fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text('Long press (or right-click) an outfit to delete it.', style: muted.copyWith(fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.hasOutfit,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool today;
  final bool hasOutfit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: '${formatLongDate(date)}${hasOutfit ? ', outfit planned' : ''}',
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : null,
                  border: !selected && today ? Border.all(color: scheme.primary, width: 1.5) : null,
                ),
                child: Text('${date.day}', style: TextStyle(color: selected ? scheme.onPrimary : null)),
              ),
              const SizedBox(height: 2),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasOutfit ? scheme.primary : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
