import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// FR-12, UC-09: insights. Calories per day against the target and the
/// protein, carbs and fat split for the last week or month, from logged meals,
/// plus the daily target, BMI and weight from the health profile.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key, required this.api});

  final Api api;

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late HealthProfile? _profile = widget.api.cachedProfile;
  late List<Upload> _uploads = widget.api.cachedUploads ?? [];
  int? _picked;
  bool _month = false;
  History? _history;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await widget.api.profile();
      if (mounted) setState(() => _profile = p);
      final u = await widget.api.uploads();
      if (mounted) setState(() => _uploads = u);
    } on Object {
      // Keep what is cached.
    }
    await _loadHistory();
  }

  Future<void> _loadHistory() async {
    final month = _month;
    setState(() => _historyError = null);
    try {
      final h = await widget.api.history(month: month);
      if (mounted && month == _month) setState(() => _history = h);
    } on ApiException catch (e) {
      if (mounted && month == _month) setState(() => _historyError = e.message);
    }
  }

  void _setMonth(bool m) {
    if (m == _month) return;
    setState(() {
      _month = m;
      _history = null;
      _picked = null;
    });
    _loadHistory();
  }

  /// Calories per day as bars, with the target as a dashed line.
  Widget _calorieChart(History h) {
    final days = h.days;
    final target = h.target;
    final top = [...days.map((d) => d.nutrients.kcal), target ?? 0].fold<int>(1, (m, v) => v > m ? v : m) * 1.1;
    final today = _day(DateTime.now());
    final thin = days.length > 7;
    return SizedBox(
      height: 200,
      child: LayoutBuilder(builder: (_, c) {
        final chartH = c.maxHeight - 24;
        return Stack(children: [
          if (target != null)
            Positioned(
              left: 0,
              right: 0,
              top: chartH * (1 - target / top),
              child: Row(children: [
                Expanded(child: CustomPaint(painter: _Dash(), size: const Size(double.infinity, 2))),
                const SizedBox(width: 4),
                Text('$target', style: body(10, color: greenText, weight: 800)),
              ]),
            ),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _picked = _picked == i ? null : i),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: thin ? 1 : 4),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      if (_picked == i)
                        FittedBox(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(8)),
                            child: Text('${days[i].nutrients.kcal}', style: body(11, color: Colors.white, weight: 800)),
                          ),
                        ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                        height: (chartH * days[i].nutrients.kcal / top).clamp(3, chartH).toDouble(),
                        decoration: BoxDecoration(
                          gradient: days[i].nutrients.kcal > 0 && (target == null || days[i].nutrients.kcal <= target)
                              ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [greenLight, green])
                              : null,
                          color: days[i].nutrients.kcal == 0
                              ? soft
                              : target != null && days[i].nutrients.kcal > target
                                  ? const Color(0xFFF08A6E)
                                  : null,
                          borderRadius: BorderRadius.circular(thin ? 4 : 14),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 18,
                        child: thin
                            ? (i % 5 == 4 || i == days.length - 1
                                ? FittedBox(child: Text('${days[i].date.day}', style: body(10, color: muted, weight: 700)))
                                : null)
                            : Text(_names[days[i].date.weekday - 1],
                                style: body(11.5, color: days[i].date == today ? greenText : muted, weight: 700)),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }

  /// Protein, carbs and fat: grams and share of calories (Atwater 4, 4, 9).
  Widget _macroSplit(Nutrients t) {
    final p = t.protein * 4, c = t.carbs * 4, f = t.fat * 9;
    final all = p + c + f;
    final parts = [('Protein', t.protein, p, green), ('Carbs', t.carbs, c, const Color(0xFFF5B23C)), ('Fat', t.fat, f, const Color(0xFF8B7CF6))];
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 16,
          child: Row(children: [
            for (final x in parts) Expanded(flex: (x.$3 / all * 1000).round().clamp(1, 1000), child: ColoredBox(color: x.$4)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Row(children: [
        for (final x in parts)
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 9, height: 9, decoration: BoxDecoration(color: x.$4, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(x.$1, style: body(12.5, color: muted, weight: 700)),
              ]),
              const SizedBox(height: 4),
              Text('${x.$2.round()} g', style: body(16, weight: 800)),
              Text('${(x.$3 / all * 100).round()}% of kcal', style: body(11.5, color: muted, weight: 600)),
            ]),
          ),
      ]),
    ]);
  }

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(children: [
          const Icon(Icons.insights_outlined, size: 18, color: muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: body(13, color: muted, weight: 600))),
        ]),
      );

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// The last 7 days, oldest first, with the number of meal photos on each.
  List<(DateTime, int)> get _week {
    final today = _day(DateTime.now());
    return [
      for (var k = 6; k >= 0; k--)
        () {
          final d = today.subtract(Duration(days: k));
          return (d, _uploads.where((u) => u.isFood && _day(u.at) == d).length);
        }()
    ];
  }

  String? get _bmi {
    final p = _profile;
    if (p?.weightKg == null || p?.heightCm == null) return null;
    final m = p!.heightCm! / 100;
    return (p.weightKg! / (m * m)).toStringAsFixed(1);
  }

  Widget _tile(String value, String unit, String label, {bool accent = false}) => Expanded(
        child: Container(
          height: 104,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: accent ? accentGradient : null,
            color: accent ? null : Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: cardShadow,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(TextSpan(children: [
                TextSpan(text: value, style: display(24, color: accent ? Colors.white : ink)),
                TextSpan(text: ' $unit', style: body(12, color: accent ? Colors.white70 : muted, weight: 700)),
              ])),
            ),
            Text(label, style: body(12.5, color: accent ? Colors.white : muted, weight: 700)),
          ]),
        ),
      );

  Widget _card(String title, String sub, Widget child) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: cardShadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: body(16, weight: 800)),
          const SizedBox(height: 2),
          Text(sub, style: body(13, color: muted, weight: 600)),
          const SizedBox(height: 16),
          child,
        ]),
      );

  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Rounded "candle" bars. [values] null draws the empty, striped state.
  Widget _bars(List<(DateTime, int)> week, {bool empty = false}) {
    final top = week.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);
    final today = _day(DateTime.now());
    return SizedBox(
      height: 190,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < week.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: empty ? null : () => setState(() => _picked = _picked == i ? null : i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  if (!empty && _picked == i)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(10)),
                      child: Text('${week[i].$2}', style: body(11, color: Colors.white, weight: 800)),
                    ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Stack(alignment: Alignment.bottomCenter, children: [
                        Container(
                          decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(18)),
                          child: CustomPaint(painter: _Stripes(), size: Size.infinite),
                        ),
                        if (!empty)
                          FractionallySizedBox(
                            heightFactor: top == 0 ? 0 : (.18 + .82 * week[i].$2 / top).clamp(0, 1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              decoration: BoxDecoration(
                                gradient: week[i].$1 == today || _picked == i
                                    ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [greenLight, green])
                                    : null,
                                color: week[i].$1 == today || _picked == i ? null : const Color(0xFFC9F2D8),
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(_names[week[i].$1.weekday - 1],
                      style: body(11.5, color: week[i].$1 == today ? greenText : muted, weight: 700)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final week = _week;
    final total = week.fold<int>(0, (s, e) => s + e.$2);
    final target = _profile?.dailyCalorieTarget;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: green,
            onRefresh: _load,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), children: [
              Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('My ', style: display(26)),
                GradientText('insights', style: display(26)),
              ]),
              const SizedBox(height: 20),
              SlideIn(
                child: Row(children: [
                  _tile(target == null ? '-' : '$target', 'kcal', 'Daily target', accent: true),
                  const SizedBox(width: 10),
                  _tile(_bmi ?? '-', '', 'BMI'),
                  const SizedBox(width: 10),
                  _tile(_profile?.weightKg == null ? '-' : '${_profile!.weightKg}', 'kg', 'Weight'),
                ]),
              ),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(child: Text('Tracking stats', style: body(18, weight: 800))),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: cardShadow),
                  child: Row(children: [
                    for (final m in [false, true])
                      Semantics(
                        button: true,
                        selected: _month == m,
                        child: GestureDetector(
                          onTap: () => _setMonth(m),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(color: _month == m ? peach : null, borderRadius: BorderRadius.circular(10)),
                            child: Text(m ? 'Month' : 'Week',
                                style: body(12.5, color: _month == m ? greenText : const Color(0xFF9A9AA2), weight: _month == m ? 800 : 700)),
                          ),
                        ),
                      ),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Builder(builder: (_) {
                final h = _history;
                final period = _month ? 'Last 30 days' : 'Last 7 days';
                if (h == null) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: _historyError == null
                          ? const CircularProgressIndicator(color: green)
                          : Text(_historyError!, textAlign: TextAlign.center, style: body(14, color: muted, weight: 600)),
                    ),
                  );
                }
                final logged = h.days.where((d) => d.nutrients.kcal > 0).toList();
                final avg = logged.isEmpty ? 0 : (logged.fold<int>(0, (s, d) => s + d.nutrients.kcal) / logged.length).round();
                return Column(children: [
                  SlideIn(
                    order: 1,
                    child: _card(
                        'Calories',
                        logged.isEmpty ? period : '$period · average $avg kcal on ${logged.length} logged days',
                        logged.isEmpty
                            // UC-09, 3a.
                            ? _empty('No meals logged in this period. Scan and add a meal to see your calories here.')
                            : _calorieChart(h)),
                  ),
                  const SizedBox(height: 14),
                  SlideIn(
                    order: 2,
                    child: _card('Protein, carbs and fat', period,
                        logged.isEmpty ? _empty('Your macronutrient split appears after you log meals.') : _macroSplit(h.totals)),
                  ),
                  const SizedBox(height: 14),
                  SlideIn(order: 3, child: _card('Meals scanned', '$total food photos in the last 7 days', _bars(week))),
                ]);
              }),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The dashed target line.
class _Dash extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = greenText.withValues(alpha: .6)
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 1), Offset(x + 4, 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Light diagonal stripes behind each bar.
class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x14111114)
      ..strokeWidth = 1.2;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    for (double x = -size.height; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
