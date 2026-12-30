import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'food_result_screen.dart';

/// FR-10 and FR-11: the day's meals by meal type, and the totals against the target.
class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key, required this.api, required this.day, this.onScan});

  final Api api;
  /// The day shown first; the arrows move to other days (Figure 4.4).
  final DateTime day;
  final VoidCallback? onScan;

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  DayLog? _log;
  String? _error;
  String _type = mealTypeNow();
  late DateTime _day = DateTime(widget.day.year, widget.day.month, widget.day.day);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final day = _day;
    setState(() => _error = null);
    try {
      final l = await widget.api.day(day);
      if (mounted && day == _day) setState(() => _log = l);
    } on ApiException catch (e) {
      if (!mounted || day != _day) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  bool get _isToday => dayKey(_day) == dayKey(DateTime.now());

  void _move(int days) {
    setState(() {
      _day = DateTime(_day.year, _day.month, _day.day + days);
      _log = null;
    });
    _load();
  }

  /// Add food (Figure 4.4): pick an item from the list, then its portion.
  Future<void> _addFood(String type) async {
    final f = await showFoodPicker(context, widget.api);
    if (f == null || !mounted) return;
    await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => FoodResultScreen.manual(api: widget.api, food: f, mealType: type, day: _day)));
    if (mounted) _load();
  }

  Widget _arrow(IconData icon, String tip, VoidCallback? onTap) => IconButton(
        tooltip: tip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, color: onTap == null ? line : ink),
      );

  String get _title {
    final d = _day;
    if (_isToday) return 'Today';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Widget _top(String value, String label, {bool big = false, bool small = false}) => Expanded(
        child: Column(children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: big ? display(24) : body(small ? 15 : 18, weight: 800))),
          const SizedBox(height: 2),
          Text(label, style: body(12.5, color: muted, weight: 700)),
        ]),
      );

  /// FR-11: eaten against the day's target.
  Widget _macro(double grams, int? target, String label) =>
      _top(target == null ? '${grams.round()} g' : '${grams.round()} / $target g', label, small: true);

  Widget _section(String type, List<MealEntry> rows) {
    final kcal = rows.fold<int>(0, (s, e) => s + e.nutrients.kcal);
    final on = type == _type;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: cardShadow,
          border: Border.all(color: on ? greenLight : Colors.transparent, width: 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(type, style: body(17, weight: 800))),
            Text(rows.isEmpty ? '— kcal' : '$kcal kcal', style: body(14, color: rows.isEmpty ? muted : greenText, weight: 800)),
          ]),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            Text('No meals logged yet', style: body(13.5, color: muted, weight: 600))
          else
            for (final e in rows)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: const BoxDecoration(color: green, shape: BoxShape.circle),
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.name, style: body(14.5, weight: 700)),
                      Text('${e.grams.round()} g · P ${e.nutrients.protein} g · C ${e.nutrients.carbs} g · F ${e.nutrients.fat} g',
                          style: body(12, color: muted, weight: 600)),
                    ]),
                  ),
                  Text('${e.nutrients.kcal} kcal', style: body(13.5, weight: 800)),
                ]),
              ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12), visualDensity: VisualDensity.compact),
              onPressed: () => _addFood(type),
              icon: const Icon(Icons.add, size: 18, color: greenText),
              label: Text('Add food', semanticsLabel: 'Add food to $type', style: body(13.5, color: greenText, weight: 800)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = _log;
    final eaten = l?.totals.kcal ?? 0;
    final target = l?.target;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Daily ', style: display(26)),
                GradientText('log', style: display(26)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _arrow(Icons.chevron_left_rounded, 'Previous day', () => _move(-1)),
                SizedBox(width: 120, child: Text(_title, textAlign: TextAlign.center, style: body(15, weight: 800))),
                _arrow(Icons.chevron_right_rounded, 'Next day', _isToday ? null : () => _move(1)),
              ]),
            ),
            Expanded(
              child: l == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator(color: green)
                          : Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Text(_error!, textAlign: TextAlign.center, style: body(15, color: muted, weight: 600)),
                                const SizedBox(height: 16),
                                SizedBox(width: 180, child: PillButton(label: 'Try again', icon: Icons.refresh, onPressed: _load)),
                              ]),
                            ))
                  : RefreshIndicator(
                      color: green,
                      onRefresh: _load,
                      child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
                        SlideIn(
                          child: CardBox(
                            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                            child: Column(children: [
                              Row(children: [
                                _top('$eaten', 'Eaten'),
                                _top(target == null ? '—' : '$target', 'Target', big: true),
                                _top(target == null ? '—' : '${(target - eaten).abs()}', target != null && eaten > target ? 'Over' : 'Left'),
                              ]),
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(children: [
                                  _macro(l.totals.protein, l.macros?.protein, 'Protein'),
                                  _macro(l.totals.carbs, l.macros?.carbs, 'Carbs'),
                                  _macro(l.totals.fat, l.macros?.fat, 'Fat'),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SlideIn(
                          order: 1,
                          child: Row(children: [
                            for (final t in mealTypes) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _type = t),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    height: 42,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _type == t ? peach : Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: _type == t ? greenLight : line, width: 1.5),
                                    ),
                                    child: Text(t, style: body(13, color: _type == t ? greenText : ink, weight: _type == t ? 800 : 600)),
                                  ),
                                ),
                              ),
                              if (t != 'Snack') const SizedBox(width: 6),
                            ],
                          ]),
                        ),
                        const SizedBox(height: 14),
                        for (final (i, t) in mealTypes.indexed)
                          SlideIn(order: 2 + i, child: _section(t, l.entries.where((e) => e.mealType == t).toList())),
                      ]),
                    ),
            ),
            if (widget.onScan != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: PillButton(
                  label: 'Scan food',
                  icon: Icons.center_focus_strong_outlined,
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onScan!();
                  },
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
