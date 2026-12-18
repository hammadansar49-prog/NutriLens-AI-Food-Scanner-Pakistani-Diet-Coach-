// Usability and portability (Chapter 3, non-functional requirements): the
// screens must fit small, normal and large phones without overflowing.
// Run: flutter test test/screen_sizes_test.dart
//
// Without a signed-in account only the screens before log in can be drawn
// here; the others open the login screen.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutrilens/api.dart';
import 'package:nutrilens/screens/login_screen.dart';
import 'package:nutrilens/screens/onboarding_screen.dart';
import 'package:nutrilens/screens/sign_up_screen.dart';
import 'package:nutrilens/ui.dart';

const sizes = {
  'small 320x568': Size(320, 568),
  'normal 360x800': Size(360, 800),
  'large 430x932': Size(430, 932),
};

Future<void> loadFont() async {
  // The real font, so text has its real width (tests otherwise use a wide test font).
  final loader = FontLoader('Plus Jakarta Sans')..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'));
  await loader.load();
}

Widget app(Widget home) => MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green, error: errorText),
        fontFamily: 'Plus Jakarta Sans',
        scaffoldBackgroundColor: page,
      ),
      home: home,
    );

void main() {
  setUpAll(loadFont);
  final api = Api('http://127.0.0.1:1');
  final screens = <String, Widget Function()>{
    'Onboarding': () => OnboardingScreen(api: api),
    'Log in': () => LoginScreen(api: api),
    'Sign up': () => SignUpScreen(api: api),
  };

  for (final s in sizes.entries) {
    for (final screen in screens.entries) {
      testWidgets('${screen.key} fits a ${s.key} phone', (tester) async {
        tester.view.physicalSize = s.value * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(app(screen.value()));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        // A RenderFlex overflow is reported as an exception and fails the test.
        expect(tester.takeException(), isNull);
      });
    }
  }
}
