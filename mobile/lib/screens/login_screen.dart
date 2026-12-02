import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';
import 'sign_up_screen.dart';

/// UC-02 (Figure 4.2a, Version 2 design).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api});

  final Api api;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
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
      // The home dashboard is not part of the 40% stage, so login opens the
      // profile when it is missing and the scan screen otherwise.
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => profile == null ? ProfileScreen(api: widget.api) : ScanScreen(api: widget.api),
      ));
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
      backgroundColor: Colors.white,
      body: CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _Hero(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 26, 28, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
                        style: body(18, weight: 500),
                        decoration: fieldDecoration(null, hint: 'user@example.com'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SlideIn(
                    order: 2,
                    child: LabeledField(
                      label: 'Password',
                      child: TextField(
                        key: const Key('password'),
                        controller: _password,
                        obscureText: true,
                        onSubmitted: (_) => _busy ? null : _logIn(),
                        style: body(18, weight: 500),
                        decoration: fieldDecoration(null, hint: 'Password'),
                      ),
                    ),
                  ),
                  if (_error != null) ErrorLine(_error!),
                  const SizedBox(height: 26),
                  SweepButton(label: 'Log In', onPressed: _logIn, busy: _busy),
                  const Spacer(),
                  Wrap(alignment: WrapAlignment.spaceBetween, children: [
                    TextButton(
                      onPressed: _busy ? null : _resetPassword,
                      child: Text('Forgot password?', style: body(15, weight: 600).copyWith(decoration: TextDecoration.underline)),
                    ),
                    TextButton(
                      key: const Key('toSignUp'),
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => SignUpScreen(api: widget.api))),
                      child: Text('Sign Up', style: body(15, color: chilliText, weight: 700)),
                    ),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Hero extends StatefulWidget {
  const _Hero();

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _spin.stop() : _spin.repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 388,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(gradient: heroGradient),
      child: Stack(children: [
        const Positioned(
          right: -120,
          top: -70,
          child: SizedBox.square(dimension: 350, child: DecoratedBox(decoration: BoxDecoration(color: haldi, shape: BoxShape.circle))),
        ),
        Positioned(
          right: -84,
          top: -34,
          child: RotationTransition(
            turns: _spin,
            child: Image.asset('assets/plate.png', width: 290, height: 290, excludeFromSemantics: true),
          ),
        ),
        Positioned(left: 26, bottom: 88, child: SlideIn(child: Text('Nutri\nLens', style: display(60).copyWith(height: .95)))),
        Positioned(
          left: 28,
          bottom: 26,
          child: SlideIn(order: 1, child: Text('AI Food Scanner and\nPakistani Diet Coach', style: body(17, color: Colors.white))),
        ),
      ]),
    );
  }
}
