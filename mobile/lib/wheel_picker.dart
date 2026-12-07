import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ui.dart';

/// Opens a scroll wheel with a vibration tick on every step.
/// [text] writes a value on the wheel; [unit], when given, stays fixed beside
/// the picked row. Returns the chosen value, or null when the sheet is dismissed.
Future<num?> showWheelPicker(
  BuildContext context, {
  required String title,
  required num min,
  required num max,
  required num step,
  required num initial,
  required String Function(num) text,
  String? unit,
}) {
  // Otherwise the keyboard of a text field returns when the sheet closes.
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<num>(
    context: context,
    backgroundColor: Colors.white,
    barrierColor: const Color(0x59111114),
    showDragHandle: true,
    // The sheet may be taller than half the screen; it must still fit whole.
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      reverseDuration: Duration(milliseconds: 220),
    ),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) =>
        _WheelSheet(title: title, min: min, max: max, step: step, initial: initial, text: text, unit: unit),
  );
}

class _WheelSheet extends StatefulWidget {
  const _WheelSheet({
    required this.title,
    required this.min,
    required this.max,
    required this.step,
    required this.initial,
    required this.text,
    required this.unit,
  });

  final String title;
  final num min, max, step, initial;
  final String Function(num) text;
  final String? unit;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
  static const _row = 56.0;
  static const _haptic = MethodChannel('nutrilens/haptic');

  late final int _count = ((widget.max - widget.min) / widget.step).round() + 1;
  late int _index = ((widget.initial - widget.min) / widget.step).round().clamp(0, _count - 1);
  late final _scroll = FixedExtentScrollController(initialItem: _index);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  num _value(int i) {
    final v = widget.min + i * widget.step;
    return v == v.roundToDouble() ? v.round() : v;
  }

  void _changed(int i) {
    // iOS has the picker tick; on Android the app's own vibrator call is used,
    // because system haptics are often switched off.
    if (defaultTargetPlatform == TargetPlatform.android) {
      _haptic.invokeMethod<void>('tick').catchError((_) => HapticFeedback.lightImpact());
    } else {
      HapticFeedback.selectionClick();
    }
    setState(() => _index = i);
  }

  void _step(int by) => _scroll.animateToItem(
        (_index + by).clamp(0, _count - 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );

  Widget _round(IconData icon, String tip, int by) => Tooltip(
        message: tip,
        child: Material(
          shape: const CircleBorder(),
          color: soft,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _step(by),
            child: SizedBox.square(dimension: 52, child: Icon(icon, color: ink)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    final value = _value(_index);
    // Fewer rows on short screens so the Done button stays in view.
    final height = (MediaQuery.sizeOf(context).height * .34).clamp(_row * 3, 300.0);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: display(26, color: ink)),
            const SizedBox(height: 14),
            SizedBox(
              height: height,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Semantics(
                    label: widget.title,
                    value: widget.text(value),
                    increasedValue: widget.text(_value((_index + 1).clamp(0, _count - 1))),
                    decreasedValue: widget.text(_value((_index - 1).clamp(0, _count - 1))),
                    onIncrease: () => _step(1),
                    onDecrease: () => _step(-1),
                    child: ExcludeSemantics(
                      child: ShaderMask(
                        // Rows fade out towards the top and bottom edges.
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
                          stops: [0, .24, .76, 1],
                        ).createShader(r),
                        blendMode: BlendMode.dstIn,
                        child: Stack(alignment: Alignment.center, children: [
                          // Two thin lines mark the picked row.
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: SizedBox(
                              height: _row,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border.symmetric(horizontal: BorderSide(color: Color(0xFFE3DFDA))),
                                ),
                              ),
                            ),
                          ),
                          ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context)
                                .copyWith(dragDevices: PointerDeviceKind.values.toSet(), scrollbars: false),
                            child: ListWheelScrollView.useDelegate(
                              key: const Key('wheel'),
                              controller: _scroll,
                              itemExtent: _row,
                              diameterRatio: 1.8,
                              perspective: .003,
                              overAndUnderCenterOpacity: .5,
                              physics: const FixedExtentScrollPhysics(parent: BouncingScrollPhysics()),
                              onSelectedItemChanged: _changed,
                              childDelegate: ListWheelChildBuilderDelegate(
                                childCount: _count,
                                builder: (_, i) {
                                  final on = i == _index;
                                  return Center(
                                    child: AnimatedDefaultTextStyle(
                                      duration: const Duration(milliseconds: 180),
                                      style: on ? display(32) : body(22, color: muted, weight: 600),
                                      child: Text(widget.text(_value(i))),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          // The unit stays still while the numbers turn.
                          if (unit != null)
                            Align(
                              alignment: const Alignment(.55, 0),
                              child: IgnorePointer(child: Text(unit, style: body(17, color: greenText, weight: 800))),
                            ),
                        ]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Scroll indicator: where the value sits in the whole range.
                Container(
                  width: 6,
                  decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(3)),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment(0, _count == 1 ? 0 : _index / (_count - 1) * 2 - 1),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [greenLight, green]), borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _round(Icons.remove, 'Decrease', -1),
              SizedBox(
                width: 170,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.elasticOut,
                    // Only the newest number is shown; while scrolling fast the
                    // old ones would otherwise lie on top of each other.
                    layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
                    transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: .8, end: 1.0).animate(a), child: c),
                    child: FittedBox(
                      key: ValueKey(_index),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: widget.text(value), style: display(38)),
                        if (unit != null) TextSpan(text: ' $unit', style: body(17, color: muted, weight: 600)),
                      ])),
                    ),
                  ),
                ),
              ),
              _round(Icons.add, 'Increase', 1),
            ]),
            const SizedBox(height: 18),
            PillButton(label: 'Done', onPressed: () => Navigator.of(context).pop(value)),
          ],
        ),
      ),
    );
  }
}
