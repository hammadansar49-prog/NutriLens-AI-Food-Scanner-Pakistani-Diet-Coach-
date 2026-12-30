import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../notify.dart';
import '../ui.dart';
import 'daily_log_screen.dart';

/// Meal types of FR-10 and UC-08.
const mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

/// The meal type that fits the time of day, as the default choice.
String mealTypeNow() {
  final h = DateTime.now().hour;
  if (h >= 5 && h < 11) return 'Breakfast';
  if (h >= 11 && h < 16) return 'Lunch';
  if (h >= 18 && h < 23) return 'Dinner';
  return 'Snack';
}

/// UC-05 to UC-08: the recognised food, its portion and nutrition, then Add to log.
///
/// Small, medium and large are 0.75, 1 and 1.5 times the item's standard
/// portion from the nutrition database; the document names the three sizes
/// but not their weights. The minus and plus buttons change it by 10 g.
class FoodResultScreen extends StatefulWidget {
  const FoodResultScreen({super.key, required this.api, required this.photo, required this.imageId, required this.result})
      : food = null,
        mealType = null,
        day = null;

  /// Add food from the daily log (Figure 4.4): an item picked from the list, without a photo.
  FoodResultScreen.manual({super.key, required this.api, required FoodItem this.food, required String this.mealType, required DateTime this.day})
      : photo = null,
        imageId = null,
        result = Recognition.manual();

  final Api api;
  final File? photo;
  final String? imageId;
  final Recognition result;
  final FoodItem? food;
  final String? mealType;
  final DateTime? day;

  @override
  State<FoodResultScreen> createState() => _FoodResultScreenState();
}

class _FoodResultScreenState extends State<FoodResultScreen> {
  static const _sizes = {'Small': .75, 'Medium': 1.0, 'Large': 1.5};

  late FoodItem? _food = widget.food ?? widget.result.food;
  late double _grams = _food?.standardGrams ?? 100;
  // True once the user has chosen the item (FR-07).
  late bool _changed = widget.food != null;
  late String _mealType = widget.mealType ?? mealTypeNow();
  final _entryId = Api.newId();
  bool _busy = false;
  String? _error;

  late final _day = widget.day ?? DateTime.now();

  String? get _size {
    final f = _food;
    if (f == null) return null;
    for (final e in _sizes.entries) {
      if ((f.standardGrams * e.value).round() == _grams.round()) return e.key;
    }
    return null;
  }

  void _pick(FoodItem f) => setState(() {
        _food = f;
        _grams = f.standardGrams;
        _changed = true;
        _error = null;
      });

  Future<void> _changeFood() async {
    final f = await showFoodPicker(context, widget.api, suggested: widget.result.suggestions);
    if (f != null) _pick(f);
  }

  Future<void> _add() async {
    final f = _food;
    if (f == null) return _changeFood();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final alerts = await widget.api.logMeal(
          food: f, grams: _grams, mealType: _mealType, day: _day, entryId: _entryId, imageId: widget.imageId);
      // FR-15: each new alert is also sent as a notification.
      for (final a in alerts) {
        await showAlertNotification(a);
      }
      if (!mounted) return;
      showMessage(context, '${f.name} added to $_mealType.');
      // Opened from the daily log: back to it.
      if (widget.food != null) return Navigator.of(context).pop();
      await Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => DailyLogScreen(api: widget.api, day: _day)), (r) => r.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      // UC-08, 3a: the user is told and can try again.
      setState(() => _error = '${e.message} Tap Add to log to try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? peach : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: on ? greenLight : line, width: 1.5),
              ),
              child: Text(label, style: body(13.5, color: on ? greenText : ink, weight: on ? 800 : 600)),
            ),
          ),
        ),
      );

  Widget _step(IconData icon, String tip, VoidCallback? onTap) => Tooltip(
        message: tip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: cardShadow, color: Colors.white),
              child: Icon(icon, size: 20, color: onTap == null ? line : ink),
            ),
          ),
        ),
      );

  Widget _value(String v, String label) => Expanded(
        child: Column(children: [
          Text(v, style: body(17, weight: 800)),
          const SizedBox(height: 2),
          Text(label, style: body(12, color: muted, weight: 700)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final f = _food;
    final n = f?.forGrams(_grams);
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Food ', style: display(26)),
                GradientText('result', style: display(26)),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
                if (widget.photo case final photo?) ...[
                  SlideIn(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: AspectRatio(aspectRatio: 1.6, child: Image.file(photo, fit: BoxFit.cover, semanticLabel: 'Your food photo')),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                SlideIn(
                  order: 1,
                  child: CardBox(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_changed ? 'Your choice' : r.isManual ? 'Your food' : 'Recognised as', style: body(13, color: muted, weight: 700)),
                      const SizedBox(height: 2),
                      Text(f?.name ?? (r.isManual ? 'Not chosen yet' : r.dish), style: display(24)),
                      if (!_changed && !r.isManual) ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Text('Confidence', style: body(13, color: muted, weight: 700)),
                          const Spacer(),
                          Text('${(r.confidence * 100).round()}%', style: body(13, weight: 800)),
                        ]),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: r.confidence,
                            minHeight: 8,
                            backgroundColor: soft,
                            color: r.lowConfidence ? const Color(0xFFF5B23C) : green,
                          ),
                        ),
                        if (r.lowConfidence) ...[
                          const SizedBox(height: 10),
                          Text('NutriLens is not sure about this one. Please check it, or choose the right food.',
                              style: body(13, color: const Color(0xFFB7791F), weight: 700).copyWith(height: 1.4)),
                        ],
                        if (f == null) ...[
                          const SizedBox(height: 10),
                          // UC-07, 1a.
                          Text('Nutrition data for ${r.dish} is not available. Choose the closest food from the list to log it.',
                              style: body(13, color: muted, weight: 600).copyWith(height: 1.4)),
                        ],
                      ],
                      const SizedBox(height: 10),
                      Row(children: [
                        Text('Not right?', style: body(13.5, color: muted, weight: 600)),
                        const Spacer(),
                        TextButton(
                          onPressed: _changeFood,
                          child: Text('Change food ›', style: body(14, color: greenText, weight: 800)),
                        ),
                      ]),
                    ]),
                  ),
                ),
                if (f != null) ...[
                  const SizedBox(height: 14),
                  SlideIn(
                    order: 2,
                    child: CardBox(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Portion size', style: body(16, weight: 800)),
                        const SizedBox(height: 12),
                        Row(children: [
                          for (final e in _sizes.entries) ...[
                            _chip(e.key, _size == e.key, () => setState(() => _grams = (f.standardGrams * e.value).roundToDouble())),
                            if (e.key != 'Large') const SizedBox(width: 8),
                          ],
                        ]),
                        const SizedBox(height: 14),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          _step(Icons.remove, 'Less', _grams > 10 ? () => setState(() => _grams = (_grams - 10).clamp(10, 2000)) : null),
                          SizedBox(width: 110, child: Text('${_grams.round()} g', textAlign: TextAlign.center, style: display(24))),
                          _step(Icons.add, 'More', _grams < 2000 ? () => setState(() => _grams = (_grams + 10).clamp(10, 2000)) : null),
                        ]),
                        const SizedBox(height: 6),
                        Center(child: Text('Standard portion: ${f.standardGrams.round()} g', style: body(12, color: muted, weight: 600))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SlideIn(
                    order: 3,
                    child: CardBox(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Nutrition', style: body(16, weight: 800)),
                        const SizedBox(height: 14),
                        if (n == null)
                          // UC-07, 1a.
                          Text('Nutrition data for this item is not available.', style: body(14, color: muted))
                        else
                          Row(children: [
                            _value('${n.kcal}', 'kcal'),
                            _value('${n.protein} g', 'Protein'),
                            _value('${n.carbs} g', 'Carbs'),
                            _value('${n.fat} g', 'Fat'),
                          ]),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SlideIn(
                    order: 4,
                    child: CardBox(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Meal', style: body(16, weight: 800)),
                        const SizedBox(height: 12),
                        Row(children: [
                          for (final t in mealTypes) ...[
                            _chip(t, _mealType == t, () => setState(() => _mealType = t)),
                            if (t != 'Snack') const SizedBox(width: 6),
                          ],
                        ]),
                      ]),
                    ),
                  ),
                ],
                if (_error != null) ErrorLine(_error!),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: PillButton(
                label: f == null ? 'Choose food' : 'Add to log',
                icon: f == null ? Icons.search : Icons.add,
                busy: _busy,
                onPressed: _add,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Opens [FoodPicker] as a sheet; null when the user closes it.
Future<FoodItem?> showFoodPicker(BuildContext context, Api api, {List<FoodItem> suggested = const []}) => showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: page,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => FoodPicker(api: api, suggested: suggested),
    );

/// UC-05, 5a: a searchable list of the food items.
class FoodPicker extends StatefulWidget {
  const FoodPicker({super.key, required this.api, this.suggested = const []});

  final Api api;
  final List<FoodItem> suggested;

  @override
  State<FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<FoodPicker> {
  List<FoodItem>? _all;
  String _q = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.api.foods().then((v) {
      if (mounted) setState(() => _all = v);
    }, onError: (Object e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'The food list could not be loaded.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = (_all ?? []).where((f) => f.name.toLowerCase().contains(q) || f.category.toLowerCase().contains(q)).toList();
    final ids = widget.suggested.map((f) => f.id).toSet();
    list.sort((a, b) => (ids.contains(a.id) ? 0 : 1).compareTo(ids.contains(b.id) ? 0 : 1));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Text('Choose the food', style: display(22)),
            const SizedBox(height: 12),
            TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _q = v),
              style: body(16, weight: 600),
              decoration: fieldDecoration(null, hint: 'Search food', icon: Icons.search),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _all == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator(color: green)
                          : Text(_error!, textAlign: TextAlign.center, style: body(14, color: muted, weight: 600)))
                  : list.isEmpty
                      ? Center(child: Text('No food matches "$_q".', style: body(14, color: muted, weight: 600)))
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 20),
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final f = list[i];
                            return Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              child: ListTile(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                onTap: () => Navigator.of(context).pop(f),
                                title: Text(f.name, style: body(15, weight: 800)),
                                subtitle: Text(
                                    '${f.category} · ${f.standardGrams.round()} g${f.hasNutrition ? ' · ${f.forGrams(f.standardGrams).kcal} kcal' : ''}',
                                    style: body(12.5, color: muted, weight: 600)),
                                trailing: ids.contains(f.id)
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(99)),
                                        child: Text('Suggested', style: body(11, color: greenText, weight: 800)),
                                      )
                                    : const Icon(Icons.chevron_right, color: muted),
                              ),
                            );
                          },
                        ),
            ),
          ]),
        ),
      ),
    );
  }
}
