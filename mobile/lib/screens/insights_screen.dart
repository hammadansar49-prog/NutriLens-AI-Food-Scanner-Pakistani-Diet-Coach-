import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// Insights. Shows only real data: meal photos uploaded per day, and the
/// daily target, BMI and weight from the health profile. Calorie and protein
/// charts stay empty until food recognition gives real nutrition values.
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await widget.api.profile();
      final u = await widget.api.uploads();
      if (!mounted) return;
      setState(() {
        _profile = p;
        _uploads = u;
      });
    } on Object {
      // Keep what is cached.
    }
  }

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
            Text.rich(TextSpan(children: [
              TextSpan(text: value, style: display(24, color: accent ? Colors.white : ink)),
              TextSpan(text: ' $unit', style: body(12, color: accent ? Colors.white70 : muted, weight: 700)),
            ])),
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

  Widget _pending() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          const Icon(Icons.hourglass_empty_rounded, size: 16, color: muted),
          const SizedBox(width: 6),
          Expanded(child: Text('Data will appear here after food recognition.', style: body(12.5, color: muted, weight: 600))),
        ]),
      );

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
                GestureDetector(
                  onTap: () => comingSoon(context, 'Monthly view'),
                  child: Stack(clipBehavior: Clip.none, children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: cardShadow),
                      child: Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(10)),
                          child: Text('Week', style: body(12.5, color: greenText, weight: 800)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          child: Text('Month', style: body(12.5, color: const Color(0xFF9A9AA2), weight: 700)),
                        ),
                      ]),
                    ),
                    const Positioned(top: -9, right: -6, child: SoonBadge()),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              SlideIn(order: 1, child: _card('Meals scanned', '$total food photos in the last 7 days', _bars(week))),
              const SizedBox(height: 14),
              SlideIn(
                order: 2,
                child: _card('Calories', 'Last 7 days', Column(children: [_bars(week, empty: true), _pending()])),
              ),
              const SizedBox(height: 14),
              SlideIn(
                order: 3,
                child: _card('Protein, carbs and fat', 'Last 7 days', Column(children: [_bars(week, empty: true), _pending()])),
              ),
            ]),
          ),
        ),
      ),
    );
  }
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
