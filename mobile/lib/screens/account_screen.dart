import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'change_password_screen.dart';
import 'profile_screen.dart';

/// Account details: photo, name, email and password. Not in the document;
/// added on the user's request (2026-12-04).
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.api});

  final Api api;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _current = TextEditingController();
  Account? _account;
  Uint8List? _photo;
  bool _busy = false, _photoBusy = false, _shown = false;
  Map<String, String> _fields = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.api.cachedAccount;
    if (a != null) {
      _account = a;
      _photo = widget.api.cachedPhoto;
      _name.text = a.name;
      _email.text = a.email;
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _current]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final a = await widget.api.account();
      final photo = a.hasPhoto ? await widget.api.photo() : null;
      if (!mounted) return;
      setState(() {
        _account = a;
        _photo = photo;
        _name.text = a.name;
        _email.text = a.email;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, maxHeight: 800, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() => _photoBusy = true);
    try {
      final file = File(picked.path);
      await widget.api.setPhoto(file);
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
      if (mounted) showMessage(context, 'Photo updated.');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _fields = {};
      _error = null;
    });
    try {
      final a = await widget.api.updateAccount(_name.text, _email.text,
          currentPassword: _current.text);
      if (!mounted) return;
      _current.clear();
      setState(() => _account = a);
      showMessage(context, 'Account saved.');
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

  Widget _avatar() {
    final name = _account?.name ?? widget.api.name ?? '';
    return Center(
      child: Semantics(
        button: true,
        label: 'Change profile photo',
        child: GestureDetector(
          onTap: _photoBusy ? null : _pickPhoto,
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFFC9F2D8), Color(0xFF5FCF8E)]),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: cardShadow,
                image: _photo == null ? null : DecorationImage(image: MemoryImage(_photo!), fit: BoxFit.cover),
              ),
              alignment: Alignment.center,
              child: _photoBusy
                  ? const CircularProgressIndicator(color: Colors.white)
                  : _photo == null
                      ? Text((name.isEmpty ? 'N' : name[0]).toUpperCase(), style: display(42, color: Colors.white))
                      : null,
            ),
            Positioned(
              right: -2,
              bottom: 2,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: accentGradient,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 18),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _field(String id, String label, TextEditingController c, IconData icon,
          {bool hide = false, TextInputType? type, String? hint}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: LabeledField(
          label: label,
          child: TextField(
            key: Key('account-$id'),
            controller: c,
            obscureText: hide && !_shown,
            keyboardType: type,
            onChanged: id == 'email' ? (_) => setState(() {}) : null,
            autocorrect: false,
            style: body(16, weight: 600),
            decoration: fieldDecoration(_fields[id],
                hint: hint ?? label,
                icon: icon,
                suffix: hide ? passwordToggle(_shown, () => setState(() => _shown = !_shown)) : null),
          ),
        ),
      );

  Widget _tile(IconData icon, String title, String sub, VoidCallback tap) => CardBox(
        padding: EdgeInsets.zero,
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          leading: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: peach, shape: BoxShape.circle),
            child: Icon(icon, color: greenText),
          ),
          title: Text(title, style: body(15, weight: 800)),
          subtitle: Text(sub, style: body(13, color: muted)),
          trailing: const Icon(Icons.chevron_right, color: muted),
          onTap: tap,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: _account == null
              ? Center(
                  child: _error == null
                      ? const CircularProgressIndicator(color: green)
                      : Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(_error!, textAlign: TextAlign.center, style: body(15, color: muted, weight: 600)),
                            const SizedBox(height: 16),
                            SizedBox(width: 180, child: PillButton(label: 'Try again', icon: Icons.refresh, onPressed: _load)),
                          ]),
                        ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                  children: [
                    Row(children: [
                      RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                      const SizedBox(width: 14),
                      Text('My ', style: display(26)),
                      GradientText('account', style: display(26)),
                    ]),
                    const SizedBox(height: 22),
                    SlideIn(child: _avatar()),
                    const SizedBox(height: 8),
                    Center(child: Text('Tap the photo to change it', style: body(13, color: muted, weight: 600))),
                    const SizedBox(height: 22),
                    SlideIn(
                      order: 1,
                      child: CardBox(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('Details', style: body(16, weight: 800)),
                          const SizedBox(height: 14),
                          _field('name', 'Full name', _name, Icons.person_outline),
                          _field('email', 'Email', _email, Icons.mail_outline, type: TextInputType.emailAddress),
                          // Changing the email needs the current password.
                          if (_account != null && _email.text.trim().toLowerCase() != _account!.email)
                            _field('current_password', 'Current password', _current, Icons.lock_outline,
                                hide: true, hint: 'Needed to change the email'),
                          if (_error != null) ErrorLine(_error!),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SlideIn(order: 2, child: PillButton(label: 'Save', onPressed: _save, busy: _busy)),
                    const SizedBox(height: 12),
                    SlideIn(
                      order: 3,
                      child: _tile(Icons.lock_outline, 'Change password', 'Current and new password', () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => ChangePasswordScreen(api: widget.api, account: _account!)))),
                    ),
                    const SizedBox(height: 12),
                    SlideIn(
                      order: 4,
                      child: CardBox(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(color: peach, shape: BoxShape.circle),
                            child: const Icon(Icons.monitor_heart_outlined, color: greenText),
                          ),
                          title: Text('Health profile', style: body(15, weight: 800)),
                          subtitle: Text('Age, height, weight, goal', style: body(13, color: muted)),
                          trailing: const Icon(Icons.chevron_right, color: muted),
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => ProfileScreen(api: widget.api))),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
