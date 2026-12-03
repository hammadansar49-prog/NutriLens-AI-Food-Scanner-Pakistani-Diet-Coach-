import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'profile_screen.dart';

/// UC-01.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, required this.api});

  final Api api;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false, _shown = false;
  String? _error;
  Map<String, String> _fields = {};

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    setState(() {
      _busy = true;
      _error = null;
      _fields = {};
    });
    try {
      await widget.api.register(_name.text, _email.text, _password.text);
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => ProfileScreen(api: widget.api)), (_) => false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _fields = e.fields;
          _error = e.fields.isEmpty ? e.message : null;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(int order, String id, String label, TextEditingController c, IconData icon,
          {bool hide = false, TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SlideIn(
          order: order,
          child: LabeledField(
            label: label,
            child: TextField(
              key: Key(id),
              controller: c,
              obscureText: hide && !_shown,
              keyboardType: type,
              autocorrect: false,
              style: body(16, weight: 600),
              decoration: fieldDecoration(_fields[id],
                  hint: id == 'email' ? 'user@example.com' : id == 'name' ? 'Your name' : label,
                  icon: icon,
                  suffix: hide ? passwordToggle(_shown, () => setState(() => _shown = !_shown)) : null),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: CustomScrollView(slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                  ),
                  const SizedBox(height: 20),
                  SlideIn(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Create your', style: display(32)),
                      GradientText('account', style: display(32)),
                      const SizedBox(height: 6),
                      Text('It takes less than a minute.', style: body(15, color: muted)),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  _field(1, 'name', 'Full name', _name, Icons.person_outline),
                  _field(2, 'email', 'Email', _email, Icons.mail_outline, type: TextInputType.emailAddress),
                  _field(3, 'password', 'Password', _password, Icons.lock_outline, hide: true),
                  if (_error != null) ErrorLine(_error!),
                  const Spacer(),
                  const SizedBox(height: 16),
                  SlideIn(order: 4, child: PillButton(label: 'Sign Up', onPressed: _signUp, busy: _busy)),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Already have an account?', style: body(14, color: muted)),
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Log In', style: body(14, weight: 800))),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
