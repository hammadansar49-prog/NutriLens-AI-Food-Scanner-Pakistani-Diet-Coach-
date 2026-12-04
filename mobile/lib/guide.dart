import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'ui.dart';

/// One step of the first-run guide: the widget to point at and what to say.
class GuideStep {
  const GuideStep(this.target, this.title, this.text);

  final GlobalKey target;
  final String title;
  final String text;
}

/// Dims the screen, highlights each step's widget and explains it,
/// with Skip and Next. Completes when the user finishes or skips.
Future<void> showGuide(BuildContext context, List<GuideStep> steps) {
  final overlay = Overlay.of(context);
  final done = Completer<void>();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Guide(
      steps: steps,
      overlay: overlay.context.findRenderObject()! as RenderBox,
      onClose: () {
        entry.remove();
        done.complete();
      },
    ),
  );
  overlay.insert(entry);
  return done.future;
}

class _Guide extends StatefulWidget {
  const _Guide({required this.steps, required this.overlay, required this.onClose});

  final List<GuideStep> steps;
  final RenderBox overlay;
  final VoidCallback onClose;

  @override
  State<_Guide> createState() => _GuideState();
}

class _GuideState extends State<_Guide> {
  int _i = 0;

  Rect? _rect(GuideStep s) {
    final box = s.target.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    final at = box.localToGlobal(Offset.zero, ancestor: widget.overlay);
    return (at & box.size).inflate(8);
  }

  void _next() {
    if (_i == widget.steps.length - 1) return widget.onClose();
    setState(() => _i++);
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_i];
    MediaQuery.sizeOf(context); // Rebuild when the screen changes.
    final hole = _rect(step);
    // Measure again after this frame, once the target has its final place.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _rect(step) != hole) setState(() {});
    });
    final size = widget.overlay.size;
    final below = hole == null || hole.center.dy < size.height / 2;
    final last = _i == widget.steps.length - 1;
    final card = Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: cardShadow),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${_i + 1} of ${widget.steps.length}', style: body(12, color: greenText, weight: 800)),
        const SizedBox(height: 4),
        Text(step.title, style: body(19, weight: 800)),
        const SizedBox(height: 4),
        Text(step.text, style: body(14, color: muted, weight: 600)),
        const SizedBox(height: 10),
        Row(children: [
          if (!last) TextButton(onPressed: widget.onClose, child: Text('Skip', style: body(14, color: muted, weight: 800))),
          const Spacer(),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: green, shape: const StadiumBorder()),
            onPressed: _next,
            child: Text(last ? 'Got it' : 'Next', style: body(14, color: Colors.white, weight: 800)),
          ),
        ]),
      ]),
    );
    return Material(
      type: MaterialType.transparency,
      child: Stack(children: [
        // Taps outside the card do nothing, so the guide is not closed by accident.
        Positioned.fill(
          child: GestureDetector(
            onTap: () {},
            child: CustomPaint(painter: _Dim(hole)),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          top: below ? (hole?.bottom ?? size.height / 3) + 16 : null,
          bottom: below ? null : size.height - hole.top + 16,
          child: card,
        ),
      ]),
    );
  }
}

/// Dark layer with a rounded hole and a green ring around the target.
class _Dim extends CustomPainter {
  _Dim(this.hole);

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Path()..addRect(Offset.zero & size);
    final h = hole;
    if (h == null) {
      canvas.drawPath(all, Paint()..color = const Color(0xB3111114));
      return;
    }
    final r = RRect.fromRectAndRadius(h, Radius.circular(h.shortestSide / 2 > 28 ? 28 : h.shortestSide / 2));
    canvas.drawPath(
      Path.combine(PathOperation.difference, all, Path()..addRRect(r)),
      Paint()..color = const Color(0xB3111114),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = greenLight,
    );
  }

  @override
  bool shouldRepaint(_Dim old) => old.hole != hole;
}
