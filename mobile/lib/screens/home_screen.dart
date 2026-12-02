import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';

/// UC-02, step 3 (Figure 4.3a, Version 2 design).
///
/// Meal logging (UC-08) belongs to a later stage, so nothing has been logged
/// and the totals are zero. The document gives no macronutrient targets.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api});

  final Api api;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  num? _target;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final p = await widget.api.profile();
      if (!mounted) return;
      if (p == null) return _openProfile();
      setState(() => _target = p.dailyCalorieTarget);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  void _openProfile() => Navigator.of(context)
      .pushReplacement(MaterialPageRoute<void>(builder: (_) => ProfileScreen(api: widget.api)));

  void _openScan() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ScanScreen(api: widget.api)));

  String _n(num v) => v.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

  Widget _macro(String name) => Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 14, 13, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: body(14, color: Colors.white, weight: 600)),
            const SizedBox(height: 6),
            Text('0 g', style: display(21)),
          ]),
        ),
      );

  Widget _summary(num target) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text("Today's Summary", style: body(17, color: const Color(0xFFCBE5D6), weight: 600)),
        const SizedBox(height: 18),
        Row(children: [
          SizedBox.square(
            dimension: 190,
            child: CustomPaint(
              painter: const _DialPainter(),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('0', style: display(40)),
                  const SizedBox(height: 6),
                  Text('of ${_n(target)} kcal', style: body(14, color: Colors.white)),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Remaining', style: body(14, color: Colors.white)),
              FittedBox(child: Text(_n(target), style: display(36, color: haldi).copyWith(height: 1.15))),
              Text('kcal', style: body(14, color: Colors.white)),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: ColoredBox(color: Color(0x66FFFFFF), child: SizedBox(height: 1, width: double.infinity)),
              ),
              Text('Meals logged', style: body(14, color: Colors.white)),
              Text('0', style: display(28).copyWith(height: 1.2)),
            ]),
          ),
        ]),
        const SizedBox(height: 22),
        DecoratedBox(
          decoration: BoxDecoration(color: const Color(0x12FFFFFF), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [_macro('Protein'), _macro('Carbs'), _macro('Fat')]),
        ),
      ]);

  Widget _nav(IconData icon, String label, {VoidCallback? tap, bool current = false, bool scan = false}) => Expanded(
        child: Semantics(
          button: true,
          selected: current,
          child: Material(
            color: scan ? haldi : Colors.white,
            child: InkWell(
              key: Key('nav-$label'),
              onTap: tap,
              child: Stack(alignment: Alignment.center, children: [
                if (current)
                  const Positioned(top: 0, left: 24, right: 24, child: ColoredBox(color: chilli, child: SizedBox(height: 5))),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, color: ink),
                  const SizedBox(height: 5),
                  Text(label, style: body(13, weight: 600)),
                ]),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                decoration: const BoxDecoration(gradient: heroGradient),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(26, 28, 26, 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('NutriLens', style: display(26)),
                      const SizedBox(height: 10),
                      if (target != null)
                        SlideIn(child: _summary(target))
                      else
                        SizedBox(
                          height: 300,
                          child: Center(
                            child: _error == null
                                ? const CircularProgressIndicator(color: haldi)
                                : Column(mainAxisSize: MainAxisSize.min, children: [
                                    Text(_error!, textAlign: TextAlign.center, style: body(16, color: Colors.white)),
                                    const SizedBox(height: 18),
                                    SweepButton(
                                      label: 'Try again',
                                      icon: Icons.refresh,
                                      onPressed: _load,
                                      background: haldi,
                                      foreground: ink,
                                      sweep: Colors.white,
                                    ),
                                  ]),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("Today's Meals", style: display(23, color: ink)),
                  const SizedBox(height: 12),
                  Text('No meals logged yet.', style: body(16, color: muted)),
                ]),
              ),
            ]),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: ink, width: 2))),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 80,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _nav(Icons.home_outlined, 'Home', current: true),
                _nav(Icons.crop_free, 'Scan', tap: _openScan, scan: true),
                _nav(Icons.person_outline, 'Profile', tap: _openProfile),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.shortestSide / 2;
    final tick = Paint()
      ..color = const Color(0x806FBF95)
      ..strokeWidth = 1.5;
    for (var i = 0; i < 72; i++) {
      final d = Offset.fromDirection(i * math.pi / 36);
      canvas.drawLine(c + d * (r - 5), c + d * r, tick);
    }
    canvas.drawCircle(
      c,
      r - 20,
      Paint()
        ..color = const Color(0x24FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) => false;
}
