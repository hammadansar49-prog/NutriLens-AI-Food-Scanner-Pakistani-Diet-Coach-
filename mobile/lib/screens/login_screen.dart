import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'profile_screen.dart';
import 'sign_up_screen.dart';

/// UC-02 (Figure 4.2a).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api});

  final Api api;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false, _shown = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.login(_email.text, _password.text);
      final profile = await widget.api.profile();
      if (!mounted) return;
      if (profile != null) return showHome(context, widget.api);
      await Navigator.of(context)
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => ProfileScreen(api: widget.api)));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.resetPassword(_email.text);
      if (mounted) showMessage(context, 'If this email is registered, a password reset link has been sent to it.');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: CustomScrollView(slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 270, child: Center(child: FoodPhoto(size: 220))),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
                    decoration: BoxDecoration(
                      color: const Color(0xC0FFFFFF),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: const Color(0xE6FFFFFF)),
                      boxShadow: const [BoxShadow(color: Color(0x0F111114), blurRadius: 40, offset: Offset(0, -10))],
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      SlideIn(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Welcome back', style: display(30)),
                          const SizedBox(height: 6),
                          Text('Log in to keep tracking your meals.', style: body(15, color: muted)),
                        ]),
                      ),
                      const SizedBox(height: 22),
                      SlideIn(
                        order: 1,
                        child: LabeledField(
                          label: 'Email',
                          child: TextField(
                            key: const Key('email'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            style: body(16, weight: 600),
                            decoration: fieldDecoration(null, hint: 'user@example.com', icon: Icons.mail_outline),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SlideIn(
                        order: 2,
                        child: LabeledField(
                          label: 'Password',
                          child: TextField(
                            key: const Key('password'),
                            controller: _password,
                            obscureText: !_shown,
                            onSubmitted: (_) => _busy ? null : _logIn(),
                            style: body(16, weight: 600),
                            decoration: fieldDecoration(null,
                                hint: 'Password',
                                icon: Icons.lock_outline,
                                suffix: passwordToggle(_shown, () => setState(() => _shown = !_shown))),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _busy ? null : _resetPassword,
                          child: Text('Forgot password?', style: body(14, color: greenText, weight: 700)),
                        ),
                      ),
                      if (_error != null) ErrorLine(_error!),
                      const SizedBox(height: 10),
                      SlideIn(order: 3, child: PillButton(label: 'Log In', onPressed: _logIn, busy: _busy)),
                      const Spacer(),
                      const SizedBox(height: 12),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('New to NutriLens?', style: body(14, color: muted)),
                        TextButton(
                          key: const Key('toSignUp'),
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => SignUpScreen(api: widget.api))),
                          child: Text('Sign Up', style: body(14, weight: 800)),
                        ),
                      ]),
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
