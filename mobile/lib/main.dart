import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The screens are designed for a phone held upright.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Only reads the project settings from google-services.json.
  await Firebase.initializeApp();
  final api = Api();
  await api.restore();
  runApp(NutriLensApp(api: api));
}

class NutriLensApp extends StatelessWidget {
  const NutriLensApp({super.key, required this.api});

  final Api api;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NutriLens',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green, error: errorText),
          fontFamily: 'Plus Jakarta Sans',
          scaffoldBackgroundColor: page,
        ),
        // Screens are light, so the status bar icons are dark.
        // Compact: everything is drawn 12% smaller, like the design boards.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: _Compact(child: child!)),
        // Firebase keeps the login, so a signed-in user opens Home.
        home: api.signedIn
            ? HomeScreen(api: api)
            : api.onboarded
                ? LoginScreen(api: api)
                : OnboardingScreen(api: api),
      );
}

/// Lays the app out on a 12% larger logical screen and scales it down to fit,
/// so text, buttons and cards all look smaller and more screen fits at once.
class _Compact extends StatelessWidget {
  const _Compact({required this.child});

  final Widget child;
  static const _scale = .88;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size / _scale;
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: MediaQuery(
          data: mq.copyWith(
            size: size,
            padding: mq.padding / _scale,
            viewPadding: mq.viewPadding / _scale,
            viewInsets: mq.viewInsets / _scale,
            systemGestureInsets: mq.systemGestureInsets / _scale,
          ),
          child: child,
        ),
      ),
    );
  }
}
