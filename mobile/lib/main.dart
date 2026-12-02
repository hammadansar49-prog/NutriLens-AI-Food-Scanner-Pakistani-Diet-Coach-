import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/login_screen.dart';
import 'ui.dart';

/// Pass the backend address with --dart-define=API_URL=https://host:port
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:3000');

void main() => runApp(NutriLensApp(api: Api(apiUrl)));

class NutriLensApp extends StatelessWidget {
  const NutriLensApp({super.key, required this.api});

  final Api api;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NutriLens',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: pine, primary: pine, error: chilli),
          fontFamily: 'Hanken Grotesk',
          scaffoldBackgroundColor: Colors.white,
        ),
        home: LoginScreen(api: api),
      );
}
