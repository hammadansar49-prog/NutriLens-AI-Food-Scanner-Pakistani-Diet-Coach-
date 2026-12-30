// The screens after log in, drawn on small, normal and large phones with sample
// data in place of the backend (FR-05 to FR-15; usability and portability).
// Run: flutter test test/signed_in_screens_test.dart
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutrilens/api.dart';
import 'package:nutrilens/screens/alerts_screen.dart';
import 'package:nutrilens/screens/coach_screen.dart';
import 'package:nutrilens/screens/daily_log_screen.dart';
import 'package:nutrilens/screens/food_result_screen.dart';
import 'package:nutrilens/screens/home_screen.dart';
import 'package:nutrilens/screens/insights_screen.dart';

import 'screen_sizes_test.dart' show app, loadFont, sizes;

Map<String, dynamic> item(String id, String name) => {
      'food_id': id, 'name': name, 'category': 'Rice', 'standard_portion_g': 350,
      'calories_per_100g': 160, 'protein_per_100g': 6.4, 'carbs_per_100g': 21.9, 'fat_per_100g': 5.2,
    };
final biryani = FoodItem.fromJson(item('a', 'Chicken Biryani'));
const totals = {'calories': 2310, 'protein_g': 101.4, 'carbs_g': 228.6, 'fat_g': 111.2};

class FakeApi extends Api {
  FakeApi() : super('http://127.0.0.1:1');

  final asked = <String>[];
  final saved = <(String entry, String type, String day)>[];
  bool failOnce = false;

  @override
  Future<HealthProfile?> profile() async => cachedProfile = HealthProfile.fromJson({
        'age': 22, 'gender': 'Male', 'height_cm': 175, 'weight_kg': 70, 'health_conditions': <String>[],
        'dietary_preferences': 'Non-vegetarian', 'goal': 'Muscle gain',
      });
  @override
  Future<Uint8List?> photo() async => null;
  @override
  Future<List<Upload>> uploads() async => [];
  @override
  Future<List<FoodItem>> foods() async => [biryani];
  @override
  Future<DayLog> day(DateTime d) async {
    asked.add(dayKey(d));
    return DayLog.fromJson({
      'target': 2229,
      'macro_targets': {'protein_g': 84, 'carbs_g': 306, 'fat_g': 74},
      'totals': totals,
      'entries': [
        {'entry_id': '1', 'name': 'Chicken Biryani', 'meal_type': 'Lunch', 'portion_grams': 350, ...totals},
      ],
    });
  }

  @override
  Future<History> history({bool month = false}) async => History.fromJson({
        'target': 2229,
        'days': [for (var i = 1; i <= 7; i++) {'date': '2026-12-0$i', ...totals}],
        'totals': totals,
      });
  @override
  Future<List<HealthAlert>> alerts() async => [
        HealthAlert.fromJson({
          'alert_id': 'x', 'alert_type': 'High fat intake', 'severity': 'High', 'is_read': false, 'created_at': '2026-12-31T10:00:00Z',
          'message': 'Fat was 43% of your calories on Thursday. WHO advises keeping it under 30%. Fat intake exceeded the recommended limit on 3 of the last 7 days.',
        }),
      ];
  @override
  Future<(List<Recommendation>, bool)> recommendations() async => (
        [
          Recommendation('Today', 'You have 600 kcal left today. Daal (180 g: 330 kcal) with one roti (104 kcal) stays within your target.'),
          Recommendation('Fat', 'Fat made up 43% of your calories this week (WHO advises under 30%).'),
        ],
        false
      );
  @override
  Future<List<HealthAlert>> logMeal(
      {required FoodItem food, required double grams, required String mealType, required DateTime day, required String entryId, String? imageId}) async {
    saved.add((entryId, mealType, dayKey(day)));
    if (failOnce) {
      failOnce = false;
      throw ApiException('The connection is slow. Please try again.');
    }
    mealsSaved.value++;
    return [];
  }
}

Recognition seen(String label, {Map<String, dynamic>? food}) =>
    Recognition.fromJson({'label': label, 'confidence': .93, 'food': food, 'suggestions': [item('a', 'Chicken Biryani')]});

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void phone(WidgetTester t, Size s) {
  t.view.physicalSize = s * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(loadFont);
  final screens = <String, Widget Function(Api)>{
    'Home': (a) => HomeScreen(api: a),
    'Daily log': (a) => DailyLogScreen(api: a, day: DateTime.now(), onScan: () {}),
    'Food result': (a) => FoodResultScreen(api: a, photo: null, imageId: 'i', result: seen('biryani', food: item('a', 'Chicken Biryani'))),
    'Insights': (a) => InsightsScreen(api: a),
    'Diet coach': (a) => CoachScreen(api: a),
    'Health alerts': (a) => AlertsScreen(api: a),
  };
  for (final s in sizes.entries) {
    for (final x in screens.entries) {
      testWidgets('${x.key} fits a ${s.key} phone', (t) async {
        phone(t, s.value);
        await t.pumpWidget(app(x.value(FakeApi())));
        await settle(t);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('FR-11: Home shows macronutrients against their targets', (t) async {
    phone(t, const Size(360, 800));
    await t.pumpWidget(app(HomeScreen(api: FakeApi())));
    await settle(t);
    expect(find.text('101 / 84 g', findRichText: true), findsOneWidget);
    for (final n in ['Home', 'Log', 'Scan', 'Insights', 'Profile']) {
      expect(find.byKey(Key('nav-$n')), findsOneWidget);
    }
  });

  testWidgets('FR-06, UC-07 1a: a dish without values keeps its own name', (t) async {
    phone(t, const Size(360, 800));
    await t.pumpWidget(app(FoodResultScreen(api: FakeApi(), photo: null, imageId: 'i', result: seen('pani_puri'))));
    await settle(t);
    expect(find.text('Pani Puri'), findsOneWidget);
    expect(find.text('Chicken Biryani'), findsNothing);
    expect(find.text('Choose food'), findsOneWidget);
  });

  testWidgets('FR-10: add food to another day; a retry keeps the same entry', (t) async {
    phone(t, const Size(430, 932));
    final api = FakeApi()..failOnce = true;
    await t.pumpWidget(app(DailyLogScreen(api: api, day: DateTime.now())));
    await settle(t);
    await t.tap(find.byTooltip('Previous day'));
    await settle(t);
    final now = DateTime.now();
    final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));
    expect(api.asked.last, yesterday);
    await t.tap(find.text('Add food').first);
    await settle(t);
    await t.tap(find.byType(ListTile).first);
    await settle(t);
    await t.tap(find.text('Add to log'));
    await settle(t);
    await t.tap(find.text('Add to log'));
    await settle(t);
    expect(api.saved.length, 2);
    expect(api.saved[0], api.saved[1]);
    expect((api.saved[1].$2, api.saved[1].$3), ('Breakfast', yesterday));
    expect(find.byType(DailyLogScreen), findsOneWidget);
  });
}
