import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../api.dart';
import '../ui.dart';
import 'change_password_screen.dart';
import 'profile_screen.dart';

/// Account details: photo, name, email, password and log out (moved here from
/// the profile screen on the user's request, 2026-12-07). Not in the document;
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
    for (final c in [_name, _email]) {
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

  /// A short note, then the system popup asking for gallery (photos) access.
  Future<bool> _askGallery() async {
    Future<bool> explain(String title, String text, String action) async =>
        await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            icon: const Icon(Icons.photo_library_outlined, color: greenText, size: 34),
            title: Text(title, style: body(19, weight: 800)),
            content: Text(text, style: body(14, color: muted).copyWith(height: 1.45)),
            actions: [
              TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text('Not now', style: body(14, color: muted, weight: 700))),
              TextButton(onPressed: () => Navigator.of(c).pop(true), child: Text(action, style: body(14, color: greenText, weight: 800))),
            ],
          ),
        ) ??
        false;
    try {
      final s = await Permission.photos.status;
      if (s.isGranted || s.isLimited) return true;
      if (!mounted) return false;
      if (s.isPermanentlyDenied) {
        if (await explain('Gallery is off', 'Gallery permission is turned off for NutriLens. Open Settings and allow Photos to choose a profile picture.', 'Open Settings')) {
          await openAppSettings();
        }
        return false;
      }
      if (!await explain('Allow gallery', 'NutriLens needs access to your photos to set your profile picture. Please allow it on the next screen.', 'Continue')) {
        return false;
      }
      final r = await Permission.photos.request();
      return r.isGranted || r.isLimited;
    } on Object {
      return true; // No such permission on this device; the picker still works.
    }
  }

  /// Tapping the photo: with a photo, it opens big with a menu
  /// (change / remove); without one, the gallery opens.
  Future<void> _photoTap() async {
    if (_photo == null) return _pickPhoto();
    final choice = await Navigator.of(context).push<String>(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => _PhotoView(photo: _photo!),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
    if (!mounted) return;
    if (choice == 'change') await _pickPhoto();
    if (choice == 'remove') await _removePhoto();
  }

  Future<void> _removePhoto() async {
    setState(() => _photoBusy = true);
    try {
      final a = await widget.api.removePhoto();
      if (!mounted) return;
      setState(() {
        _account = a;
        _photo = null;
      });
      showMessage(context, 'Photo removed.');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (!await _askGallery() || !mounted) return;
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
      final a = await widget.api.updateAccount(_name.text, _account!.email);
      if (!mounted) return;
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

  Future<void> _changeEmail() async {
    final a = await Navigator.of(context)
        .push<Account>(MaterialPageRoute(builder: (_) => ChangeEmailScreen(api: widget.api, account: _account!)));
    if (a != null && mounted) {
      setState(() {
        _account = a;
        _email.text = a.email;
      });
    }
  }

  Future<void> _logOut() async {
    setState(() => _busy = true);
    try {
      await widget.api.logout();
      if (mounted) showLogin(context, widget.api);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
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
          onTap: _photoBusy ? null : _photoTap,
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
          {bool hide = false, TextInputType? type, String? hint, bool readOnly = false}) =>
      Padding(
        padding: EdgeInsets.only(bottom: readOnly ? 0 : 14),
        child: LabeledField(
          label: label,
          child: TextField(
            key: Key('account-$id'),
            controller: c,
            obscureText: hide && !_shown,
            readOnly: readOnly,
            keyboardType: type,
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
                          _field('email', 'Email', _email, Icons.mail_outline, readOnly: true),
                          // The email is changed on its own screen, like the password.
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              key: const Key('change-email'),
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: const Size(0, 30)),
                              onPressed: _changeEmail,
                              child: Text('Change email', style: body(13, color: greenText, weight: 700)),
                            ),
                          ),
                          if (_error != null) ErrorLine(_error!),
                        ]),
                      ),
                    ),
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
                    const SizedBox(height: 20),
                    SlideIn(
                      order: 5,
                      child: Center(
                        child: SizedBox(width: 170, child: PillButton(label: 'Save', onPressed: _save, busy: _busy)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Centered, so only the words are tappable, not the whole row.
                    Center(
                      child: TextButton.icon(
                        key: const Key('logout'),
                        onPressed: _busy ? null : _logOut,
                        icon: const Icon(Icons.logout, color: errorText, size: 20),
                        label: Text('Log Out', style: body(16, color: errorText, weight: 700)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The profile photo full screen, with a menu for change and remove
/// (user's request, 2026-12-08). Pops 'change', 'remove' or nothing.
class _PhotoView extends StatelessWidget {
  const _PhotoView({required this.photo});

  final Uint8List photo;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text('Profile photo', style: body(17, color: Colors.white, weight: 700)),
          actions: [
            PopupMenuButton<String>(
              key: const Key('photo-menu'),
              icon: const Icon(Icons.more_vert, color: Colors.white),
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onSelected: (v) => Navigator.of(context).pop(v),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'change',
                  child: Row(children: [
                    const Icon(Icons.photo_library_outlined, color: greenText),
                    const SizedBox(width: 12),
                    Text('Change picture', style: body(15, weight: 700)),
                  ]),
                ),
                PopupMenuItem(
                  value: 'remove',
                  child: Row(children: [
                    const Icon(Icons.delete_outline, color: errorText),
                    const SizedBox(width: 12),
                    Text('Remove picture', style: body(15, color: errorText, weight: 700)),
                  ]),
                ),
              ],
            ),
          ],
        ),
        body: Center(
          child: InteractiveViewer(
            maxScale: 4,
            child: Image.memory(photo, fit: BoxFit.contain, width: double.infinity),
          ),
        ),
      );
}
