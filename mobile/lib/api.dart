import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_sign_in/google_sign_in.dart';


class ApiException implements Exception {
  ApiException(this.message, {this.status, this.fields = const {}});

  final String message;
  final int? status;
  final Map<String, String> fields;
}

class HealthProfile {
  HealthProfile({
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.healthConditions,
    required this.dietaryPreferences,
    required this.goal,
    this.dailyCalorieTarget,
  });

  factory HealthProfile.fromJson(Map<String, dynamic> j) {
    final p = HealthProfile(
      age: j['age'] as num,
      gender: j['gender'] as String,
      heightCm: j['height_cm'] as num,
      weightKg: j['weight_kg'] as num,
      healthConditions: (j['health_conditions'] as List).cast<String>(),
      dietaryPreferences: j['dietary_preferences'] as String,
      goal: j['goal'] as String,
    );
    return p..dailyCalorieTarget = _dailyCalorieTarget(p);
  }

  final num? age;
  final String gender;
  final num? heightCm;
  final num? weightKg;
  final List<String> healthConditions;
  final String dietaryPreferences;
  final String goal;
  num? dailyCalorieTarget;

  Map<String, dynamic> toJson() => {
        'age': age,
        'gender': gender,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'health_conditions': healthConditions,
        'dietary_preferences': dietaryPreferences,
        'goal': goal,
      };
}

// Section 2.2: Mifflin-St Jeor from age, gender, height and weight, sedentary
// (x1.2), with the goal change the user asked for (-500 kcal for weight loss,
// +250 kcal for muscle gain). The health conditions of the document (Section 1:
// diabetes, hypertension, obesity) can lower it further (user's request,
// 2026-12-07); the largest cut wins, they are not added up:
// - Diabetes with BMI 25+: -500 (ADA Standards of Care: 500-750 kcal/day less
//   for overweight people with type 2 diabetes).
// - Hypertension with BMI 25+: -500 (2017 ACC/AHA guideline: weight loss for
//   overweight adults with high blood pressure; 500 kcal/day per NHLBI).
// - Obesity, ticked or BMI 30+: -600 (NICE CG189: a 600 kcal/day deficit).
// Vegetarian or not does not change calories; it shapes the diet suggestions.
// A target never goes below resting energy. Same rule as backend/src/profile.js.
num _dailyCalorieTarget(HealthProfile p) => calorieTarget(
    age: p.age!, gender: p.gender, heightCm: p.heightCm!, weightKg: p.weightKg!, goal: p.goal, conditions: p.healthConditions);

class CalorieBreakdown {
  CalorieBreakdown(this.resting, this.daily, this.change, this.bmi, this.notes);
  final int resting, daily, change;
  final double bmi;
  /// One line per rule that was looked at, in words.
  final List<String> notes;
}

CalorieBreakdown calorieBreakdown(
    {required num age, required String gender, required num heightCm, required num weightKg, required String goal, required List<String> conditions}) {
  final resting = 10 * weightKg + 6.25 * heightCm - 5 * age + (gender == 'Male' ? 5 : -161);
  final bmi = (weightKg / ((heightCm / 100) * (heightCm / 100))).toDouble();
  final b = bmi.toStringAsFixed(1);
  final goalChange = {'Weight loss': -500, 'Muscle gain': 250}[goal] ?? 0;
  var change = goalChange;
  final notes = <String>['$goal: ${goalChange > 0 ? '+' : ''}$goalChange kcal'];
  void cut(String why, int kcal) {
    notes.add('$why: $kcal kcal');
    if (kcal < change) change = kcal;
  }
  for (final c in const ['Diabetes', 'Hypertension']) {
    if (!conditions.contains(c)) continue;
    if (bmi >= 25) {
      cut('$c with BMI $b', -500);
    } else {
      notes.add('$c: BMI $b is under 25, so no extra cut');
    }
  }
  if (conditions.contains('Obesity') || bmi >= 30) {
    cut(conditions.contains('Obesity') ? 'Obesity' : 'BMI $b (obesity range)', -600);
  }
  if (change != goalChange) notes.add('Largest cut used: $change kcal');
  final daily = resting * 1.2 + change < resting ? resting : resting * 1.2 + change;
  return CalorieBreakdown(resting.round(), daily.round(), change, bmi, notes);
}

num calorieTarget(
        {required num age, required String gender, required num heightCm, required num weightKg, required String goal, required List<String> conditions}) =>
    calorieBreakdown(age: age, gender: gender, heightCm: heightCm, weightKg: weightKg, goal: goal, conditions: conditions).daily;

/// Account details. Not in the document; added on the user's request.
class Account {
  Account(this.name, this.email, this.hasPhoto);

  final String name, email;
  final bool hasPhoto;
}

/// An uploaded food photo.
class Upload {
  Upload(this.at, this.bytes, this.isFood);

  final DateTime at;
  final Uint8List bytes;
  final bool isFood;
}

/// Labels from ML Kit's on-device model that mean the photo shows food.
/// Added on the user's request (2026-12-04): it only tells food from
/// not-food; naming the dish is the CNN's job in a later stage.
const _foodLabels = {
  'food', 'fast food', 'cuisine', 'dish', 'meal', 'recipe', 'vegetable', 'fruit', 'bread', 'rice',
  'noodle', 'pizza', 'cake', 'cookie', 'dessert', 'sushi', 'hot dog', 'cheeseburger', 'bento',
  'pasta', 'soup', 'salad', 'meat', 'egg', 'baked goods', 'snack', 'sandwich', 'curry', 'produce',
};

/// Whether ML Kit finds food in the photo at [path].
Future<bool> detectFood(String path) async {
  final labeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.6));
  try {
    final labels = await labeler.processImage(InputImage.fromFilePath(path));
    return labels.any((l) => _foodLabels.contains(l.label.toLowerCase()));
  } finally {
    await labeler.close();
  }
}


// ---- FR-05 to FR-15 ----

/// A food item of the localized nutrition database, with values per 100 g.
class FoodItem {
  FoodItem.fromJson(Map<String, dynamic> j)
      : id = j['food_id'] as String,
        name = j['name'] as String,
        category = j['category'] as String? ?? '',
        standardGrams = (j['standard_portion_g'] as num).toDouble(),
        kcal100 = (j['calories_per_100g'] as num?)?.toDouble(),
        protein100 = (j['protein_per_100g'] as num?)?.toDouble(),
        carbs100 = (j['carbs_per_100g'] as num?)?.toDouble(),
        fat100 = (j['fat_per_100g'] as num?)?.toDouble();

  final String id, name, category;
  final double standardGrams;
  final double? kcal100, protein100, carbs100, fat100;

  bool get hasNutrition => kcal100 != null;

  /// FR-09: values for [grams], scaled from the values per 100 g (UC-07).
  Nutrients forGrams(double grams) => Nutrients(
        (kcal100! * grams / 100).round(),
        _r(protein100! * grams / 100),
        _r(carbs100! * grams / 100),
        _r(fat100! * grams / 100),
      );
  static double _r(double v) => (v * 10).round() / 10;
}

class Nutrients {
  const Nutrients(this.kcal, this.protein, this.carbs, this.fat);
  Nutrients.fromJson(Map<String, dynamic> j)
      : kcal = (j['calories'] as num).round(),
        protein = (j['protein_g'] as num).toDouble(),
        carbs = (j['carbs_g'] as num).toDouble(),
        fat = (j['fat_g'] as num).toDouble();
  static const zero = Nutrients(0, 0, 0, 0);

  final int kcal;
  final double protein, carbs, fat;
}

/// UC-05: what the CNN saw, and the food items to confirm or pick instead.
class Recognition {
  Recognition.fromJson(Map<String, dynamic> j)
      : label = j['label'] as String,
        confidence = (j['confidence'] as num).toDouble(),
        lowConfidence = j['low_confidence'] as bool? ?? false,
        food = j['food'] == null ? null : FoodItem.fromJson((j['food'] as Map).cast<String, dynamic>()),
        suggestions = [for (final f in (j['suggestions'] as List? ?? [])) FoodItem.fromJson(f as Map<String, dynamic>)];

  /// When recognition could not run, the user picks the food (UC-05, 5a).
  Recognition.manual()
      : label = '',
        confidence = 0,
        lowConfidence = true,
        food = null,
        suggestions = const [];

  final String label;
  final double confidence;
  final bool lowConfidence;

  /// The item of the recognised dish; null when the database has none (UC-07, 1a).
  final FoodItem? food;
  final List<FoodItem> suggestions;

  /// The CNN's label in words: gulab_jamun is Gulab Jamun.
  String get dish => label.split('_').where((w) => w.isNotEmpty).map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
  bool get isManual => label.isEmpty;
}

class MealEntry {
  MealEntry.fromJson(Map<String, dynamic> j)
      : id = j['entry_id'] as String,
        name = j['name'] as String? ?? '',
        mealType = j['meal_type'] as String,
        grams = (j['portion_grams'] as num).toDouble(),
        nutrients = Nutrients.fromJson(j);

  final String id, name, mealType;
  final double grams;
  final Nutrients nutrients;
}

/// Grams of each macronutrient for the day (FR-11, Figure 4.3).
class MacroTargets {
  MacroTargets.fromJson(Map<String, dynamic> j)
      : protein = (j['protein_g'] as num).round(),
        carbs = (j['carbs_g'] as num).round(),
        fat = (j['fat_g'] as num).round();

  final int protein, carbs, fat;
}

class DayLog {
  DayLog.fromJson(Map<String, dynamic> j)
      : target = (j['target'] as num?)?.round(),
        macros = j['macro_targets'] == null ? null : MacroTargets.fromJson((j['macro_targets'] as Map).cast<String, dynamic>()),
        totals = Nutrients.fromJson(j['totals'] as Map<String, dynamic>),
        entries = [for (final e in (j['entries'] as List)) MealEntry.fromJson(e as Map<String, dynamic>)];

  final int? target;
  final MacroTargets? macros;
  final Nutrients totals;
  final List<MealEntry> entries;
}

class DayTotal {
  DayTotal(this.date, this.nutrients);
  final DateTime date;
  final Nutrients nutrients;
}

class History {
  History.fromJson(Map<String, dynamic> j)
      : target = (j['target'] as num?)?.round(),
        days = [
          for (final d in (j['days'] as List))
            DayTotal(DateTime.parse((d as Map<String, dynamic>)['date'] as String), Nutrients.fromJson(d))
        ],
        totals = Nutrients.fromJson(j['totals'] as Map<String, dynamic>);

  final int? target;
  final List<DayTotal> days;
  final Nutrients totals;
}

class Recommendation {
  Recommendation(this.category, this.message);
  final String category, message;
}

class HealthAlert {
  HealthAlert.fromJson(Map<String, dynamic> j)
      : id = j['alert_id'] as String,
        type = j['alert_type'] as String,
        message = j['message'] as String,
        severity = j['severity'] as String,
        read = j['is_read'] as bool,
        at = DateTime.parse(j['created_at'] as String).toLocal();

  final String id, type, message, severity;
  bool read;
  final DateTime at;
}

/// A date as the backend stores it (YYYY-MM-DD, the phone's own day).
String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';


/// The app's data layer. Until the backend is deployed, the app talks to
/// Firebase (Authentication and Cloud Firestore) directly through their REST
/// APIs. Dart's own HTTP client tries IPv4 and IPv6 together, so a network
/// whose IPv6 route is broken does not stall the app the way the Firebase
/// SDKs did (about 80 seconds per request on the tester's Wi-Fi).
class Api {
  Api([this.baseUrl = '']);

  /// Kept for the later move to the deployed backend; not used now.
  final String baseUrl;

  final _http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  String get _key => Firebase.app().options.apiKey;
  String get _project => Firebase.app().options.projectId;
  String get _docs => 'https://firestore.googleapis.com/v1/projects/$_project/databases/(default)/documents';
  String _docName(String path) => 'projects/$_project/databases/(default)/documents/$path';

  /// The signed-in user's name.
  String? name;

  /// Last loaded data, kept in memory so screens open without a spinner and
  /// refresh in the background.
  HealthProfile? cachedProfile;
  Account? cachedAccount;
  Uint8List? cachedPhoto;
  List<Upload>? cachedUploads;
  final _checked = <String, bool>{};

  // The login, kept in a file in the app's private storage.
  String? _uid, _email, _idToken, _refreshToken;
  DateTime _expires = DateTime(0);
  File? _sessionFile;

  bool get signedIn => _uid != null;
  String get uid {
    final u = _uid;
    if (u == null) throw ApiException('Please log in.', status: 401);
    return u;
  }

  /// Whether the Home guide has been shown on this phone.
  bool guided = true;
  File? _guideFlag;

  Future<void> markGuided() async {
    guided = true;
    try {
      await _guideFlag?.writeAsString('1', flush: true);
    } on FileSystemException {
      // Shown again next time.
    }
  }

  /// Whether the intro slides have been shown on this phone.
  bool onboarded = false;
  File? _flag;

  Future<void> markOnboarded() async {
    onboarded = true;
    try {
      await _flag?.writeAsString('1', flush: true);
    } on FileSystemException {
      // Shown again next time; nothing else depends on it.
    }
  }

  /// Reads the saved login and the intro flag.
  Future<void> restore() async {
    try {
      final dir = await const MethodChannel('nutrilens/storage').invokeMethod<String>('dir');
      if (dir != null) {
        _flag = File('$dir/onboarded');
        onboarded = await _flag!.exists();
        _guideFlag = File('$dir/guided');
        guided = await _guideFlag!.exists();
        _sessionFile = File('$dir/session.json');
        if (await _sessionFile!.exists()) {
          final j = jsonDecode(await _sessionFile!.readAsString()) as Map<String, dynamic>;
          _uid = j['uid'] as String?;
          _email = j['email'] as String?;
          name = j['name'] as String?;
          _refreshToken = j['refresh'] as String?;
        }
      }
    } on MissingPluginException {
      _flag = null;
    } on FormatException {
      _uid = null;
    } on FileSystemException {
      _uid = null;
    }
  }

  Future<void> _saveSession() async {
    try {
      final f = _sessionFile;
      if (f == null) return;
      if (_uid == null) {
        if (await f.exists()) await f.delete();
      } else {
        await f.writeAsString(
            jsonEncode({'uid': _uid, 'email': _email, 'name': name, 'refresh': _refreshToken}),
            flush: true);
      }
    } on FileSystemException {
      // The user logs in again next time.
    }
  }

  void _setTokens(Map<String, dynamic> r) {
    _idToken = (r['idToken'] ?? r['id_token']) as String?;
    _refreshToken = (r['refreshToken'] ?? r['refresh_token'] ?? _refreshToken) as String?;
    final secs = int.tryParse('${r['expiresIn'] ?? r['expires_in'] ?? '3600'}') ?? 3600;
    _expires = DateTime.now().add(Duration(seconds: secs - 120));
    _uid = (r['localId'] ?? r['user_id'] ?? _uid) as String?;
    _email = (r['email'] ?? _email) as String?;
  }

  /// A valid ID token, refreshed when it is about to expire.
  Future<String> _token() async {
    if (_uid == null || _refreshToken == null) throw ApiException('Please log in.', status: 401);
    if (_idToken != null && DateTime.now().isBefore(_expires)) return _idToken!;
    final r = await _send('POST', 'https://securetoken.googleapis.com/v1/token?key=$_key',
        form: 'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(_refreshToken!)}');
    _setTokens(r);
    return _idToken!;
  }

  /// One HTTP request; returns the decoded JSON body.
  Future<Map<String, dynamic>> _send(String method, String url,
      {Object? json, String? form, String? token, bool allowNotFound = false}) async {
    final HttpClientRequest req;
    try {
      req = await _http.openUrl(method, Uri.parse(url));
    } on SocketException {
      throw ApiException('Cannot reach the internet. Check your connection and try again.');
    } on HandshakeException {
      throw ApiException('Cannot reach the internet. Check your connection and try again.');
    }
    req.headers.set('X-Android-Package', 'com.example.nutrilens');
    if (token != null) req.headers.set('Authorization', 'Bearer $token');
    if (json != null) {
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(json)));
    } else if (form != null) {
      req.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
      req.add(utf8.encode(form));
    }
    final HttpClientResponse res;
    final String text;
    try {
      res = await req.close();
      text = await res.transform(utf8.decoder).join();
    } on SocketException {
      throw ApiException('Cannot reach the internet. Check your connection and try again.');
    } on HttpException {
      throw ApiException('Cannot reach the internet. Check your connection and try again.');
    }
    final body = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    if (res.statusCode == 404 && allowNotFound) return {};
    if (res.statusCode >= 400) {
      final err = body is Map ? body['error'] : null;
      final msg = err is Map ? '${err['message'] ?? ''}' : '$err';
      throw _ServerError(res.statusCode, msg);
    }
    if (body is List) return {'list': body};
    return body as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _authCall(String action, Map<String, dynamic> body) =>
      _send('POST', 'https://identitytoolkit.googleapis.com/v1/accounts:$action?key=$_key', json: body);

  // ---- Firestore REST helpers ----

  static Map<String, dynamic> _enc(Object? v) {
    if (v == null) return {'nullValue': null};
    if (v is bool) return {'booleanValue': v};
    if (v is int) return {'integerValue': '$v'};
    if (v is num) return {'doubleValue': v};
    if (v is String) return {'stringValue': v};
    if (v is Uint8List) return {'bytesValue': base64Encode(v)};
    if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
    if (v is List) return {'arrayValue': {'values': v.map(_enc).toList()}};
    if (v is Map<String, dynamic>) return {'mapValue': {'fields': v.map((k, x) => MapEntry(k, _enc(x)))}};
    throw ArgumentError('Cannot store $v');
  }

  static Object? _dec(Map<String, dynamic> v) {
    if (v.containsKey('stringValue')) return v['stringValue'];
    if (v.containsKey('integerValue')) return int.parse('${v['integerValue']}');
    if (v.containsKey('doubleValue')) return (v['doubleValue'] as num).toDouble();
    if (v.containsKey('booleanValue')) return v['booleanValue'];
    if (v.containsKey('bytesValue')) return base64Decode(v['bytesValue'] as String);
    if (v.containsKey('timestampValue')) return DateTime.parse(v['timestampValue'] as String).toLocal();
    if (v.containsKey('arrayValue')) {
      return ((v['arrayValue']['values'] as List?) ?? []).map((x) => _dec(x as Map<String, dynamic>)).toList();
    }
    if (v.containsKey('mapValue')) return _fields(v['mapValue'] as Map<String, dynamic>);
    return null;
  }

  static Map<String, dynamic> _fields(Map<String, dynamic> doc) =>
      ((doc['fields'] as Map<String, dynamic>?) ?? {}).map((k, v) => MapEntry(k, _dec(v as Map<String, dynamic>)));

  /// A document's fields, or null when it does not exist.
  Future<Map<String, dynamic>?> _get(String path) async {
    final d = await _send('GET', '$_docs/$path', token: await _token(), allowNotFound: true);
    return d.isEmpty ? null : _fields(d);
  }

  /// Writes documents in one commit. With [merge], only the given fields change.
  Future<void> _write(List<(String path, Map<String, dynamic> data, {bool merge, List<String> serverTime})> docs) async {
    await _send('POST', '$_docs:commit', token: await _token(), json: {
      'writes': [
        for (final d in docs)
          {
            'update': {'name': _docName(d.$1), 'fields': d.$2.map((k, v) => MapEntry(k, _enc(v)))},
            if (d.merge) 'updateMask': {'fieldPaths': d.$2.keys.toList()},
            if (d.serverTime.isNotEmpty)
              'updateTransforms': [
                for (final f in d.serverTime) {'fieldPath': f, 'setToServerValue': 'REQUEST_TIME'}
              ],
          }
      ]
    });
  }

  static final _rand = Random.secure();
  static String newId() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(20, (_) => chars[_rand.nextInt(chars.length)]).join();
  }

  // ---- Errors ----

  Future<T> _run<T>(Future<T> Function() f) async {
    try {
      return await f().timeout(const Duration(seconds: 25));
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The connection is slow. Please try again.');
    } on _ServerError catch (e) {
      throw _serverError(e);
    } on FormatException {
      throw ApiException('Something went wrong. Please try again.');
    }
  }

  ApiException _serverError(_ServerError e) {
    final code = e.message.split(' ').first;
    switch (code) {
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'INVALID_PASSWORD':
      case 'EMAIL_NOT_FOUND':
      case 'USER_DISABLED':
        return ApiException('Incorrect email or password.', status: 401);
      case 'INVALID_EMAIL':
        return ApiException('Please correct the highlighted fields.', fields: {'email': 'Enter a valid email address.'});
      case 'EMAIL_EXISTS':
        return ApiException('This email address is already registered.',
            status: 409, fields: {'email': 'This email address is already registered.'});
      case 'WEAK_PASSWORD':
        return ApiException('Please correct the highlighted fields.', fields: {'password': 'Password must be 8 to 128 characters.'});
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return ApiException('Too many attempts. Please try again later.', status: 429);
      case 'TOKEN_EXPIRED':
      case 'INVALID_REFRESH_TOKEN':
      case 'INVALID_ID_TOKEN':
      case 'USER_NOT_FOUND':
      case 'CREDENTIAL_TOO_OLD_LOGIN_AGAIN':
        return ApiException('Please log in.', status: 401);
    }
    if (e.status == 401 || e.status == 403) return ApiException('Please log in.', status: 401);
    return ApiException('Something went wrong. Please try again.');
  }

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  // UC-01
  Future<void> register(String userName, String email, String password) => _run(() async {
        final n = userName.trim(), e = email.trim().toLowerCase();
        final fields = <String, String>{};
        if (n.isEmpty || n.length > 100) fields['name'] = 'Enter your name.';
        if (e.length > 254 || !_emailPattern.hasMatch(e)) fields['email'] = 'Enter a valid email address.';
        if (password.length < 8 || password.length > 128) fields['password'] = 'Password must be 8 to 128 characters.';
        if (fields.isNotEmpty) throw ApiException('Please correct the highlighted fields.', fields: fields);
        _setTokens(await _authCall('signUp', {'email': e, 'password': password, 'returnSecureToken': true}));
        await _authCall('update', {'idToken': _idToken, 'displayName': n, 'returnSecureToken': false});
        name = n;
        await _write([
          ('users/$_uid', {'user_id': _uid, 'name': n, 'email': e}, merge: false, serverTime: ['created_at'])
        ]);
        await _saveSession();
        unawaited(_backendPost('/api/mail/welcome', const {}, idToken: _idToken));
      });

  // UC-02
  Future<void> login(String email, String password) => _run(() async {
        final e = email.trim().toLowerCase();
        if (e.isEmpty || password.isEmpty) throw ApiException('Incorrect email or password.', status: 401);
        final r = await _authCall('signInWithPassword', {'email': e, 'password': password, 'returnSecureToken': true});
        _setTokens(r);
        name = r['displayName'] as String?;
        if (name == null || name!.isEmpty) name = (await _get('users/$_uid'))?['name'] as String?;
        await _saveSession();
      });

  /// Continue with Google. Not in the document; added on the user's request
  /// (2026-12-04). Needs the Google provider on in Firebase and the app's
  /// SHA-1 added there, then a fresh google-services.json.
  Future<bool> loginWithGoogle() => _run(() async {
        final GoogleSignInAccount account;
        try {
          await (_googleReady ??= GoogleSignIn.instance.initialize());
          account = await GoogleSignIn.instance.authenticate();
        } on GoogleSignInException catch (x) {
          if (x.code == GoogleSignInExceptionCode.canceled) return false;
          throw ApiException('Google sign-in is not available right now.');
        }
        final idToken = account.authentication.idToken;
        if (idToken == null) throw ApiException('Google sign-in is not available right now.');
        final r = await _authCall('signInWithIdp', {
          'postBody': 'id_token=$idToken&providerId=google.com',
          'requestUri': 'http://localhost',
          'returnSecureToken': true,
          'returnIdpCredential': true,
        });
        _setTokens(r);
        final n = (r['displayName'] as String?) ?? account.displayName ?? account.email.split('@').first;
        name = n;
        if (await _get('users/$_uid') == null) {
          await _write([
            ('users/$_uid', {'user_id': _uid, 'name': n, 'email': account.email.toLowerCase()},
                merge: false, serverTime: ['created_at'])
          ]);
          unawaited(_backendPost('/api/mail/welcome', const {}, idToken: _idToken));
        }
        await _saveSession();
        return true;
      });
  Future<void>? _googleReady;

  // UC-02, 2a
  Future<void> resetPassword(String email) => _run(() async {
        final e = email.trim().toLowerCase();
        if (e.isEmpty) throw ApiException('Enter your email address.');
        if (await _backendReset(e)) return;
        try {
          await _authCall('sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': e});
        } on _ServerError catch (x) {
          if (x.message.startsWith('INVALID_EMAIL')) throw ApiException('Enter a valid email address.');
          if (!x.message.startsWith('EMAIL_NOT_FOUND')) rethrow;
        }
      });

  /// The backend sends the reset email with a button (backend/src/mail.js).
  /// False when the backend cannot be reached, so Firebase's own email is used.
  Future<bool> _backendReset(String email) => _backendPost('/api/auth/reset-password', {'email': email});

  /// Posts to the laptop backend. True on success; false when it cannot be
  /// reached or has no email set up, so the caller can fall back to Firebase.
  Future<bool> _backendPost(String path, Map<String, Object?> data, {String? idToken}) async {
    final base = baseUrl.isNotEmpty ? baseUrl : await _findBackend();
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
      final req = await client.postUrl(Uri.parse('$base$path'));
      req.headers.contentType = ContentType.json;
      if (idToken != null) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.write(jsonEncode(data));
      final res = await req.close().timeout(const Duration(seconds: 20));
      final text = await res.transform(utf8.decoder).join();
      client.close();
      if (res.statusCode == 204) return true;
      if (res.statusCode == 400 || res.statusCode == 409 || res.statusCode == 429) {
        throw ApiException((jsonDecode(text) as Map)['error'] as String? ?? 'Please try again.');
      }
      return false;
    } on ApiException {
      rethrow;
    } on Object {
      return false;
    }
  }

  /// Finds the laptop running the backend on whatever Wi-Fi both are on:
  /// broadcasts on UDP 41234 and the backend answers (backend/src/discovery.js).
  /// Falls back to 127.0.0.1 for a USB cable with `adb reverse tcp:3000 tcp:3000`.
  static const _fixedBackend = String.fromEnvironment('BACKEND');
  Future<String> _findBackend() async {
    if (_fixedBackend.isNotEmpty) return _fixedBackend;
    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0)..broadcastEnabled = true;
      final found = Completer<String>();
      sock.listen((ev) {
        final d = ev == RawSocketEvent.read ? sock!.receive() : null;
        final msg = d == null ? '' : utf8.decode(d.data, allowMalformed: true);
        if (msg.startsWith('NUTRILENS_HERE ') && !found.isCompleted) {
          found.complete('http://${d!.address.address}:${msg.substring(15).trim()}');
        }
      });
      final ask = utf8.encode('NUTRILENS_DISCOVER');
      for (var i = 0; i < 3 && !found.isCompleted; i++) {
        sock.send(ask, InternetAddress('255.255.255.255'), 41234);
        await Future.any([found.future, Future.delayed(const Duration(milliseconds: 500))]);
      }
      if (found.isCompleted) return await found.future;
    } on Object {
      // No Wi-Fi or broadcast blocked: try the USB route below.
    } finally {
      sock?.close();
    }
    return 'http://127.0.0.1:3000';
  }

  Future<void> logout() async {
    _uid = _email = _idToken = _refreshToken = null;
    name = null;
    cachedProfile = null;
    cachedAccount = null;
    cachedPhoto = null;
    cachedUploads = null;
    await _saveSession();
  }

  /// Null when the user has not set up a profile yet.
  Future<HealthProfile?> profile() => _run(() async {
        final d = await _get('health_profiles/$uid');
        return cachedProfile = d == null ? null : HealthProfile.fromJson(d);
      });

  static const _ranges = {'age': [10, 100], 'height_cm': [100, 250], 'weight_kg': [25, 300]};

  // UC-03
  Future<HealthProfile> saveProfile(HealthProfile p) => _run(() async {
        final j = p.toJson();
        final fields = <String, String>{};
        _ranges.forEach((f, r) {
          final v = j[f];
          if (v is! num || v < r[0] || v > r[1]) fields[f] = 'Enter a value from ${r[0]} to ${r[1]}.';
        });
        if (!fields.containsKey('age') && j['age'] is! int) fields['age'] = 'Enter a whole number.';
        if (!['Male', 'Female'].contains(p.gender)) fields['gender'] = 'Select a gender.';
        if (!['Vegetarian', 'Non-vegetarian'].contains(p.dietaryPreferences)) fields['dietary_preferences'] = 'Select a dietary preference.';
        if (!['Weight loss', 'Muscle gain'].contains(p.goal)) fields['goal'] = 'Select a goal.';
        if (fields.isNotEmpty) throw ApiException('Please correct the highlighted fields.', fields: fields);
        final data = {'profile_id': uid, 'user_id': uid, ...j};
        await _write([('health_profiles/$uid', data, merge: false, serverTime: <String>[])]);
        return cachedProfile = HealthProfile.fromJson(data);
      });

  /// UC-04, step 5. Only photos with food in them are uploaded; see [detectFood].
  /// Recognition (UC-05) belongs to a later stage.
  Future<String> uploadImage(File file) => _run(() async {
        final data = await FlutterImageCompress.compressWithFile(file.path, minWidth: 1024, minHeight: 1024, quality: 70);
        if (data == null) throw ApiException('Upload a JPEG or PNG photo.');
        final id = newId();
        await _write([
          ('food_image_files/$id', {'user_id': uid, 'data': data}, merge: false, serverTime: <String>[]),
          (
            'food_images/$id',
            {'image_id': id, 'user_id': uid, 'file_path': 'food_image_files/$id', 'is_food': true},
            merge: false,
            serverTime: ['captured_at']
          ),
        ]);
        cachedUploads = [Upload(DateTime.now(), data, true), ...?cachedUploads];
        _lastUpload = data;
        return id;
      });
  Uint8List? _lastUpload;

  /// The user's uploaded food photos, newest first. Shown on Home on the
  /// user's request; recognition and calories come in a later stage.
  Future<List<Upload>> uploads() => _run(() async {
        final r = await _send('POST', '$_docs:runQuery', token: await _token(), json: {
          'structuredQuery': {
            'from': [
              {'collectionId': 'food_images'}
            ],
            'where': {
              'fieldFilter': {
                'field': {'fieldPath': 'user_id'},
                'op': 'EQUAL',
                'value': {'stringValue': uid}
              }
            }
          }
        });
        final docs = [
          for (final row in (r['list'] as List? ?? []))
            if ((row as Map)['document'] != null) row['document'] as Map<String, dynamic>
        ];
        // Photo files are fetched together; the food check runs one at a time,
        // since ML Kit fails when several checks run at once.
        final files = await Future.wait(docs.map((doc) async {
          final id = (doc['name'] as String).split('/').last;
          try {
            return (await _get('food_image_files/$id'))?['data'] as Uint8List?;
          } on Object {
            return null;
          }
        }));
        final list = <Upload?>[];
        for (var i = 0; i < docs.length; i++) {
          final bytes = files[i];
          if (bytes == null) continue;
          final f = _fields(docs[i]);
          final id = (docs[i]['name'] as String).split('/').last;
          var isFood = f['is_food'] as bool? ?? _checked[id];
          if (isFood == null) {
            // Photos uploaded before the food check are checked now.
            try {
              final tmp = File('${Directory.systemTemp.path}/check-$id.jpg');
              await tmp.writeAsBytes(bytes);
              isFood = await detectFood(tmp.path);
              unawaited(tmp.delete());
            } on Object {
              isFood = false;
            }
            _checked[id] = isFood;
          }
          list.add(Upload(f['captured_at'] as DateTime? ?? DateTime.now(), bytes, isFood));
        }
        return cachedUploads = list.whereType<Upload>().toList()..sort((a, b) => b.at.compareTo(a.at));
      });

  Future<Account> account() => _run(() async {
        final d = await _get('users/$uid') ?? {};
        final n = d['name'] as String? ?? name ?? '';
        return cachedAccount = Account(n, _email ?? d['email'] as String? ?? '', d['photo_path'] != null);
      });

  /// Changing the email or the password needs [currentPassword]. A new email
  /// takes effect after the link Firebase sends to it is opened.
  Future<Account> updateAccount(String newName, String email, {String currentPassword = '', String newPassword = ''}) =>
      _run(() async {
        final n = newName.trim(), e = email.trim().toLowerCase();
        final fields = <String, String>{};
        if (n.isEmpty || n.length > 100) fields['name'] = 'Enter your name.';
        if (e.length > 254 || !_emailPattern.hasMatch(e)) fields['email'] = 'Enter a valid email address.';
        if (newPassword.isNotEmpty && (newPassword.length < 8 || newPassword.length > 128)) {
          fields['new_password'] = 'Password must be 8 to 128 characters.';
        }
        final emailChanged = e != _email;
        if ((emailChanged || newPassword.isNotEmpty) && currentPassword.isEmpty) {
          fields['current_password'] = 'Enter your current password to change email or password.';
        }
        if (fields.isNotEmpty) throw ApiException('Please correct the highlighted fields.', fields: fields);
        if (emailChanged || newPassword.isNotEmpty) {
          try {
            _setTokens(await _authCall(
                'signInWithPassword', {'email': _email, 'password': currentPassword, 'returnSecureToken': true}));
          } on _ServerError catch (x) {
            if (x.message.startsWith('INVALID_LOGIN_CREDENTIALS') || x.message.startsWith('INVALID_PASSWORD')) {
              throw ApiException('Please correct the highlighted fields.',
                  fields: {'current_password': 'Current password is incorrect.'});
            }
            rethrow;
          }
          if (newPassword.isNotEmpty) {
            _setTokens(await _authCall('update', {'idToken': _idToken, 'password': newPassword, 'returnSecureToken': true}));
            unawaited(_backendPost('/api/mail/password-changed', const {}, idToken: _idToken));
          }
          if (emailChanged && !await _backendPost('/api/mail/change-email', {'new_email': e}, idToken: _idToken)) {
            await _authCall('sendOobCode', {'requestType': 'VERIFY_AND_CHANGE_EMAIL', 'idToken': _idToken, 'newEmail': e});
          }
        }
        await _authCall('update', {'idToken': await _token(), 'displayName': n, 'returnSecureToken': false});
        await _write([('users/$uid', {'name': n}, merge: true, serverTime: <String>[])]);
        name = n;
        await _saveSession();
        final has = (await _get('users/$uid'))?['photo_path'] != null;
        return cachedAccount = Account(n, _email ?? e, has);
      });

  Future<Account> setPhoto(File file) => _run(() async {
        final data = await FlutterImageCompress.compressWithFile(file.path, minWidth: 400, minHeight: 400, quality: 80);
        if (data == null) throw ApiException('Upload a JPEG or PNG photo.');
        await _write([
          ('user_photos/$uid', {'user_id': uid, 'data': data}, merge: false, serverTime: <String>[]),
          ('users/$uid', {'photo_path': 'user_photos/$uid'}, merge: true, serverTime: <String>[]),
        ]);
        cachedPhoto = data;
        return account();
      });

  /// Removes the profile photo (user's request, 2026-12-08).
  Future<Account> removePhoto() => _run(() async {
        await _send('POST', '$_docs:commit', token: await _token(), json: {
          'writes': [
            {'delete': _docName('user_photos/$uid')},
            {
              // A field in the mask but not in the data is deleted.
              'update': {'name': _docName('users/$uid'), 'fields': <String, Object>{}},
              'updateMask': {'fieldPaths': ['photo_path']},
            },
          ]
        });
        cachedPhoto = null;
        return account();
      });

  /// The profile photo's bytes, or null when there is none.
  Future<Uint8List?> photo() async {
    try {
      return cachedPhoto = await _run(() async => (await _get('user_photos/$uid'))?['data'] as Uint8List?);
    } on Object {
      return cachedPhoto;
    }
  }
  // ---- Backend (laptop) for FR-05 to FR-15 ----

  String? _base;

  /// A call to the backend with the Firebase ID token. Returns decoded JSON.
  Future<Object?> _be(String method, String path, {Object? json, List<int>? bytes}) => _run(() async {
        _base ??= baseUrl.isNotEmpty ? baseUrl : await _findBackend();
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
        try {
          final req = await client.openUrl(method, Uri.parse('$_base$path'));
          req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${await _token()}');
          if (json != null) {
            req.headers.contentType = ContentType.json;
            req.add(utf8.encode(jsonEncode(json)));
          } else if (bytes != null) {
            req.headers.contentType = ContentType('image', 'jpeg');
            req.add(bytes);
          }
          final res = await req.close();
          final text = await res.transform(utf8.decoder).join();
          final data = text.isEmpty ? null : jsonDecode(text);
          if (res.statusCode >= 400) {
            final m = data is Map ? data : const {};
            throw ApiException(m['error'] as String? ?? 'Something went wrong. Please try again.',
                status: res.statusCode,
                fields: (m['fields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {});
          }
          return data;
        } on SocketException {
          _base = null;
          throw ApiException('Cannot reach the NutriLens server. Make sure the laptop is on and on the same Wi-Fi.');
        } on HttpException {
          _base = null;
          throw ApiException('Cannot reach the NutriLens server. Make sure the laptop is on and on the same Wi-Fi.');
        } finally {
          client.close();
        }
      });

  List<FoodItem>? _foods;

  /// UC-05, 5a: every food item, for the searchable list.
  Future<List<FoodItem>> foods() async {
    if (_foods != null) return _foods!;
    final list = [for (final f in (await _be('GET', '/api/foods') as List)) FoodItem.fromJson((f as Map).cast<String, dynamic>())];
    for (final f in list) {
      _nutrition[f.id] = f;
    }
    return _foods = list;
  }

  final _nutrition = <String, FoodItem>{};

  /// UC-07: an item's values per 100 g.
  Future<FoodItem> nutrition(String foodId) async => _nutrition[foodId] ??= FoodItem.fromJson(
      (await _be('GET', '/api/nutrition?food_id=${Uri.encodeQueryComponent(foodId)}&grams=100') as Map).cast<String, dynamic>());

  /// UC-05: sends the uploaded photo to the CNN through the backend.
  Future<Recognition> recognize(String imageId) async {
    final bytes = _lastUpload;
    if (bytes == null) throw ApiException('Please retake the photo.');
    final r = Recognition.fromJson((await _be('POST', '/api/recognize?image_id=$imageId', bytes: bytes) as Map).cast<String, dynamic>());
    for (final f in r.suggestions) {
      _nutrition[f.id] = f;
    }
    return r;
  }

  /// UC-08: saves the meal; returns any alerts it raised (UC-11). A retry sends
  /// the same [entryId], so the backend never stores the meal twice.
  Future<List<HealthAlert>> logMeal(
          {required FoodItem food, required double grams, required String mealType, required DateTime day, required String entryId, String? imageId}) async {
    final r = await _be('POST', '/api/meals', json: {
      'entry_id': entryId,
      'food_id': food.id,
      'portion_grams': grams.round(),
      'meal_type': mealType,
      'date': dayKey(day),
      'image_id': ?imageId,
    }) as Map;
    final list = [for (final a in (r['alerts'] as List)) HealthAlert.fromJson((a as Map).cast<String, dynamic>())];
    unreadAlerts += list.length;
    mealsSaved.value++;
    return list;
  }

  /// FR-11: the day's meals and totals.
  Future<DayLog> day(DateTime d) async =>
      DayLog.fromJson((await _be('GET', '/api/meals?date=${dayKey(d)}') as Map).cast<String, dynamic>());

  /// FR-12, UC-09: totals per day for the last week or month.
  Future<History> history({bool month = false}) async => History.fromJson(
      (await _be('GET', '/api/history?period=${month ? 'month' : 'week'}&end=${dayKey(DateTime.now())}') as Map)
          .cast<String, dynamic>());

  /// FR-13, UC-10. The second value is true when only general guidance is given.
  Future<(List<Recommendation>, bool)> recommendations() async {
    final r = await _be('GET', '/api/recommendations?date=${dayKey(DateTime.now())}') as Map;
    return (
      [for (final x in (r['recommendations'] as List)) Recommendation((x as Map)['category'] as String, x['message'] as String)],
      r['general'] as bool? ?? false
    );
  }

  int unreadAlerts = 0;

  /// Counts saved meals, so Home refreshes whichever screen saved one.
  final mealsSaved = ValueNotifier<int>(0);

  /// UC-11: the user's alerts, newest first.
  Future<List<HealthAlert>> alerts() async {
    final list = [for (final a in (await _be('GET', '/api/alerts') as List)) HealthAlert.fromJson((a as Map).cast<String, dynamic>())];
    unreadAlerts = list.where((a) => !a.read).length;
    return list;
  }

  Future<void> markRead(HealthAlert a) async {
    if (a.read) return;
    await _be('POST', '/api/alerts/read', json: {'alert_id': a.id});
    a.read = true;
    if (unreadAlerts > 0) unreadAlerts--;
  }
}

class _ServerError implements Exception {
  _ServerError(this.status, this.message);

  final int status;
  final String message;
}
