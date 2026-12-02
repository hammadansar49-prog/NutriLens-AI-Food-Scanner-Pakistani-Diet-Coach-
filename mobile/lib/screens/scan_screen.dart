import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'confirm_photo_screen.dart';
import 'profile_screen.dart';

/// UC-04, steps 1-3 and 3a (Figure 4.3b, Version 2 design).
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.api});

  final Api api;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final _beam = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  CameraController? _camera;
  String? _cameraError;
  bool _flash = false, _busy = false, _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _beam.stop() : _beam.repeat(reverse: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _beam.dispose();
    _camera?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      final c = _camera;
      if (c == null) return;
      setState(() => _camera = null);
      c.dispose();
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _open();
    }
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    CameraController? c;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', null);
      final back = cameras.where((d) => d.lensDirection == CameraLensDirection.back);
      c = CameraController(back.isEmpty ? cameras.first : back.first, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (!mounted) return await c.dispose();
      setState(() {
        _camera = c;
        _cameraError = null;
        _flash = false;
      });
    } on CameraException catch (e) {
      await c?.dispose();
      if (mounted) {
        setState(() => _cameraError = e.code.startsWith('CameraAccess')
            ? 'Camera permission is needed to scan food. Allow it in Settings, or choose a photo from the gallery.'
            : 'The camera is not available. You can choose a photo from the gallery.');
      }
    } on MissingPluginException {
      if (mounted) setState(() => _cameraError = 'The camera is not available. You can choose a photo from the gallery.');
    } finally {
      _opening = false;
    }
  }

  Future<void> _take(Future<XFile?> Function() source, String failure) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final photo = await source();
      if (photo == null || !mounted) return;
      await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ConfirmPhotoScreen(api: widget.api, photo: File(photo.path))));
    } on CameraException {
      if (mounted) showMessage(context, failure);
    } on PlatformException {
      if (mounted) showMessage(context, failure);
    } on MissingPluginException {
      if (mounted) showMessage(context, failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleFlash() async {
    final c = _camera;
    if (c == null) return;
    try {
      await c.setFlashMode(_flash ? FlashMode.off : FlashMode.always);
      if (mounted) setState(() => _flash = !_flash);
    } on CameraException {
      if (mounted) showMessage(context, 'Flash is not available on this camera.');
    }
  }

  Widget _preview() {
    final c = _camera;
    if (c != null) {
      final size = c.value.previewSize!;
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(width: size.shortestSide, height: size.longestSide, child: CameraPreview(c)),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: _cameraError == null
            ? const CircularProgressIndicator(color: haldi)
            : Text(_cameraError!, textAlign: TextAlign.center, style: body(16, color: Colors.white)),
      ),
    );
  }

  Widget _side(IconData icon, String label, VoidCallback? tap, {Color color = Colors.white}) => TextButton(
        onPressed: tap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 6),
          Text(label, style: body(14, color: color)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          SizedBox(
            height: 78,
            child: Row(children: [
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context)
                    .pushReplacement(MaterialPageRoute<void>(builder: (_) => ProfileScreen(api: widget.api))),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
              Expanded(child: Text('Scan Food', textAlign: TextAlign.center, style: display(21))),
              const SizedBox(width: 60),
            ]),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRect(
                    child: Stack(fit: StackFit.expand, children: [
                      ColoredBox(color: const Color(0xFF1A1A1A), child: _preview()),
                      const CustomPaint(painter: _FramePainter()),
                      if (_camera != null)
                        AnimatedBuilder(
                          animation: _beam,
                          builder: (_, _) => Align(
                            alignment: Alignment(0, Curves.easeInOut.transform(_beam.value) * 2.2 - 1.1),
                            child: Container(
                              height: 72,
                              decoration: const BoxDecoration(
                                border: Border(bottom: BorderSide(color: haldi, width: 3)),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x00F4B41A), Color(0x52F4B41A)],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text('Place the food inside the frame', style: body(17, color: Colors.white)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 34),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _side(
                  Icons.image_outlined,
                  'Gallery',
                  () => _take(() => ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048, imageQuality: 90),
                      'The gallery could not be opened. Check the photo permission.')),
              Semantics(
                button: true,
                label: 'Capture photo',
                child: GestureDetector(
                  key: const Key('shutter'),
                  onTap: _camera == null ? null : () => _take(_camera!.takePicture, 'The photo could not be taken. Please try again.'),
                  child: Container(
                    width: 84,
                    height: 84,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, border: Border.all(color: _camera == null ? Colors.white38 : Colors.white, width: 4)),
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, color: _busy ? haldi : (_camera == null ? Colors.white38 : Colors.white))),
                  ),
                ),
              ),
              _side(_flash ? Icons.flash_on : Icons.flash_off, 'Flash', _camera == null ? null : _toggleFlash,
                  color: _flash ? haldi : Colors.white),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    const m = 14.0, l = 52.0;
    final w = s.width, h = s.height;
    canvas.drawPath(
      Path()
        ..moveTo(m, m + l)..lineTo(m, m)..lineTo(m + l, m)
        ..moveTo(w - m - l, m)..lineTo(w - m, m)..lineTo(w - m, m + l)
        ..moveTo(w - m, h - m - l)..lineTo(w - m, h - m)..lineTo(w - m - l, h - m)
        ..moveTo(m + l, h - m)..lineTo(m, h - m)..lineTo(m, h - m - l),
      p,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => false;
}
