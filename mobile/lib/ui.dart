import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

// Version 2 design tokens.
const pine = Color(0xFF0E4B33);
const haldi = Color(0xFFF4B41A);
const chilli = Color(0xFFC93A2B);
const chilliText = Color(0xFFB02E20);
const ink = Color(0xFF16211B);
const muted = Color(0xFF4B5A51);
const line = Color(0xFF8A988F);

const heroGradient = RadialGradient(
  center: Alignment(-0.84, -1),
  radius: 1.5,
  colors: [Color(0xFF1E9463), Color(0xFF0E5237), Color(0xFF06190F), Color(0xFF020503)],
  stops: [0, .34, .72, 1],
);
const headerGradient = LinearGradient(
  colors: [Color(0xFF1E9463), Color(0xFF13704A), Color(0xFF0E5237), Color(0xFF06190F), Color(0xFF020503)],
  stops: [0, .22, .42, .8, 1],
);

TextStyle display(double size, {Color color = Colors.white}) => TextStyle(
      fontFamily: 'Bricolage Grotesque',
      fontVariations: const [FontVariation('wght', 700)],
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1,
      letterSpacing: -size * .02,
      color: color,
    );

TextStyle body(double size, {Color color = ink, int weight = 400}) => TextStyle(
      fontFamily: 'Hanken Grotesk',
      fontVariations: [FontVariation('wght', weight.toDouble())],
      fontSize: size,
      color: color,
    );

/// Ends the session and shows the login screen.
void showLogin(BuildContext context, Api api) => Navigator.of(context)
    .pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => LoginScreen(api: api)), (_) => false);

/// Shows the home dashboard as the only screen.
void showHome(BuildContext context, Api api) => Navigator.of(context)
    .pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => HomeScreen(api: api)), (_) => false);

void showMessage(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text, style: body(15, color: Colors.white))));

/// Entrance: the child slides up into place.
class SlideIn extends StatelessWidget {
  const SlideIn({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 22, end: 0),
      duration: Duration(milliseconds: 600 + order * 80),
      curve: Curves.easeOutCubic,
      builder: (_, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
      child: child,
    );
  }
}

/// The V2 button: a colour sweeps in from the left and the icon slides.
class SweepButton extends StatefulWidget {
  const SweepButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward,
    this.background = pine,
    this.foreground = Colors.white,
    this.sweep = haldi,
    this.sweepForeground = ink,
    this.border,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color background, foreground, sweep, sweepForeground;
  final Color? border;
  final bool busy;

  @override
  State<SweepButton> createState() => _SweepButtonState();
}

class _SweepButtonState extends State<SweepButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _set(bool on) => on ? _c.forward() : _c.reverse();

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Semantics(
      button: true,
      enabled: w.onPressed != null && !w.busy,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final t = Curves.easeInOutCubic.transform(_c.value);
          final fg = Color.lerp(w.foreground, w.sweepForeground, t)!;
          return Material(
            color: w.background,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: w.border == null ? BorderSide.none : BorderSide(color: w.border!, width: 2),
            ),
            child: InkWell(
              onTap: w.busy ? null : w.onPressed,
              onHover: _set,
              onHighlightChanged: _set,
              child: Stack(children: [
                Positioned.fill(
                  child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: t, child: ColoredBox(color: w.sweep)),
                ),
                Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    mainAxisAlignment: w.icon == null ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(w.label, style: body(17, color: fg, weight: 700))),
                      if (w.busy)
                        SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
                      else if (w.icon != null)
                        Transform.translate(offset: Offset(8 * t, 0), child: Icon(w.icon, color: fg)),
                    ],
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

InputDecoration fieldDecoration(String? error, {String? hint}) => InputDecoration(
      hintText: hint,
      hintStyle: body(18, color: const Color(0xFF6B786F), weight: 500),
      errorText: error,
      errorMaxLines: 2,
      errorStyle: body(13, color: chilliText, weight: 600),
      contentPadding: const EdgeInsets.symmetric(vertical: 10),
      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: line, width: 2)),
      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: chilli, width: 3)),
      errorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: chilli, width: 2)),
      focusedErrorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: chilli, width: 3)),
    );

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(label, style: body(14, color: muted, weight: 600)), child],
      );
}

class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text(text, style: body(15, color: chilliText, weight: 600)),
      );
}
