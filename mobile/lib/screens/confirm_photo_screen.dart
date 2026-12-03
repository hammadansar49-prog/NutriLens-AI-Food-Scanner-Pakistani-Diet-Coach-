import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// UC-04, steps 4-5 and 4a (Version 2 design).
class ConfirmPhotoScreen extends StatefulWidget {
  const ConfirmPhotoScreen({super.key, required this.api, required this.photo});

  final Api api;
  final File photo;

  @override
  State<ConfirmPhotoScreen> createState() => _ConfirmPhotoScreenState();
}

class _ConfirmPhotoScreenState extends State<ConfirmPhotoScreen> {
  bool _busy = false, _uploaded = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.uploadImage(widget.photo);
      if (!mounted) return;
      // Recognition (UC-05) belongs to a later stage: the photo stays on screen
      // with a note, and no calories are shown.
      setState(() => _uploaded = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) return showLogin(context, widget.api);
      setState(() => _error = e.message);
    } on FileSystemException {
      if (mounted) setState(() => _error = 'The photo could not be read. Please retake it.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          SizedBox(height: 78, child: Center(child: Text(_uploaded ? 'Photo Uploaded' : 'Confirm Photo', style: display(21)))),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.file(
                    widget.photo,
                    fit: BoxFit.cover,
                    semanticLabel: 'Captured photo',
                    errorBuilder: (_, _, _) => Center(
                        child: Text('The photo could not be shown. Please retake it.',
                            textAlign: TextAlign.center, style: body(16, color: Colors.white))),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 25),
            child: _uploaded
                ? Column(children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.check_circle, color: haldi),
                      const SizedBox(width: 8),
                      Text('Photo saved to your account.', style: body(17, color: Colors.white, weight: 600)),
                    ]),
                    const SizedBox(height: 10),
                    Text('Food recognition and calorie details will be added in the next stage.',
                        textAlign: TextAlign.center, style: body(15, color: const Color(0xFFCBE5D6))),
                  ])
                : Text(_error ?? 'If the photo is blurred or unclear, retake it.',
                textAlign: TextAlign.center, style: body(16, color: _error == null ? Colors.white : const Color(0xFFFFA48C))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 8, 25, 34),
            child: _uploaded
                ? Row(children: [
                    Expanded(
                      child: SweepButton(
                        label: 'Scan again',
                        icon: null,
                        onPressed: () => Navigator.of(context).pop(),
                        background: Colors.black,
                        border: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SweepButton(
                        label: 'Home',
                        icon: Icons.home_outlined,
                        onPressed: () => showHome(context, widget.api),
                        background: haldi,
                        foreground: ink,
                        sweep: Colors.white,
                      ),
                    ),
                  ])
                : Row(children: [
              Expanded(
                child: SweepButton(
                  label: 'Retake',
                  icon: null,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  background: Colors.black,
                  border: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SweepButton(
                  label: 'Confirm',
                  onPressed: _confirm,
                  busy: _busy,
                  background: haldi,
                  foreground: ink,
                  sweep: Colors.white,
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
