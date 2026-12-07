import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import '../wheel_picker.dart';

/// UC-03 (Figure 4.2b). Log out is on the account screen (user's request).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.api});

  final Api api;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  num? _age, _heightCm, _weightKg;
  bool _feet = false;
  String _gender = 'Male';
  final _conditions = <String>{};
  String _preference = 'Non-vegetarian';
  String _goal = 'Weight loss';
  bool _loading = true, _busy = false;
  bool _hasProfile = false;
  String? _error, _loadError;
  Map<String, String> _fields = {};

  @override
  void initState() {
    super.initState();
    // Shown at once from memory; loaded only the first time.
    final cached = widget.api.cachedProfile;
    if (cached != null) {
      _fill(cached);
      _loading = false;
    } else {
      _load();
    }
  }

  void _fill(HealthProfile p) {
        _hasProfile = true;
        _age = p.age;
        _heightCm = p.heightCm;
        _weightKg = p.weightKg;
        _gender = p.gender;
        _conditions
          ..clear()
          ..addAll(p.healthConditions);
        _preference = p.dietaryPreferences;
        _goal = p.goal;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final p = await widget.api.profile();
      if (!mounted) return;
      if (p != null) _fill(p);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      _loadError = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _fields = {};
    });
    try {
      final saved = await widget.api.saveProfile(HealthProfile(
        age: _age,
        gender: _gender,
        heightCm: _heightCm,
        weightKg: _weightKg,
        healthConditions: _conditions.toList(),
        dietaryPreferences: _preference,
        goal: _goal,
      ));
      if (!mounted) return;
      _hasProfile = true;
      showMessage(context, 'Profile saved. Daily calorie target: ${saved.dailyCalorieTarget} kcal.');
      _toHome();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() {
        _fields = e.fields;
        _error = e.message;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toHome() => showHome(context, widget.api);

  static String _feetText(num inches) => '${inches ~/ 12} ft ${(inches % 12).round()} in';

  Future<void> _wheel(String title, num min, num max, num step, num initial, String? unit,
      String Function(num) text, ValueChanged<num> set) async {
    final v = await showWheelPicker(context,
        title: title, min: min, max: max, step: step, initial: initial, unit: unit, text: text);
    if (v != null && mounted) setState(() => set(v));
  }

  /// A value tile: tapping it opens the wheel.
  Widget _tile(String id, String label, String? value, String? unit, VoidCallback tap, {Widget? extra}) {
    final error = _fields[id];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        button: true,
        label: label,
        value: value == null ? 'Not set' : '$value ${unit ?? ''}',
        child: Material(
          color: const Color(0xFFFAF9F7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: error != null ? errorText : const Color(0xFFEFEDEA), width: 2),
          ),
          child: InkWell(
            key: Key(id),
            borderRadius: BorderRadius.circular(14),
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
              child: ExcludeSemantics(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(label, style: body(13, color: muted, weight: 600))),
                    ?extra,
                    const Icon(Icons.chevron_right, size: 18, color: Color(0xFFA3A3AA)),
                  ]),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: value ?? 'Set', style: display(26, color: value == null ? const Color(0xFFA3A3AA) : ink)),
                      if (value != null && unit != null) TextSpan(text: ' $unit', style: body(14, color: muted, weight: 600)),
                    ])),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(error, style: body(12, color: errorText, weight: 600))),
    ]);
  }

  Widget _ageTile() => _tile('age', 'Age', _age == null ? null : '$_age', 'yrs',
      () => _wheel('Age', 10, 100, 1, _age ?? 25, 'years', (v) => '$v', (v) => _age = v));

  Widget _weightTile() => _tile('weight_kg', 'Weight', _weightKg == null ? null : '$_weightKg', 'kg',
      () => _wheel('Weight', 25, 300, .5, _weightKg ?? 65, 'kg', (v) => '$v', (v) => _weightKg = v));

  /// The height is stored in centimetres whichever unit is shown.
  Widget _heightTile() {
    final cm = _heightCm;
    final unitSwitch = Row(mainAxisSize: MainAxisSize.min, children: [
      for (final (feet, name) in const [(false, 'cm'), (true, 'ft')])
        Semantics(
          button: true,
          selected: _feet == feet,
          label: feet ? 'Feet and inches' : 'Centimetres',
          child: GestureDetector(
            key: Key('unit-$name'),
            onTap: () => setState(() => _feet = feet),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(left: 3),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: _feet == feet ? ink : Colors.transparent, borderRadius: BorderRadius.circular(6)),
              child: Text(name, style: body(12, color: _feet == feet ? Colors.white : muted, weight: 700)),
            ),
          ),
        ),
    ]);
    return _tile(
      'height_cm',
      'Height',
      cm == null ? null : _feet ? _feetText((cm / 2.54).round()) : '${cm.round()}',
      _feet ? null : 'cm',
      () async {
        final v = await showWheelPicker(context,
            title: 'Height',
            min: 100,
            max: 250,
            step: 1,
            initial: cm ?? 165,
            text: (v) => '$v',
            units: [
              WheelUnit(name: 'cm', min: 100, max: 250, step: 1, unit: 'cm', text: (v) => '$v', fromBase: (c) => c, toBase: (c) => c),
              WheelUnit(
                  name: 'ft',
                  min: 40,
                  max: 98,
                  step: 1,
                  text: _feetText,
                  fromBase: (c) => c / 2.54,
                  toBase: (i) => (i * 25.4).round() / 10),
            ],
            unitIndex: _feet ? 1 : 0,
            onUnit: (i) => setState(() => _feet = i == 1));
        if (v != null && mounted) setState(() => _heightCm = v);
      },
      extra: unitSwitch,
    );
  }

  /// Two or more options in one rounded bar; the picked one is filled.
  Widget _segments(List<String> options, String value, ValueChanged<String> set) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          for (final o in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: o == value,
                child: GestureDetector(
                  key: Key('option-$o'),
                  onTap: () => setState(() => set(o)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: o == value ? ink : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: o == value ? const [BoxShadow(color: Color(0x33111114), blurRadius: 10, offset: Offset(0, 3))] : null,
                    ),
                    child: Center(child: Text(o, style: body(15, color: o == value ? Colors.white : muted, weight: 700))),
                  ),
                ),
              ),
            ),
        ]),
      );

  Widget _chip(String label, bool on, VoidCallback tap) => Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          onTap: () => setState(tap),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: on ? ink : Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: on ? ink : line, width: 2),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: on
                    ? const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.check, size: 16, color: Colors.white))
                    : const SizedBox.shrink(),
              ),
              Text(label, style: body(15, color: on ? Colors.white : ink, weight: 700)),
            ]),
          ),
        ),
      );

  Widget _goalCard(String goal, IconData icon, String note) {
    final on = _goal == goal;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          key: Key('goal-$goal'),
          onTap: () => setState(() => _goal = goal),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: on ? peach : const Color(0xFFFAF9F7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: on ? green : const Color(0xFFEFEDEA), width: 2),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: on ? greenText : muted),
              const SizedBox(height: 6),
              Text(goal, style: body(15, weight: 700)),
              Text(note, style: body(13, color: muted, weight: 500)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _card(int order, IconData icon, String title, Widget child) => SlideIn(
        order: order,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [BoxShadow(color: Color(0x0F111114), blurRadius: 24, offset: Offset(0, 6))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: greenText),
              ),
              const SizedBox(width: 10),
              Text(title, style: body(16, weight: 700)),
            ]),
            const SizedBox(height: 14),
            child,
          ]),
        ),
      );

  Widget _form() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _card(
          0,
          Icons.person_outline,
          'About you',
          Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _ageTile()),
              const SizedBox(width: 10),
              Expanded(child: _heightTile()),
            ]),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _weightTile()),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Gender', style: body(13, color: muted, weight: 600)),
                  const SizedBox(height: 6),
                  _segments(const ['Male', 'Female'], _gender, (v) => _gender = v),
                ]),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        _card(
          1,
          Icons.favorite_border,
          'Health conditions',
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in const ['Diabetes', 'Hypertension', 'Obesity'])
              _chip(c, _conditions.contains(c), () => _conditions.contains(c) ? _conditions.remove(c) : _conditions.add(c)),
            _chip('None', _conditions.isEmpty, _conditions.clear),
          ]),
        ),
        const SizedBox(height: 14),
        _card(2, Icons.eco_outlined, 'Dietary preference',
            _segments(const ['Vegetarian', 'Non-vegetarian'], _preference, (v) => _preference = v)),
        const SizedBox(height: 14),
        _card(
          3,
          Icons.flag_outlined,
          'Goal',
          Row(children: [
            _goalCard('Weight loss', Icons.trending_down, 'Lower daily target'),
            const SizedBox(width: 10),
            _goalCard('Muscle gain', Icons.trending_up, 'Higher daily target'),
          ]),
        ),
        const SizedBox(height: 14),
        _card(4, Icons.local_fire_department_outlined, 'Your daily calories', _calories()),
        if (_error != null) ErrorLine(_error!),
      ]);

  /// Updates as the details above change (Section 2.2, Mifflin-St Jeor).
  Widget _calories() {
    if (_age == null || _heightCm == null || _weightKg == null) {
      return Text('Enter your age, height and weight to see how many calories you need each day.',
          style: body(14, color: muted));
    }
    final c = calorieBreakdown(
        age: _age!, gender: _gender, heightCm: _heightCm!, weightKg: _weightKg!, goal: _goal, conditions: _conditions.toList());
    final lines = <String>[
      'Resting energy: ${c.resting} kcal (age, gender, height, weight)',
      'Daily activity (sedentary x1.2): ${(c.resting * 1.2).round()} kcal',
      ...c.notes,
      '$_preference: no change to calories, used for diet suggestions',
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        GradientText('${c.daily}', style: display(34)),
        const SizedBox(width: 6),
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('kcal / day', style: body(14, color: muted, weight: 700))),
      ]),
      const SizedBox(height: 8),
      for (final l in lines)
        Padding(padding: const EdgeInsets.only(top: 3), child: Text('• $l', style: body(13, color: muted))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: green))
            : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_loadError!, textAlign: TextAlign.center, style: body(16, weight: 600)),
                        const SizedBox(height: 20),
                        PillButton(label: 'Try again', icon: Icons.refresh, onPressed: _load),
                      ]),
                    ),
                  )
                : Column(children: [
                    Expanded(
                      child: SafeArea(
                        bottom: false,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _hasProfile
                                  ? RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: _toHome)
                                  : const SizedBox(height: 46),
                            ),
                            const SizedBox(height: 16),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: SlideIn(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Text('Health ', style: display(32)),
                                    GradientText('Profile', style: display(32)),
                                  ]),
                                  const SizedBox(height: 8),
                                  Text('Your daily calorie target is worked out from these details.',
                                      style: body(15, color: muted)),
                                ]),
                              ),
                            ),
                            const SizedBox(height: 20),
                            _form(),
                          ],
                        ),
                      ),
                    ),
                    // Save stays in view while the form scrolls.
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Color(0xE6F6F5F3),
                        border: Border(top: BorderSide(color: Color(0x0F111114))),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            PillButton(label: 'Save Profile', onPressed: _save, busy: _busy),
                            const SizedBox(height: 8),
                          ]),
                        ),
                      ),
                    ),
                  ]),
      ),
    );
  }
}
