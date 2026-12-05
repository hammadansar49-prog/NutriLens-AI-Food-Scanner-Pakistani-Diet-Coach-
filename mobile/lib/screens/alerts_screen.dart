import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// UC-11: the user's health alerts. Opening one marks it as read.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.api});

  final Api api;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<HealthAlert>? _list;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final l = await widget.api.alerts();
      if (mounted) setState(() => _list = l);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  Future<void> _read(HealthAlert a) async {
    try {
      await widget.api.markRead(a);
      if (mounted) setState(() {});
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _readAll() async {
    setState(() => _busy = true);
    for (final a in [...?_list]) {
      if (!a.read) await _read(a);
    }
    if (mounted) setState(() => _busy = false);
  }

  static String _when(DateTime t) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${t.day} ${months[t.month - 1]}, $h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  Widget _card(HealthAlert a) {
    final fat = a.type.contains('fat');
    final high = a.severity == 'High';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: !a.read,
        label: '${a.read ? '' : 'Unread. '}${a.type}. ${a.message}',
        child: GestureDetector(
          onTap: () => _read(a),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: cardShadow,
              border: Border.all(color: a.read ? Colors.transparent : const Color(0xFFF7C9A8), width: 1.5),
            ),
            child: ExcludeSemantics(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: fat ? const Color(0xFFFFF4DC) : const Color(0xFFFFE9E4), borderRadius: BorderRadius.circular(14)),
                  child: Icon(fat ? Icons.opacity_rounded : Icons.local_fire_department_rounded,
                      color: fat ? const Color(0xFFD99A12) : const Color(0xFFE0563B), size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(a.type, style: body(15.5, weight: 800))),
                      if (!a.read) Container(width: 9, height: 9, decoration: const BoxDecoration(color: Color(0xFFE0563B), shape: BoxShape.circle)),
                    ]),
                    const SizedBox(height: 4),
                    Text(a.message, style: body(13.5, color: muted, weight: 600).copyWith(height: 1.4)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                            color: high ? const Color(0xFFFFE9E4) : soft, borderRadius: BorderRadius.circular(99)),
                        child: Text('${a.severity} severity', style: body(11, color: high ? const Color(0xFFC0362C) : muted, weight: 800)),
                      ),
                      const Spacer(),
                      Text(_when(a.at), style: body(11.5, color: muted, weight: 700)),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = _list;
    final unread = l?.where((a) => !a.read).length ?? 0;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Health ', style: display(26)),
                GradientText('alerts', style: display(26)),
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
                        if (l.isEmpty)
                          // UC-11, 2a.
                          SlideIn(
                            child: CardBox(
                              child: Row(children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(14)),
                                  child: const Icon(Icons.verified_rounded, color: greenText),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('No alerts', style: body(15.5, weight: 800)),
                                    const SizedBox(height: 2),
                                    Text('You get an alert when your meals go over your calorie target or the recommended fat intake.',
                                        style: body(13, color: muted, weight: 600).copyWith(height: 1.4)),
                                  ]),
                                ),
                              ]),
                            ),
                          )
                        else
                          for (final (i, a) in l.indexed) SlideIn(order: i.clamp(0, 6), child: _card(a)),
                      ]),
                    ),
            ),
            if (unread > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: PillButton(label: 'Mark all as read', primary: false, busy: _busy, onPressed: _readAll),
              ),
          ]),
        ),
      ),
    );
  }
}
