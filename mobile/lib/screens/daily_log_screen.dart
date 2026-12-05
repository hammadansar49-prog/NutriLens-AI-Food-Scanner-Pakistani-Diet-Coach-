import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'food_result_screen.dart';

/// FR-10 and FR-11: the day's meals by meal type, and the totals against the target.
class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key, required this.api, required this.day, this.onScan});

  final Api api;
  final DateTime day;
  final VoidCallback? onScan;

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  DayLog? _log;
  String? _error;
  String _type = mealTypeNow();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final l = await widget.api.day(widget.day);
      if (mounted) setState(() => _log = l);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  String get _title {
    final now = DateTime.now();
    final d = widget.day;
    if (d.year == now.year && d.month == now.month && d.day == now.day) return 'Today';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Widget _top(String value, String label, {bool big = false}) => Expanded(
        child: Column(children: [
          Text(value, style: big ? display(24) : body(18, weight: 800)),
          const SizedBox(height: 2),
          Text(label, style: body(12.5, color: muted, weight: 700)),
        ]),
      );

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
                const Spacer(),
                Text(_title, style: body(13.5, color: muted, weight: 700)),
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
                      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
                        SlideIn(
                          child: CardBox(
                            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                            child: Column(children: [
                              Row(children: [
                                _top('$eaten', 'Eaten'),
                                _top(target == null ? '—' : '$target', 'Target', big: true),
                                _top(target == null ? '—' : '${target - eaten}', target != null && eaten > target ? 'Over' : 'Left'),
                              ]),
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(children: [
                                  _top('${l.totals.protein} g', 'Protein'),
                                  _top('${l.totals.carbs} g', 'Carbs'),
                                  _top('${l.totals.fat} g', 'Fat'),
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
                  label: 'Add to log',
                  icon: Icons.add,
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
