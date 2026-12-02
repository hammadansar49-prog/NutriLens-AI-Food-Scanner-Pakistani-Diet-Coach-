import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'profile_screen.dart';

/// UC-01 (Version 2 design).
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
  bool _busy = false;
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

  Widget _field(int order, String id, String label, TextEditingController c, {bool hide = false, TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 26),
        child: SlideIn(
          order: order,
          child: LabeledField(
            label: label,
            child: TextField(
              key: Key(id),
              controller: c,
              obscureText: hide,
              keyboardType: type,
              autocorrect: false,
              style: body(18, weight: 500),
              decoration: fieldDecoration(_fields[id], hint: id == 'email' ? 'user@example.com' : label),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              height: 232,
              decoration: const BoxDecoration(gradient: heroGradient),
              child: Stack(children: [
                Positioned(
                  left: 14,
                  top: 28,
                  child: IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
                Positioned(left: 28, bottom: 22, child: SlideIn(child: Text('Sign Up', style: display(58)))),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 36, 28, 34),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _field(1, 'name', 'Name', _name),
                  _field(2, 'email', 'Email', _email, type: TextInputType.emailAddress),
                  _field(3, 'password', 'Password', _password, hide: true),
                  if (_error != null) ErrorLine(_error!),
                  const Spacer(),
                  SweepButton(label: 'Sign Up', onPressed: _signUp, busy: _busy),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
