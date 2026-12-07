import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ui.dart';

/// One unit a wheel can show, such as centimetres or feet and inches.
/// [fromBase] and [toBase] convert between this unit and the stored one.
class WheelUnit {
  const WheelUnit({
    required this.name,
    required this.min,
    required this.max,
    required this.step,
    required this.text,
    required this.fromBase,
    required this.toBase,
    this.unit,
  });

  final String name;
  final num min, max, step;
  final String Function(num) text;
  final num Function(num) fromBase, toBase;
  final String? unit;
}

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
  // Two or more units: a switch beside the wheel changes between them. The
  // result is then in the stored unit, and [onUnit] tells which one was left on.
  List<WheelUnit>? units,
  int unitIndex = 0,
  ValueChanged<int>? onUnit,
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
        _WheelSheet(
            title: title,
            min: min,
            max: max,
            step: step,
            initial: initial,
            text: text,
            unit: unit,
            units: units,
            unitIndex: unitIndex,
            onUnit: onUnit),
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
    this.units,
    this.unitIndex = 0,
    this.onUnit,
  });

  final String title;
  final num min, max, step, initial;
  final String Function(num) text;
  final String? unit;
  final List<WheelUnit>? units;
  final int unitIndex;
  final ValueChanged<int>? onUnit;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
  static const _row = 56.0;
  static const _haptic = MethodChannel('nutrilens/haptic');

  late int _mode = widget.unitIndex;
  WheelUnit? get _u => widget.units?[_mode];
  num get _min => _u?.min ?? widget.min;
  num get _max => _u?.max ?? widget.max;
  num get _stepSize => _u?.step ?? widget.step;
  String _text(num v) => (_u?.text ?? widget.text)(v);
  String? get _unit => widget.units == null ? widget.unit : _u!.unit;

  int get _count => ((_max - _min) / _stepSize).round() + 1;
  int _indexOf(num v) => ((v - _min) / _stepSize).round().clamp(0, _count - 1);
  late int _index = _indexOf(_u == null ? widget.initial : _u!.fromBase(widget.initial));
  late FixedExtentScrollController _scroll = FixedExtentScrollController(initialItem: _index);

  /// Shows the same height in the other unit.
  void _switchUnit(int mode) {
    if (mode == _mode) return;
    final base = _u!.toBase(_value(_index));
    final old = _scroll;
    setState(() {
      _mode = mode;
      _index = _indexOf(_u!.fromBase(base));
      _scroll = FixedExtentScrollController(initialItem: _index);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    widget.onUnit?.call(mode);
  }

  num get _result => _u == null ? _value(_index) : _u!.toBase(_value(_index));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  num _value(int i) {
    final v = _min + i * _stepSize;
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

  /// The units one above the other, beside the middle of the wheel.
  Widget _unitSwitch() => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < widget.units!.length; i++)
            Semantics(
              button: true,
              selected: i == _mode,
              label: widget.units![i].name,
              child: GestureDetector(
                key: Key('wheel-unit-${widget.units![i].name}'),
                onTap: () => _switchUnit(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: i == _mode ? ink : Colors.transparent, borderRadius: BorderRadius.circular(9)),
                  child: Center(
                    child: Text(widget.units![i].name,
                        style: body(13, color: i == _mode ? Colors.white : muted, weight: 800)),
                  ),
                ),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final unit = _unit;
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
                    value: _text(value),
                    increasedValue: _text(_value((_index + 1).clamp(0, _count - 1))),
                    decreasedValue: _text(_value((_index - 1).clamp(0, _count - 1))),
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
                              key: ValueKey('wheel-$_mode'),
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
                                      child: Text(_text(_value(i))),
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
                if (widget.units != null) ...[
                  const SizedBox(width: 8),
                  Center(child: _unitSwitch()),
                ],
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
                        TextSpan(text: _text(value), style: display(38)),
                        if (unit != null) TextSpan(text: ' $unit', style: body(17, color: muted, weight: 600)),
                      ])),
                    ),
                  ),
                ),
              ),
              _round(Icons.add, 'Increase', 1),
            ]),
            const SizedBox(height: 18),
            PillButton(label: 'Done', onPressed: () => Navigator.of(context).pop(_result)),
          ],
        ),
      ),
    );
  }
}
