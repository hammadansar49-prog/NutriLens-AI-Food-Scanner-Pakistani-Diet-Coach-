import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'food_result_screen.dart';

/// UC-04, steps 4-5 and 4a, then recognition (UC-05).
class ConfirmPhotoScreen extends StatefulWidget {
  const ConfirmPhotoScreen({super.key, required this.api, required this.photo});

  final Api api;
  final File photo;

  @override
  State<ConfirmPhotoScreen> createState() => _ConfirmPhotoScreenState();
}

class _ConfirmPhotoScreenState extends State<ConfirmPhotoScreen> {
  bool _busy = false, _uploaded = false, _notFood = false;
  String? _imageId;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
      _notFood = false;
    });
    try {
      // On-device check: only photos with food in them are uploaded.
      if (!await detectFood(widget.photo.path)) {
        if (mounted) setState(() => _notFood = true);
        return;
      }
      _imageId ??= await widget.api.uploadImage(widget.photo);
      if (!mounted) return;
      setState(() => _uploaded = true);
      final r = await widget.api.recognize(_imageId!);
      if (!mounted) return;
      _open(r);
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

  void _open(Recognition r) => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => FoodResultScreen(api: widget.api, photo: widget.photo, imageId: _imageId!, result: r)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                RoundIconButton(icon: Icons.arrow_back, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(_uploaded ? 'Photo uploaded' : 'Confirm photo', key: ValueKey(_uploaded), style: body(22, weight: 800)),
                ),
              ]),
              const SizedBox(height: 18),
              Expanded(
                child: SlideIn(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: const [BoxShadow(color: Color(0x29111114), blurRadius: 50, offset: Offset(0, 24))],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Stack(fit: StackFit.expand, children: [
                        Image.file(
                          widget.photo,
                          fit: BoxFit.cover,
                          semanticLabel: 'Captured photo',
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: soft,
                            child: Center(
                              child: Text('The photo could not be shown. Please retake it.',
                                  textAlign: TextAlign.center, style: body(15, color: muted, weight: 600)),
                            ),
                          ),
                        ),
                        if (_uploaded)
                          Positioned(
                            left: 14,
                            top: 14,
                            child: SlideIn(
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
                                decoration: BoxDecoration(color: const Color(0xEBFFFFFF), borderRadius: BorderRadius.circular(99)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: const BoxDecoration(shape: BoxShape.circle, gradient: accentGradient),
                                    child: const Icon(Icons.check, color: Colors.white, size: 15),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('Uploaded', style: body(13, weight: 800)),
                                ]),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (_uploaded)
                SlideIn(
                  child: CardBox(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_busy ? 'Recognising your food...' : 'Food detected. Photo uploaded.', style: body(16, weight: 800)),
                      const SizedBox(height: 4),
                      Text(_error ?? (_busy ? 'This takes a few seconds.' : 'Tap Recognise to try again, or choose the food yourself.'),
                          style: body(14, color: _error == null ? muted : errorText, weight: _error == null ? 500 : 600)),
                    ]),
                  ),
                )
              else if (_notFood)
                SlideIn(
                  child: CardBox(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.no_food_outlined, color: errorText, size: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Food not recognised', style: body(16, weight: 800, color: errorText)),
                          const SizedBox(height: 4),
                          Text('NutriLens can only detect food. Take a clear photo of your meal and try again.',
                              style: body(14, color: muted)),
                        ]),
                      ),
                    ]),
                  ),
                )
              else
                Text(_error ?? 'Make sure the food fills the photo and is clear, then confirm.',
                    textAlign: TextAlign.center,
                    style: body(15, color: _error == null ? muted : errorText, weight: _error == null ? 500 : 600)),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: PillButton(
                    label: _uploaded ? 'Choose food' : _notFood ? 'Home' : 'Retake',
                    primary: false,
                    onPressed: _busy
                        ? null
                        : _uploaded
                            ? () => _open(Recognition.manual())
                            : _notFood
                                ? () => showHome(context, widget.api)
                                : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _uploaded
                      ? PillButton(label: 'Recognise', onPressed: _confirm, busy: _busy)
                      : _notFood
                          ? PillButton(label: 'Retake', onPressed: () => Navigator.of(context).pop())
                          : PillButton(label: 'Confirm', onPressed: _confirm, busy: _busy),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
