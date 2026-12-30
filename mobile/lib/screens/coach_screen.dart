import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'alerts_screen.dart';

/// FR-13, UC-10: the Diet Coach screen with personal suggestions and the latest alerts.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.api});

  final Api api;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  List<Recommendation>? _recs;
  bool _general = false;
  List<HealthAlert> _alerts = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final (recs, general) = await widget.api.recommendations();
      final alerts = await widget.api.alerts();
      if (!mounted) return;
      setState(() {
        _recs = recs;
        _general = general;
        _alerts = alerts;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  static const _icons = {
    'Today': (Icons.today_rounded, peach, greenText),
    'Calories': (Icons.local_fire_department_rounded, Color(0xFFFFE9E4), Color(0xFFE0563B)),
    'Fat': (Icons.opacity_rounded, Color(0xFFFFF4DC), Color(0xFFD99A12)),
    'Protein': (Icons.fitness_center_rounded, Color(0xFFE6F0FF), Color(0xFF3D6FE0)),
    'Diabetes': (Icons.bloodtype_outlined, Color(0xFFF1E9FF), Color(0xFF7A55D6)),
    'Hypertension': (Icons.favorite_border_rounded, Color(0xFFFFE6EE), Color(0xFFD6457A)),
  };

  Widget _rec(Recommendation r) {
    final (icon, bg, fg) = _icons[r.category] ?? (Icons.eco_rounded, peach, greenText);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: fg, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.category, style: body(15.5, weight: 800)),
              const SizedBox(height: 4),
              Text(r.message, style: body(13.5, color: muted, weight: 600).copyWith(height: 1.45)),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recs = _recs;
    final latest = _alerts.take(2).toList();
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Diet ', style: display(26)),
                GradientText('coach', style: display(26)),
              ]),
            ),
            Expanded(
              child: recs == null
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
                      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
                        SlideIn(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: accentGradient,
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [BoxShadow(color: green.withValues(alpha: .3), blurRadius: 24, offset: const Offset(0, 10))],
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text("Today's focus", style: body(13, color: Colors.white70, weight: 700)),
                              const SizedBox(height: 6),
                              Text(recs.isEmpty ? 'Keep logging your meals' : recs.first.message,
                                  style: body(17, color: Colors.white, weight: 800).copyWith(height: 1.35)),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(_general ? 'Healthy eating guidance' : 'Recommendations for you', style: body(18, weight: 800)),
                        if (_general) ...[
                          const SizedBox(height: 4),
                          Text('Log meals for a few days to get suggestions made for you.', style: body(13, color: muted, weight: 600)),
                        ],
                        const SizedBox(height: 12),
                        for (final (i, r) in recs.skip(1).indexed) SlideIn(order: 1 + i, child: _rec(r)),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: Text('Health alerts', style: body(18, weight: 800))),
                          TextButton(
                            onPressed: () async {
                              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AlertsScreen(api: widget.api)));
                              if (mounted) _load();
                            },
                            child: Text('See all ›', style: body(14, color: greenText, weight: 800)),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        if (latest.isEmpty)
                          CardBox(
                            padding: const EdgeInsets.all(16),
                            child: Text('No alerts. Alerts come when your meals go above your limits.',
                                style: body(13.5, color: muted, weight: 600)),
                          )
                        else
                          for (final a in latest)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: CardBox(
                                padding: const EdgeInsets.all(16),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(a.type, style: body(15, weight: 800)),
                                  const SizedBox(height: 3),
                                  Text(a.message, style: body(13, color: muted, weight: 600).copyWith(height: 1.4)),
                                ]),
                              ),
                            ),
                        const SizedBox(height: 8),
                        Text('NutriLens gives general diet guidance. It is not a substitute for professional medical advice.',
                            textAlign: TextAlign.center, style: body(11.5, color: muted, weight: 600)),
                      ]),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
