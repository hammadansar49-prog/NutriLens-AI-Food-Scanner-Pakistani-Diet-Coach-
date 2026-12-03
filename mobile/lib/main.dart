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
        builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: child!),
        // Firebase keeps the login, so a signed-in user opens Home.
        home: api.signedIn
            ? HomeScreen(api: api)
            : api.onboarded
                ? LoginScreen(api: api)
                : OnboardingScreen(api: api),
      );
}
