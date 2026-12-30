import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'account_screen.dart';
import 'profile_screen.dart';
import 'package:permission_handler/permission_handler.dart';

import '../guide.dart';
import 'alerts_screen.dart';
import 'coach_screen.dart';
import 'daily_log_screen.dart';
import 'insights_screen.dart';
import 'scan_screen.dart';

/// UC-02, step 3: the home dashboard.
///
/// Shows the chosen day's totals against the target (FR-11) and its meals.
/// The macro bars show grams eaten against the day's target (Figure 4.3).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api});

  final Api api;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  num? _target;
  String? _error;
  Uint8List? _photo;
  List<Upload> _uploads = [];
  DayLog? _log;
  int _unread = 0;
  late DateTime _day = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  final _kWeek = GlobalKey();
  final _kScan = GlobalKey();
  final _kInsights = GlobalKey();
  final _kProfile = GlobalKey();

  Future<void> _guide() async {
    if (widget.api.guided) return;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    await showGuide(context, [
      GuideStep(_kScan, 'Scan your food', 'Tap here to take or upload a photo of your meal.'),
      GuideStep(_kWeek, 'Pick a day', 'Tap a date to see the meals you scanned that day.'),
      GuideStep(_kInsights, 'Your insights', 'See your daily target, BMI and the meals you scanned this week.'),
      GuideStep(_kProfile, 'Your profile', 'Update your age, height, weight and goal here.'),
    ]);
    await widget.api.markGuided();
  }

  @override
  void initState() {
    super.initState();
    cameraList().ignore();
    widget.api.mealsSaved.addListener(_mealSaved);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _askNotifications();
      await _guide();
    });
    // Shown at once from memory, then refreshed.
    final api = widget.api;
    _target = api.cachedProfile?.dailyCalorieTarget;
    _photo = api.cachedPhoto;
    _uploads = api.cachedUploads ?? [];
    _load();
    _loadPhoto();
    _loadUploads();
    _loadDay();
    _loadAlerts();
  }

  Future<void> _loadDay() async {
    final d = _day;
    try {
      final l = await widget.api.day(d);
      if (mounted && d == _day) setState(() => _log = l);
    } on Object {
      if (mounted && d == _day) setState(() => _log = null);
    }
  }

  void _mealSaved() {
    _loadDay();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    try {
      await widget.api.alerts();
    } on Object {
      // The bell shows the last known count.
    }
    if (mounted) setState(() => _unread = widget.api.unreadAlerts);
  }

  void _pickDay(DateTime d) {
    setState(() {
      _day = d;
      _log = null;
    });
    _loadDay();
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (!mounted) return;
    _loadDay();
    _loadAlerts();
  }

  Future<void> _openLog() => _push(DailyLogScreen(api: widget.api, day: _day, onScan: _openScan));

  Future<void> _loadUploads() async {
    try {
      final u = await widget.api.uploads();
      if (mounted) setState(() => _uploads = u);
    } on Object {
      // The list stays as it was; the rest of Home still works.
    }
  }

  Future<void> _loadPhoto() async {
    final p = await widget.api.photo();
    if (mounted) setState(() => _photo = p);
  }

  Future<void> _openAccount() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AccountScreen(api: widget.api)));
    if (!mounted) return;
    setState(() {});
    _loadPhoto();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final p = await widget.api.profile();
      if (!mounted) return;
      if (p == null) return _openProfile(replace: true);
      setState(() => _target = p.dailyCalorieTarget);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  void _openProfile({bool replace = false}) {
    final route = MaterialPageRoute<void>(builder: (_) => ProfileScreen(api: widget.api));
    replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
  }

  static bool _notificationsAsked = false;

  /// Asks once per app start, with a short note first, for notification permission.
  Future<void> _askNotifications() async {
    if (_notificationsAsked) return;
    _notificationsAsked = true;
    try {
      if (!await Permission.notification.isDenied || !mounted) return;
      final ok = await _explain(Icons.notifications_active_outlined, 'Allow notifications',
          'NutriLens will alert you when a meal takes you over your calorie target or fat limit. Please allow notifications on the next screen.');
      if (ok) await Permission.notification.request();
    } on Object {
      // Not available on this device.
    }
  }

  /// A short note before the system permission screen. True when the user taps Continue.
  Future<bool> _explain(IconData icon, String title, String text, {String action = 'Continue'}) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          icon: Icon(icon, color: greenText, size: 34),
          title: Text(title, style: body(19, weight: 800)),
          content: Text(text, style: body(14, color: muted).copyWith(height: 1.45)),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text('Not now', style: body(14, color: muted, weight: 700))),
            TextButton(onPressed: () => Navigator.of(c).pop(true), child: Text(action, style: body(14, color: greenText, weight: 800))),
          ],
        ),
      ) ??
      false;

  /// Explains and asks for camera permission before the scanner opens.
  Future<void> _askCamera() async {
    try {
      final s = await Permission.camera.status;
      if (s.isGranted || !mounted) return;
      if (s.isPermanentlyDenied) {
        if (await _explain(Icons.photo_camera_outlined, 'Camera is off',
            'Camera permission is turned off for NutriLens. Open Settings and allow Camera to scan your food.',
            action: 'Open Settings')) {
          await openAppSettings();
        }
        return;
      }
      if (await _explain(Icons.photo_camera_outlined, 'Allow camera',
          'NutriLens uses the camera to take a photo of your food. Please allow camera access on the next screen.')) {
        await Permission.camera.request();
      }
    } on Object {
      // The scanner shows its own message if the camera cannot open.
    }
  }

  Future<void> _openScan() async {
    await _askCamera();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ScanScreen(api: widget.api)));
    if (!mounted) return;
    _loadUploads();
    _loadDay();
    _loadAlerts();
  }

  List<Upload> get _dayUploads => _uploads.where((u) => _dateOnly(u.at) == _day).toList();

  String _time(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  Widget _uploadCard(Upload u) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CardBox(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.memory(u.bytes, width: 76, height: 76, fit: BoxFit.cover, gaplessPlayback: true),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(u.isFood ? Icons.check_circle_rounded : Icons.no_food_outlined,
                      color: u.isFood ? green : errorText, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text(u.isFood ? 'Food detected' : 'Food not recognised',
                          style: body(15, weight: 800, color: u.isFood ? ink : errorText))),
                  Text(_time(u.at), style: body(12, color: muted, weight: 700)),
                ]),
                const SizedBox(height: 6),
                Text(
                    u.isFood
                        ? 'Photo uploaded. Add it to your log from the scan result.'
                        : 'This photo has no food in it. NutriLens can only detect food.',
                    style: body(13, color: muted, weight: 600).copyWith(height: 1.4)),
              ]),
            ),
          ]),
        ),
      );

  String _mealsTitle() {
    final today = _dateOnly(DateTime.now());
    if (_day == today) return "Today's meals";
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Meals on ${_day.day} ${months[_day.month - 1]}';
  }

  static String _n(num v) => v.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

  Widget _header() {
    final name = widget.api.name;
    return Row(children: [
      Semantics(
        button: true,
        label: 'My account',
        child: GestureDetector(
          onTap: _openAccount,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Color(0xFFC9F2D8), Color(0xFF5FCF8E)]),
              image: _photo == null ? null : DecorationImage(image: MemoryImage(_photo!), fit: BoxFit.cover),
            ),
            alignment: Alignment.center,
            child: _photo != null ? null : Text((name == null || name.isEmpty ? 'N' : name[0]).toUpperCase(),
                style: body(17, color: Colors.white, weight: 800)),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name == null || name.isEmpty ? 'Hi there' : 'Hi, ${name.split(' ').first}', style: body(18, weight: 800)),
          Text("Let's eat well today", style: body(13, color: muted, weight: 600)),
        ]),
      ),
      // Diet Coach (UC-10); the bottom bar has the document's five items.
      Tooltip(
        message: 'Diet coach',
        child: GestureDetector(
          key: const Key('open-Coach'),
          onTap: () => _push(CoachScreen(api: widget.api)),
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: cardShadow),
            child: const Icon(Icons.local_fire_department_outlined, color: ink, size: 22),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Semantics(
        button: true,
        label: _unread == 0 ? 'Health alerts' : 'Health alerts, $_unread unread',
        child: GestureDetector(
          onTap: () => _push(AlertsScreen(api: widget.api)),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: cardShadow),
                child: const Icon(Icons.notifications_none_rounded, color: ink, size: 22),
              ),
              if (_unread > 0)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(color: const Color(0xFFE0563B), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white, width: 2)),
                    child: Text('$_unread', textAlign: TextAlign.center, style: body(10, color: Colors.white, weight: 800)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    ]);
  }

  // The week strip swipes sideways: a year of past weeks and a few ahead
  // (user's request, 2026-12-07).
  static const _pastWeeks = 52, _nextWeeks = 4;
  final _weeks = PageController(initialPage: _pastWeeks);

  @override
  void dispose() {
    widget.api.mealsSaved.removeListener(_mealSaved);
    _weeks.dispose();
    super.dispose();
  }

  Widget _week() => SizedBox(
        height: 58,
        child: PageView.builder(
          controller: _weeks,
          itemCount: _pastWeeks + 1 + _nextWeeks,
          itemBuilder: (_, page) {
            final now = DateTime.now();
            return _weekRow(DateTime(now.year, now.month, now.day - (now.weekday - 1) + (page - _pastWeeks) * 7));
          },
        ),
      );

  Widget _weekRow(DateTime monday) {
    final now = DateTime.now();
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Row(children: [
      for (var k = 0; k < 7; k++)
        Expanded(
          child: Builder(builder: (_) {
            final d = monday.add(Duration(days: k));
            final today = d == _dateOnly(now);
            final on = d == _day;
            final future = d.isAfter(_dateOnly(now));
            return Semantics(
              button: true,
              selected: on,
              label: '${names[k]} ${d.day}${today ? ', today' : ''}',
              child: GestureDetector(
                onTap: () => future
                    ? showMessage(context, 'You can only open today or past dates. Future dates are not available yet.')
                    : _pickDay(d),
                child: Opacity(
                  opacity: future ? .4 : 1,
                  child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  height: 58,
                  margin: EdgeInsets.only(right: k == 6 ? 0 : 8),
                  decoration: BoxDecoration(
                    gradient: on ? accentGradient : null,
                    color: on ? null : const Color(0xCCFFFFFF),
                    borderRadius: BorderRadius.circular(18),
                    border: today && !on ? Border.all(color: green, width: 1.5) : null,
                    boxShadow: on ? [BoxShadow(color: green.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))] : null,
                  ),
                  child: ExcludeSemantics(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(names[k], style: body(11, color: on ? Colors.white : muted, weight: 700)),
                      const SizedBox(height: 2),
                      Text('${d.day}', style: body(15, color: on ? Colors.white : (today ? greenText : ink), weight: 800)),
                    ]),
                  ),
                ),
                ),
              ),
            );
          }),
        ),
    ]);
  }

  Widget _stat(String label, num value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: body(12, color: muted, weight: 700)),
        Text.rich(TextSpan(children: [
          TextSpan(text: _n(value), style: body(20, weight: 800)),
          TextSpan(text: ' kcal', style: body(13, color: muted, weight: 600)),
        ])),
      ]);

  Widget _macro(String name, Color color, double grams, int? target) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: body(12, color: muted, weight: 700)),
          const SizedBox(height: 7),
          Container(
            height: 6,
            decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(3)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: target == null || target == 0 ? 0 : (grams / target).clamp(0, 1).toDouble(),
              child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            ),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '${grams.round()}', style: body(15, weight: 800)),
              TextSpan(text: target == null ? ' g' : ' / $target g', style: body(12.5, color: muted, weight: 700)),
            ])),
          ),
        ]),
      );

  Widget _summary(num target) {
    final t = _log?.totals ?? Nutrients.zero;
    final eaten = t.kcal;
    final m = _log?.macros;
    final left = target - eaten;
    return CardBox(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          // The target is the recommended one from the health profile (FR-11).
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(99)),
              child: Text('Recommended', style: body(11, color: greenText, weight: 800)),
            ),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            SizedBox.square(
              dimension: 140,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: target == 0 ? 0 : (eaten / target).clamp(0, 1).toDouble()),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, eaten, _) => CustomPaint(
                  painter: _RingPainter(eaten),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      FittedBox(child: Text(_n(left.abs()), style: display(30))),
                      Text(left < 0 ? 'kcal over' : 'kcal left', style: body(12, color: left < 0 ? errorText : muted, weight: 700)),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _stat('Eaten', eaten),
                const SizedBox(height: 12),
                _stat('Daily target', target),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          const Divider(height: 1, color: soft),
          const SizedBox(height: 16),
          Row(children: [
            _macro('Protein', green, t.protein, m?.protein),
            const SizedBox(width: 14),
            _macro('Carbs', const Color(0xFFF5B23C), t.carbs, m?.carbs),
            const SizedBox(width: 14),
            _macro('Fat', const Color(0xFF8B7CF6), t.fat, m?.fat),
          ]),
        ]),
      );
  }

  Widget _entryCard(MealEntry e) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CardBox(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.restaurant_rounded, color: greenText),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, style: body(15, weight: 800)),
                const SizedBox(height: 3),
                Text('${e.mealType} · ${e.grams.round()} g', style: body(12.5, color: muted, weight: 600)),
              ]),
            ),
            Text('${e.nutrients.kcal} kcal', style: body(14, color: greenText, weight: 800)),
          ]),
        ),
      );

  Widget _emptyMeals() => Semantics(
        button: true,
        label: 'No meals logged yet. Scan your plate to start.',
        child: GestureDetector(
          onTap: _openScan,
          child: CardBox(
            padding: const EdgeInsets.all(16),
            child: ExcludeSemantics(
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset('assets/photos/hands.png', width: 64, height: 64, fit: BoxFit.cover),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('No meals logged yet', style: body(15, weight: 800)),
                    const SizedBox(height: 3),
                    Text('Scan your plate to start', style: body(13, color: muted, weight: 600)),
                  ]),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
                  child: const Icon(Icons.north_east, color: Colors.white, size: 18),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _nav() => Container(
        height: 70,
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        decoration: BoxDecoration(
          color: const Color(0xEBFFFFFF),
          borderRadius: BorderRadius.circular(35),
          boxShadow: const [BoxShadow(color: Color(0x1F111114), blurRadius: 34, offset: Offset(0, 14))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          Tooltip(
            message: 'Home',
            child: Container(
              key: const Key('nav-Home'),
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: peach, shape: BoxShape.circle),
              child: const Icon(Icons.home_rounded, color: greenText),
            ),
          ),
          IconButton(
            key: const Key('nav-Log'),
            tooltip: 'Daily log',
            onPressed: _openLog,
            icon: const Icon(Icons.receipt_long_outlined, color: muted),
          ),
          Semantics(
            button: true,
            label: 'Scan',
            child: KeyedSubtree(key: _kScan, child: GestureDetector(
              key: const Key('nav-Scan'),
              onTap: _openScan,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: accentGradient,
                  boxShadow: [BoxShadow(color: green.withValues(alpha: .4), blurRadius: 20, offset: const Offset(0, 8))],
                ),
                child: const Icon(Icons.center_focus_strong_outlined, color: Colors.white, size: 28),
              ),
            )),
          ),
          KeyedSubtree(key: _kInsights, child: IconButton(
            key: const Key('nav-Insights'),
            tooltip: 'Insights',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => InsightsScreen(api: widget.api))),
            icon: const Icon(Icons.bar_chart_rounded, color: muted),
          )),
          KeyedSubtree(key: _kProfile, child: IconButton(
            key: const Key('nav-Profile'),
            tooltip: 'Profile',
            onPressed: _openProfile,
            icon: const Icon(Icons.person_outline_rounded, color: muted),
          )),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          bottom: false,
          child: Stack(children: [
            // Header, week and summary stay fixed; only the meals list scrolls.
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SlideIn(child: _header()),
                const SizedBox(height: 16),
                SlideIn(order: 1, child: KeyedSubtree(key: _kWeek, child: _week())),
                const SizedBox(height: 16),
                if (target != null)
                  SlideIn(order: 2, child: _summary(target))
                else
                  SizedBox(
                    height: 240,
                    child: Center(
                      child: _error == null
                          ? const CircularProgressIndicator(color: green)
                          : Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(_error!, textAlign: TextAlign.center, style: body(15, color: muted, weight: 600)),
                              const SizedBox(height: 16),
                              SizedBox(width: 180, child: PillButton(label: 'Try again', icon: Icons.refresh, onPressed: _load)),
                            ]),
                    ),
                  ),
                const SizedBox(height: 18),
                SlideIn(
                  order: 3,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(child: Text(_mealsTitle(), style: body(18, weight: 800))),
                    Text('${_log?.entries.length ?? 0} logged', style: body(13, color: muted, weight: 700)),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _openLog,
                      child: Text('Daily log ›', style: body(13, color: greenText, weight: 800)),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SlideIn(
                    order: 4,
                    child: (_log?.entries.isNotEmpty ?? false)
                        ? ListView(
                            padding: const EdgeInsets.only(bottom: 110),
                            children: [for (final e in _log!.entries) _entryCard(e)],
                          )
                        : _dayUploads.isEmpty
                            ? Align(alignment: Alignment.topCenter, child: _emptyMeals())
                            : ListView(
                                padding: const EdgeInsets.only(bottom: 110),
                                children: [for (final u in _dayUploads) _uploadCard(u)],
                              ),
                  ),
                ),
              ]),
            ),
            Align(alignment: Alignment.bottomCenter, child: SafeArea(top: false, child: _nav())),
          ]),
        ),
      ),
    );
  }
}

/// The calorie ring: grey track with the eaten share in green.
class _RingPainter extends CustomPainter {
  const _RingPainter(this.share);

  final double share;

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Rect.fromCircle(center: s.center(Offset.zero), radius: s.shortestSide / 2 - 7);
    canvas.drawArc(rect, 0, 2 * math.pi, false,
        Paint()
          ..color = soft
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14);
    canvas.drawArc(rect, -math.pi / 2, math.max(.04, share) * 2 * math.pi, false,
        Paint()
          ..shader = accentGradient.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 14);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.share != share;
}
