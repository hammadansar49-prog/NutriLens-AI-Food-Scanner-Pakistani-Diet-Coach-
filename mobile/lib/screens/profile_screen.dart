import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import '../wheel_picker.dart';

/// UC-03 and the log-out part of FR-02 (Figure 4.2b, Version 2 design).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.api});

  final Api api;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _age = TextEditingController();
  num? _heightCm, _weightKg;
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
    _load();
  }

  @override
  void dispose() {
    _age.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final p = await widget.api.profile();
      if (!mounted) return;
      if (p != null) {
        _hasProfile = true;
        _age.text = '${p.age}';
        _heightCm = p.heightCm;
        _weightKg = p.weightKg;
        _gender = p.gender;
        _conditions
          ..clear()
          ..addAll(p.healthConditions);
        _preference = p.dietaryPreferences;
        _goal = p.goal;
      }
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
        age: num.tryParse(_age.text.trim()),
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

  Future<void> _logOut() async {
    setState(() => _busy = true);
    try {
      await widget.api.logout();
      if (mounted) showLogin(context, widget.api);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toHome() => showHome(context, widget.api);

  Widget _number(String id, String label, TextEditingController c) => LabeledField(
        label: label,
        child: TextField(
          key: Key(id),
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: body(18, weight: 500),
          decoration: fieldDecoration(_fields[id]),
        ),
      );

  Widget _pick(String id, String? text, VoidCallback tap) => Semantics(
        button: true,
        child: InkWell(
          key: Key(id),
          onTap: tap,
          child: InputDecorator(
            decoration: fieldDecoration(_fields[id]),
            child: Text(text ?? 'Select',
                style: body(18, color: text == null ? const Color(0xFF6B786F) : ink, weight: 500)),
          ),
        ),
      );

  Widget _weightField() => LabeledField(
        label: 'Weight (kg)',
        child: _pick('weight_kg', _weightKg == null ? null : '$_weightKg', () async {
          final v = await showWheelPicker(context,
              title: 'Weight (kg)', min: 25, max: 300, step: .5, initial: _weightKg ?? 65, text: (v) => '$v kg');
          if (v != null && mounted) setState(() => _weightKg = v);
        }),
      );

  static String _feetText(num inches) => '${inches ~/ 12} ft ${(inches % 12).round()} in';

  /// The height is stored in centimetres whichever unit is shown.
  Widget _heightField() {
    final cm = _heightCm;
    final text = cm == null
        ? null
        : _feet
            ? _feetText((cm / 2.54).round())
            : '${cm.round()}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Height', style: body(14, color: muted, weight: 600)),
        const SizedBox(width: 6),
        for (final (feet, name) in const [(false, 'cm'), (true, 'ft/in')])
          Semantics(
            button: true,
            selected: _feet == feet,
            child: InkWell(
              key: Key('unit-$name'),
              onTap: () => setState(() => _feet = feet),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Text(name,
                    style: body(14, color: _feet == feet ? chilliText : muted, weight: 700).copyWith(
                        decoration: _feet == feet ? TextDecoration.underline : null, decorationColor: chilliText)),
              ),
            ),
          ),
      ]),
      _pick('height_cm', text, () async {
        final feet = _feet;
        final v = await showWheelPicker(context,
            title: feet ? 'Height (ft/in)' : 'Height (cm)',
            min: feet ? 40 : 100,
            max: feet ? 98 : 250,
            step: 1,
            initial: feet ? (cm ?? 165) / 2.54 : cm ?? 165,
            text: feet ? _feetText : (v) => '$v cm');
        if (v != null && mounted) setState(() => _heightCm = feet ? (v * 25.4).round() / 10 : v);
      }),
    ]);
  }

  Widget _select(String id, String label, String value, List<String> options, ValueChanged<String> set) => LabeledField(
        label: label,
        child: DropdownButtonFormField<String>(
          key: Key('$id-$value'),
          initialValue: value,
          isExpanded: true,
          style: body(18, weight: 500),
          decoration: fieldDecoration(_fields[id]),
          items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o))],
          onChanged: (v) => setState(() => set(v!)),
        ),
      );

  Widget _chip(String label, bool on, VoidCallback tap) => Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? pine : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: on ? pine : ink, width: 2)),
          child: InkWell(
            onTap: () => setState(tap),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Text(label, style: body(15, color: on ? Colors.white : ink, weight: 600)),
            ),
          ),
        ),
      );

  Widget _form() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final pair in [
          [_number('age', 'Age (years)', _age), _select('gender', 'Gender', _gender, const ['Male', 'Female'], (v) => _gender = v)],
          [_heightField(), _weightField()],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: pair[0]),
              const SizedBox(width: 24),
              Expanded(child: pair[1]),
            ]),
          ),
        Text('Health conditions', style: body(14, color: muted, weight: 600)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in const ['Diabetes', 'Hypertension'])
            _chip(c, _conditions.contains(c), () => _conditions.contains(c) ? _conditions.remove(c) : _conditions.add(c)),
          _chip('None', _conditions.isEmpty, _conditions.clear),
        ]),
        const SizedBox(height: 24),
        Text('Dietary preference', style: body(14, color: muted, weight: 600)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final p in const ['Vegetarian', 'Non-vegetarian']) _chip(p, _preference == p, () => _preference = p),
        ]),
        const SizedBox(height: 24),
        _select('goal', 'Goal', _goal, const ['Weight loss', 'Muscle gain'], (v) => _goal = v),
        if (_error != null) ErrorLine(_error!),
        const SizedBox(height: 24),
        const Spacer(),
        SweepButton(label: 'Save Profile', onPressed: _save, busy: _busy),
        const SizedBox(height: 12),
        SweepButton(
          label: 'Log Out',
          icon: Icons.logout,
          onPressed: _busy ? null : _logOut,
          background: Colors.white,
          foreground: chilliText,
          sweep: chilli,
          sweepForeground: Colors.white,
          border: chilli,
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        Container(
          decoration: const BoxDecoration(gradient: headerGradient),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 84,
              child: Row(children: [
                SizedBox(
                  width: 62,
                  child: _hasProfile
                      ? IconButton(tooltip: 'Back', onPressed: _toHome, icon: const Icon(Icons.arrow_back, color: Colors.white))
                      : null,
                ),
                Text('Health Profile', style: display(25)),
              ]),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: pine))
              : _loadError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(_loadError!, textAlign: TextAlign.center, style: body(16)),
                          const SizedBox(height: 20),
                          SweepButton(label: 'Try again', icon: Icons.refresh, onPressed: _load),
                        ]),
                      ),
                    )
                  : CustomScrollView(slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(padding: const EdgeInsets.fromLTRB(28, 26, 28, 30), child: _form()),
                      ),
                    ]),
        ),
      ]),
    );
  }
}
