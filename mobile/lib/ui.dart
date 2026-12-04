import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

// Design tokens ("Better Colors" design).
const ink = Color(0xFF111114);
const muted = Color(0xFF6E6E76);
const page = Color(0xFFF6F5F3);
const soft = Color(0xFFF1EFEC);
const line = Color(0xFFE6E3DF);
const peach = Color(0xFFE6F7EC);
const green = Color(0xFF1FA463);
const greenLight = Color(0xFF6EDB9A);
const greenText = Color(0xFF13804A);
const errorText = Color(0xFFC0362C);

const accentGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [greenLight, green],
);

const cardShadow = [BoxShadow(color: Color(0x0F111114), blurRadius: 30, offset: Offset(0, 10))];

TextStyle body(double size, {Color color = ink, int weight = 500}) => TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontVariations: [FontVariation('wght', weight.toDouble())],
      fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
      fontSize: size,
      color: color,
    );

TextStyle display(double size, {Color color = ink}) =>
    body(size, color: color, weight: 800).copyWith(height: 1.1, letterSpacing: -size * .02);

/// Ends the session and shows the login screen.
void showLogin(BuildContext context, Api api) => Navigator.of(context)
    .pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => LoginScreen(api: api)), (_) => false);

/// Shows the home dashboard as the only screen.
void showHome(BuildContext context, Api api) => Navigator.of(context)
    .pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => HomeScreen(api: api)), (_) => false);

void showMessage(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: const Color(0xF2FFFFFF),
    elevation: 0,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFC9F2D8), width: 1.5)),
    content: Row(children: [
      const Icon(Icons.info_outline_rounded, color: greenText, size: 22),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: body(14.5, color: ink, weight: 600).copyWith(height: 1.4))),
    ]),
  ));

/// The page background: warm light with a soft peach glow at the top right.
class GlowBackground extends StatelessWidget {
  const GlowBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(color: page),
        child: Stack(children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(1, -1.05),
                  radius: 1.1,
                  colors: [Color(0x738BE0AE), Color(0x008BE0AE)],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-1.2, -.4),
                  radius: .9,
                  colors: [Color(0x59C9F2D8), Color(0x00C9F2D8)],
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ]),
      );
}

/// Text painted with the green gradient.
class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => accentGradient.createShader(r),
        child: Text(text, style: style),
      );
}

/// Entrance: the child fades and slides up into place.
class SlideIn extends StatelessWidget {
  const SlideIn({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 550 + order * 70),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// A slow turn, used for the food photo.
class SlowSpin extends StatefulWidget {
  const SlowSpin({super.key, required this.child});

  final Widget child;

  @override
  State<SlowSpin> createState() => _SlowSpinState();
}

class _SlowSpinState extends State<SlowSpin> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 70));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(turns: _c, child: widget.child);
}

/// A round food photo with a soft shadow.
class FoodPhoto extends StatelessWidget {
  const FoodPhoto({super.key, required this.size, this.asset = 'assets/photos/bowl.webp'});

  final double size;
  final String asset;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Color(0x470A4A2A), blurRadius: 60, offset: Offset(0, 30))],
        ),
        child: ClipOval(
          child: SlowSpin(
            child: Transform.scale(scale: 1.14, child: Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true)),
          ),
        ),
      );
}

/// The pill button. Primary: green gradient with a breathing glow.
/// Secondary: white.
class PillButton extends StatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = true,
    this.busy = false,
    this.icon,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary, busy;
  final IconData? icon;
  final Color? foreground;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  bool _down = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.primary && !MediaQuery.disableAnimationsOf(context) ? _glow.repeat(reverse: true) : _glow.stop();
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final enabled = w.onPressed != null && !w.busy;
    final fg = w.foreground ?? (w.primary ? Colors.white : ink);
    return Semantics(
      button: true,
      enabled: enabled,
      label: w.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: enabled ? w.onPressed : null,
        child: AnimatedScale(
          scale: _down ? .97 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedBuilder(
            animation: _glow,
            builder: (_, child) => Container(
              height: 58,
              decoration: BoxDecoration(
                gradient: w.primary ? accentGradient : null,
                color: w.primary ? null : Colors.white,
                borderRadius: BorderRadius.circular(29),
                boxShadow: [
                  w.primary
                      ? BoxShadow(
                          color: green.withValues(alpha: .3 + .2 * _glow.value),
                          blurRadius: 22 + 10 * _glow.value,
                          offset: const Offset(0, 10))
                      : const BoxShadow(color: Color(0x0F111114), blurRadius: 16, offset: Offset(0, 6)),
                ],
              ),
              child: child,
            ),
            child: Opacity(
              opacity: w.onPressed == null ? .5 : 1,
              child: Center(
                child: ExcludeSemantics(
                  child: w.busy
                      ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: fg))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          if (w.icon != null) ...[Icon(w.icon, color: fg, size: 20), const SizedBox(width: 8)],
                          Text(w.label, style: body(17, color: fg, weight: 800)),
                        ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round button over the page, such as Back or Close.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.dark = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool dark;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: dark ? const Color(0x33FFFFFF) : const Color(0xD9FFFFFF),
          shape: const CircleBorder(),
          elevation: dark ? 0 : 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(dimension: 46, child: Icon(icon, size: 20, color: dark ? Colors.white : ink)),
          ),
        ),
      );
}

/// A white rounded card.
class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: cardShadow),
        child: child,
      );
}

/// The rounded white input with a leading icon.
InputDecoration fieldDecoration(String? error, {String? hint, IconData? icon, Widget? suffix}) {
  OutlineInputBorder border(Color c, double w) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    hintStyle: body(16, color: const Color(0xFF9A9AA1), weight: 600),
    errorText: error,
    errorMaxLines: 2,
    errorStyle: body(13, color: errorText, weight: 600),
    filled: true,
    fillColor: Colors.white,
    prefixIcon: icon == null ? null : Icon(icon, color: muted, size: 20),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    enabledBorder: border(const Color(0x14111114), 1.5),
    focusedBorder: border(const Color(0xFF3CC47A), 2),
    errorBorder: border(errorText, 1.5),
    focusedErrorBorder: border(errorText, 2),
  );
}

/// The eye button that shows or hides a password.
Widget passwordToggle(bool shown, VoidCallback toggle) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: IconButton(
        tooltip: shown ? 'Hide password' : 'Show password',
        onPressed: toggle,
        style: IconButton.styleFrom(backgroundColor: page, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Icon(shown ? Icons.visibility_off_outlined : Icons.visibility_outlined, key: ValueKey(shown), color: ink, size: 20),
        ),
      ),
    );

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(label, style: body(13, color: muted, weight: 700)), const SizedBox(height: 7), child],
      );
}

class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text(text, style: body(15, color: errorText, weight: 600)),
      );
}

/// Features of the next stage are shown with a "Soon" tag and this message.
void comingSoon(BuildContext context, String feature) =>
    showMessage(context, '$feature is coming soon. This feature will be added in the next stage of NutriLens.');

/// A small dashed "SOON" tag.
class SoonBadge extends StatelessWidget {
  const SoonBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: peach,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: greenLight),
        ),
        child: Text('SOON', style: body(8.5, color: greenText, weight: 800)),
      );
}

/// An icon button with a "SOON" tag in its corner.
class SoonIconButton extends StatelessWidget {
  const SoonIconButton({super.key, required this.icon, required this.feature, this.filled = false});

  final IconData icon;
  final String feature;
  final bool filled;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '$feature, coming soon',
        child: GestureDetector(
          onTap: () => comingSoon(context, feature),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              Container(
                width: 46,
                height: 46,
                decoration: filled
                    ? const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: cardShadow)
                    : null,
                child: Icon(icon, color: filled ? ink : muted, size: 22),
              ),
              const Positioned(top: -2, right: -6, child: SoonBadge()),
            ]),
          ),
        ),
      );
}
