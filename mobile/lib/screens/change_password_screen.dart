import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// Change password, opened from the account screen. Not in the document;
/// added on the user's request (2026-12-04).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.api, required this.account});

  final Api api;
  final Account account;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _busy = false, _shown = false;
  Map<String, String> _fields = {};
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final fields = <String, String>{};
    if (_current.text.isEmpty) fields['current_password'] = 'Enter your current password.';
    if (_next.text.isEmpty) fields['new_password'] = 'Enter a new password.';
    if (fields.isNotEmpty) return setState(() => _fields = fields);
    setState(() {
      _busy = true;
      _fields = {};
      _error = null;
    });
    try {
      await widget.api.updateAccount(widget.account.name, widget.account.email,
          currentPassword: _current.text, newPassword: _next.text);
      if (!mounted) return;
      showMessage(context, 'Password changed.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() {
        _fields = e.fields;
        _error = e.fields.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String id, String label, TextEditingController c, IconData icon, {String? hint}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: LabeledField(
          label: label,
          child: TextField(
            key: Key('password-$id'),
            controller: c,
            obscureText: !_shown,
            autocorrect: false,
            style: body(16, weight: 600),
            decoration: fieldDecoration(_fields[id],
                hint: hint ?? label, icon: icon, suffix: passwordToggle(_shown, () => setState(() => _shown = !_shown))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: GlowBackground(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), children: [
              Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Change ', style: display(26)),
                GradientText('password', style: display(26)),
              ]),
              const SizedBox(height: 22),
              SlideIn(
                child: CardBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _field('current_password', 'Current password', _current, Icons.lock_outline),
                    _field('new_password', 'New password', _next, Icons.lock_reset_outlined, hint: '8 characters or more'),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordScreen(api: widget.api, email: widget.account.email))),
                        child: Text('Forgot password?', style: body(14, color: greenText, weight: 700)),
                      ),
                    ),
                    if (_error != null) ErrorLine(_error!),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              SlideIn(order: 1, child: PillButton(label: 'Save password', onPressed: _save, busy: _busy)),
            ]),
          ),
        ),
      );
}

/// UC-02, 2a: a reset link is sent to the email address.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.api, this.email = ''});

  final Api api;
  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  bool _busy = false, _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.resetPassword(_email.text);
      if (mounted) setState(() => _sent = true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: GlowBackground(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), children: [
              Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Forgot ', style: display(26)),
                GradientText('password', style: display(26)),
              ]),
              const SizedBox(height: 22),
              SlideIn(
                child: CardBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Enter your email. We will send you a link to set a new password.',
                        style: body(14, color: muted).copyWith(height: 1.5)),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: 'Email',
                      child: TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        style: body(16, weight: 600),
                        decoration: fieldDecoration(null, hint: 'Email', icon: Icons.mail_outline),
                      ),
                    ),
                    if (_error != null) ...[const SizedBox(height: 10), ErrorLine(_error!)],
                    if (_sent) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: peach, borderRadius: BorderRadius.circular(18)),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Icon(Icons.mark_email_read_outlined, color: greenText),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                'If this email is registered, a reset link has been sent. It can take a few minutes. Please also check your Spam or Junk folder. Open the email, tap the link and set your new password.',
                                style: body(13, color: greenText, weight: 600).copyWith(height: 1.45)),
                          ),
                        ]),
                      ),
                    ],
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              SlideIn(order: 1, child: PillButton(label: _sent ? 'Send again' : 'Send reset link', onPressed: _send, busy: _busy)),
            ]),
          ),
        ),
      );
}

/// Change email, opened from the account screen. Not in the document; added on
/// the user's request (2026-12-07). The current password is needed.
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key, required this.api, required this.account});

  final Api api;
  final Account account;

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _email = TextEditingController();
  final _current = TextEditingController();
  bool _busy = false, _shown = false;
  Map<String, String> _fields = {};
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _current.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final email = _email.text.trim();
    final fields = <String, String>{};
    if (email.isEmpty) fields['email'] = 'Enter the new email.';
    if (email.toLowerCase() == widget.account.email) fields['email'] = 'This is already your email.';
    if (_current.text.isEmpty) fields['current_password'] = 'Enter your current password.';
    if (fields.isNotEmpty) return setState(() => _fields = fields);
    setState(() {
      _busy = true;
      _fields = {};
      _error = null;
    });
    try {
      final a = await widget.api.updateAccount(widget.account.name, email, currentPassword: _current.text);
      if (!mounted) return;
      showMessage(context, 'Email change saved. Please check your new inbox to confirm it.');
      Navigator.of(context).pop(a);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() {
        _fields = e.fields;
        _error = e.fields.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: GlowBackground(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), children: [
              Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                Text('Change ', style: display(26)),
                GradientText('email', style: display(26)),
              ]),
              const SizedBox(height: 22),
              SlideIn(
                child: CardBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Current email: ${widget.account.email}', style: body(14, color: muted, weight: 600)),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: LabeledField(
                        label: 'New email',
                        child: TextField(
                          key: const Key('email-new'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          style: body(16, weight: 600),
                          decoration: fieldDecoration(_fields['email'], hint: 'New email', icon: Icons.mail_outline),
                        ),
                      ),
                    ),
                    LabeledField(
                      label: 'Current password',
                      child: TextField(
                        key: const Key('email-password'),
                        controller: _current,
                        obscureText: !_shown,
                        autocorrect: false,
                        style: body(16, weight: 600),
                        decoration: fieldDecoration(_fields['current_password'],
                            hint: 'Needed to change the email',
                            icon: Icons.lock_outline,
                            suffix: passwordToggle(_shown, () => setState(() => _shown = !_shown))),
                      ),
                    ),
                    if (_error != null) ...[const SizedBox(height: 10), ErrorLine(_error!)],
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              SlideIn(order: 1, child: PillButton(label: 'Save email', onPressed: _save, busy: _busy)),
            ]),
          ),
        ),
      );
}
