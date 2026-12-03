import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// Intro slides shown once before the first login. Not in the document's
/// figures; added on the user's request with the new design.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.api});

  final Api api;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  const _Slide(this.a, this.b, this.text);

  final String a, b, text;
}

const _slides = [
  _Slide('Snap your plate,', 'know your desi food', "Pakistan's own food scanner. Take one photo of your meal and NutriLens looks at the food on it."),
  _Slide('Made for', 'desi food', 'Built around dishes we really eat: biryani, nihari, daal, roti, naan and paratha.'),
  _Slide('A calorie target', 'made for you', 'Tell us your age, height, weight and goal. Your daily target is worked out from them.'),
];

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));
  int _i = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _float.stop() : _float.repeat();
  }

  @override
  void dispose() {
    _pages.dispose();
    _float.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await widget.api.markOnboarded();
    if (mounted) showLogin(context, widget.api);
  }

  void _next() => _i == _slides.length - 1
      ? _finish()
      : _pages.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);

  /// A label that bobs up and down beside the photo.
  Widget _tag(String text, double phase) => AnimatedBuilder(
        animation: _float,
        builder: (_, child) =>
            Transform.translate(offset: Offset(0, -7 * math.sin((_float.value + phase) * 2 * math.pi)), child: child),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          decoration: BoxDecoration(
            color: const Color(0xD9FFFFFF),
            borderRadius: BorderRadius.circular(99),
            boxShadow: const [BoxShadow(color: Color(0x1A111114), blurRadius: 26, offset: Offset(0, 10))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 22, height: 22, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: accentGradient)),
            const SizedBox(width: 8),
            Text(text, style: body(13, weight: 700)),
          ]),
        ),
      );

  Widget _art(int i) {
    final photo = const FoodPhoto(size: 270);
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      photo,
      if (i == 0) const SizedBox.square(dimension: 300, child: _ScanFrame()),
      if (i == 1) ...[
        Positioned(left: 0, top: 10, child: _tag('Biryani', 0)),
        Positioned(right: 0, top: 50, child: _tag('Nihari', .3)),
        Positioned(left: 8, bottom: 40, child: _tag('Roti', .6)),
        Positioned(right: 10, bottom: 10, child: _tag('Daal', .15)),
        Positioned(top: -26, child: _tag('Naan', .7)),
        Positioned(bottom: -26, child: _tag('Paratha', .45)),
      ],
      if (i == 2) ...[
        Positioned(
          left: 0,
          top: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(16)),
            child: Text('Age · Height · Weight · Goal', style: body(13, color: Colors.white, weight: 700)),
          ),
        ),
        Positioned(right: 0, bottom: 20, child: _tag('Your daily target', .4)),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = _slides[_i];
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 14, 0),
              child: Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: Stack(children: [
                      Container(height: 5, color: const Color(0x14111114)),
                      AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOut,
                        widthFactor: (_i + 1) / _slides.length,
                        child: Container(height: 5, decoration: const BoxDecoration(gradient: accentGradient)),
                      ),
                    ]),
                  ),
                ),
                TextButton(onPressed: _finish, child: Text('Skip', style: body(14, color: muted, weight: 700))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(position: Tween(begin: const Offset(0, .15), end: Offset.zero).animate(a), child: c),
                ),
                child: Column(key: ValueKey(_i), crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: cardShadow,
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(color: Color(0xFF01411C), shape: BoxShape.circle),
                        child: const Icon(Icons.star_rounded, color: Colors.white, size: 15),
                      ),
                      const SizedBox(width: 8),
                      Text('Made for Pakistani food', style: body(13, color: greenText, weight: 800)),
                    ]),
                  ),
                  Text(s.a, style: display(34)),
                  GradientText(s.b, style: display(34)),
                  const SizedBox(height: 12),
                  Text(s.text, style: body(15, color: muted).copyWith(height: 1.55)),
                ]),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => Center(child: _art(i)),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var k = 0; k < _slides.length; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: k == _i ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: k == _i ? green : const Color(0x26111114), borderRadius: BorderRadius.circular(4)),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
              child: PillButton(label: _i == _slides.length - 1 ? 'Get Started' : 'Continue', onPressed: _next),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Green corner brackets with a moving scan line.
class _ScanFrame extends StatefulWidget {
  const _ScanFrame();

  @override
  State<_ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<_ScanFrame> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _c.stop() : _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: CornerPainter(color: green, width: 3, radius: 16))),
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Align(
              alignment: Alignment(0, Curves.easeInOut.transform(_c.value) * 1.76 - .88),
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0x001FA463), green, Color(0x001FA463)]),
                  boxShadow: [BoxShadow(color: Color(0xFF3CC47A), blurRadius: 16)],
                ),
              ),
            ),
          ),
        ]),
      );
}

/// Four rounded corner brackets.
class CornerPainter extends CustomPainter {
  const CornerPainter({required this.color, required this.width, required this.radius, this.length = 42});

  final Color color;
  final double width, radius, length;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final h = width / 2, r = radius, l = length, w = s.width, ht = s.height;
    canvas.drawPath(
      Path()
        ..moveTo(h, l)..lineTo(h, r)..arcToPoint(Offset(r, h), radius: Radius.circular(r - h))..lineTo(l, h)
        ..moveTo(w - l, h)..lineTo(w - r, h)..arcToPoint(Offset(w - h, r), radius: Radius.circular(r - h))..lineTo(w - h, l)
        ..moveTo(w - h, ht - l)..lineTo(w - h, ht - r)..arcToPoint(Offset(w - r, ht - h), radius: Radius.circular(r - h))..lineTo(w - l, ht - h)
        ..moveTo(l, ht - h)..lineTo(r, ht - h)..arcToPoint(Offset(h, ht - r), radius: Radius.circular(r - h))..lineTo(h, ht - l),
      p,
    );
  }

  @override
  bool shouldRepaint(CornerPainter old) => old.color != color;
}
