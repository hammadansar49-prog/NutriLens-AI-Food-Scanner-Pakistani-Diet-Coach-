import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'confirm_photo_screen.dart';
import 'onboarding_screen.dart' show CornerPainter;

/// UC-04, steps 1-3 and 3a (Figure 4.3b).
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

  // Live guidance and auto-capture, added on the user's request (2026-12-04).
  // ML Kit's on-device object detector finds the food in the camera picture;
  // when the plate is a good size, centred and held still, a short countdown
  // runs and the photo is taken.
  final _detector = ObjectDetector(
      options: ObjectDetectorOptions(mode: DetectionMode.stream, classifyObjects: true, multipleObjects: true));
  bool _processing = false;
  DateTime _lastFrame = DateTime(0);
  _Hint _hint = _Hint.find;
  Rect? _prevBox;
  int _steady = 0;
  Timer? _timer;
  int? _count;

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
    _timer?.cancel();
    _camera?.dispose();
    _detector.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      final c = _camera;
      if (c == null) return;
      _cancelCountdown();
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
      final cameras = await cameraList();
      if (cameras.isEmpty) throw CameraException('none', null);
      final back = cameras.where((d) => d.lensDirection == CameraLensDirection.back);
      c = CameraController(back.isEmpty ? cameras.first : back.first, ResolutionPreset.high,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.nv21);
      await c.initialize();
      if (!mounted) return await c.dispose();
      setState(() {
        _camera = c;
        _cameraError = null;
        _flash = false;
      });
      _startStream();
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

  void _startStream() {
    final c = _camera;
    if (c == null || !c.value.isInitialized || c.value.isStreamingImages) return;
    _prevBox = null;
    _steady = 0;
    c.startImageStream(_onFrame).catchError((Object _) {});
  }

  Future<void> _stopStream() async {
    final c = _camera;
    if (c != null && c.value.isStreamingImages) await c.stopImageStream();
  }

  Future<void> _onFrame(CameraImage img) async {
    final now = DateTime.now();
    if (_processing || _busy || now.difference(_lastFrame).inMilliseconds < 250) return;
    _lastFrame = now;
    _processing = true;
    try {
      final c = _camera;
      if (c == null) return;
      final rot = InputImageRotationValue.fromRawValue(c.description.sensorOrientation) ?? InputImageRotation.rotation0deg;
      final plane = img.planes.first;
      final input = InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
            size: Size(img.width.toDouble(), img.height.toDouble()),
            rotation: rot,
            format: InputImageFormat.nv21,
            bytesPerRow: plane.bytesPerRow),
      );
      final objects = await _detector.processImage(input);
      final turned = rot == InputImageRotation.rotation90deg || rot == InputImageRotation.rotation270deg;
      final w = (turned ? img.height : img.width).toDouble(), h = (turned ? img.width : img.height).toDouble();
      final food = objects.where((o) => o.labels.any((l) => l.text == 'Food')).toList()
        ..sort((a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(a.boundingBox.width * a.boundingBox.height));
      if (mounted) _update(food.isEmpty ? null : food.first.boundingBox, w, h);
    } on Object {
      // A frame that cannot be read is skipped.
    } finally {
      _processing = false;
    }
  }

  void _update(Rect? box, double w, double h) {
    _Hint hint;
    if (box == null) {
      hint = _Hint.find;
      _steady = 0;
    } else {
      final share = box.width * box.height / (w * h);
      final off = (box.center - Offset(w / 2, h / 2)).distance / w;
      if (share < .15) {
        hint = _Hint.closer;
      } else if (share > .8 || box.width > w * .98) {
        hint = _Hint.back;
      } else if (off > .22) {
        hint = _Hint.centre;
      } else {
        final prev = _prevBox;
        final still = prev != null &&
            (box.center - prev.center).distance / w < .05 &&
            (box.width - prev.width).abs() / w < .08;
        _steady = still ? _steady + 1 : 0;
        hint = _steady >= 2 ? _Hint.ready : _Hint.hold;
      }
    }
    _prevBox = box;
    if (hint == _Hint.ready && _timer == null) {
      _count = 2;
      HapticFeedback.selectionClick();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        if (_count! <= 1) {
          _cancelCountdown();
          _shoot();
        } else {
          setState(() => _count = _count! - 1);
          HapticFeedback.selectionClick();
        }
      });
    } else if (hint != _Hint.ready && hint != _Hint.hold) {
      _cancelCountdown();
    }
    if (hint == _Hint.hold && _timer != null) hint = _Hint.ready;
    if (hint != _hint) setState(() => _hint = hint);
  }

  void _cancelCountdown() {
    _timer?.cancel();
    _timer = null;
    if (_count != null && mounted) setState(() => _count = null);
  }

  /// Takes the photo with the camera, by the shutter or the countdown.
  void _shoot() {
    final c = _camera;
    if (c == null || _busy) return;
    _cancelCountdown();
    _take(() async {
      await _stopStream();
      return c.takePicture();
    }, 'The photo could not be taken. Please try again.');
  }

  Widget _guide() {
    final (icon, text) = switch (_hint) {
      _Hint.find => (Icons.search, 'Point the camera at your food'),
      _Hint.closer => (Icons.zoom_in, 'Move closer to the plate'),
      _Hint.back => (Icons.zoom_out, 'Move back a little'),
      _Hint.centre => (Icons.center_focus_weak, 'Keep the plate in the middle'),
      _Hint.hold => (Icons.pan_tool_outlined, 'Hold still'),
      _Hint.ready => (Icons.camera_alt_outlined, 'Hold still, taking the photo'),
    };
    final ok = _hint == _Hint.ready;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (_count != null)
        Container(
          width: 84,
          height: 84,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: accentGradient),
          alignment: Alignment.center,
          child: Text('${_count!}', style: display(40, color: Colors.white)),
        ),
      AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: ok ? const Color(0xEB1FA463) : const Color(0xB3000000),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(text, style: body(15, color: Colors.white, weight: 800)),
        ]),
      ),
    ]);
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
      if (mounted) {
        setState(() => _busy = false);
        _startStream();
      }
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
        // The camera opens in a moment; no spinner while it does.
        child: _cameraError == null
            ? const SizedBox.shrink()
            : Text(_cameraError!, textAlign: TextAlign.center, style: body(16, color: Colors.white, weight: 600)),
      ),
    );
  }

  Widget _glass(IconData icon, String tip, VoidCallback? tap, {bool on = false}) => Tooltip(
        message: tip,
        child: GestureDetector(
          onTap: tap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: on ? accentGradient : null,
              color: on ? null : const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: tap == null ? Colors.white38 : Colors.white),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ready = _camera != null;
    return Scaffold(
      backgroundColor: ink,
      body: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Stack(fit: StackFit.expand, children: [
          _preview(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x73000000), Color(0x00000000), Color(0x00000000), Color(0xB3000000)],
                stops: [0, .22, .62, 1],
              ),
            ),
          ),
          SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(children: [
                  RoundIconButton(icon: Icons.close, tooltip: 'Close', dark: true, onPressed: () => showHome(context, widget.api)),
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(99)),
                        child: Text('Scan your meal', style: body(16, color: Colors.white, weight: 800)),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: 'Flash',
                    child: GestureDetector(
                      onTap: ready ? _toggleFlash : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _flash ? accentGradient : null,
                          color: _flash ? null : const Color(0x33FFFFFF),
                        ),
                        child: Icon(_flash ? Icons.flash_on : Icons.flash_off, color: ready ? Colors.white : Colors.white38, size: 20),
                      ),
                    ),
                  ),
                ]),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: AspectRatio(
                      aspectRatio: .88,
                      child: Stack(children: [
                        Positioned.fill(
                            child: CustomPaint(
                                painter: CornerPainter(
                                    color: _hint == _Hint.ready ? greenLight : Colors.white, width: 4, radius: 22, length: 46))),
                        if (ready) Center(child: _guide()),
                        if (ready)
                          AnimatedBuilder(
                            animation: _beam,
                            builder: (_, _) => Align(
                              alignment: Alignment(0, Curves.easeInOut.transform(_beam.value) * 1.8 - .9),
                              child: Container(
                                height: 3,
                                margin: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(colors: [Color(0x003CC47A), Color(0xFF3CC47A), Color(0x003CC47A)]),
                                  boxShadow: [BoxShadow(color: Color(0xCC3CC47A), blurRadius: 18, spreadRadius: 3)],
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                decoration: BoxDecoration(color: const Color(0xEBFFFFFF), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 8, height: 8, margin: const EdgeInsets.only(left: 6, right: 8), decoration: const BoxDecoration(color: green, shape: BoxShape.circle)),
                  Text('Auto capture: hold the plate steady', style: body(13, weight: 700)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(38, 22, 38, 30),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  _glass(
                      Icons.photo_library_outlined,
                      'Choose from gallery',
                      () => _take(() => ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048, imageQuality: 90),
                          'The gallery could not be opened. Check the photo permission.')),
                  Semantics(
                    button: true,
                    label: 'Capture photo',
                    child: GestureDetector(
                      key: const Key('shutter'),
                      onTap: ready ? _shoot : null,
                      child: Container(
                        width: 86,
                        height: 86,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, border: Border.all(color: ready ? const Color(0xE6FFFFFF) : Colors.white38, width: 5)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: ready ? accentGradient : null,
                            color: ready ? null : Colors.white24,
                            boxShadow: ready ? [BoxShadow(color: green.withValues(alpha: _busy ? .8 : .45), blurRadius: 22)] : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 56),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

enum _Hint { find, closer, back, centre, hold, ready }

/// Camera list is looked up once (from Home) so the scanner opens faster.
Future<List<CameraDescription>>? _cameraList;
Future<List<CameraDescription>> cameraList() => _cameraList ??= availableCameras().catchError((Object e) {
      _cameraList = null;
      throw e;
    });
