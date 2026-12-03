import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ui.dart';

/// Opens a scroll wheel with a vibration tick on every step.
/// Returns the chosen value, or null when the sheet is dismissed.
Future<num?> showWheelPicker(
  BuildContext context, {
  required String title,
  required num min,
  required num max,
  required num step,
  required num initial,
  required String Function(num) text,
}) {
  // Otherwise the keyboard of a text field returns when the sheet closes.
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<num>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _WheelSheet(title: title, min: min, max: max, step: step, initial: initial, text: text),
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
  });

  final String title;
  final num min, max, step, initial;
  final String Function(num) text;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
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

  static const _haptic = MethodChannel('nutrilens/haptic');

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
    duration: const Duration(milliseconds: 180),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: display(25, color: ink)),
            const SizedBox(height: 8),
            SizedBox(
              height: 250,
              child: Semantics(
                label: widget.title,
                value: widget.text(_value(_index)),
                increasedValue: widget.text(_value((_index + 1).clamp(0, _count - 1))),
                decreasedValue: widget.text(_value((_index - 1).clamp(0, _count - 1))),
                onIncrease: () => _step(1),
                onDecrease: () => _step(-1),
                child: ExcludeSemantics(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 58,
                        decoration: BoxDecoration(
                          color: const Color(0x2EF4B41A),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: haldi, width: 2),
                        ),
                      ),
                      ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
                          stops: [0, .22, .78, 1],
                        ).createShader(r),
                        blendMode: BlendMode.dstIn,
                        child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context)
                            .copyWith(dragDevices: PointerDeviceKind.values.toSet(), scrollbars: false),
                        child: ListWheelScrollView.useDelegate(
                          key: const Key('wheel'),
                          controller: _scroll,
                          itemExtent: 56,
                          // A flatter wheel keeps the side rows readable.
                          diameterRatio: 2.4,
                          squeeze: 1.05,
                          overAndUnderCenterOpacity: .45,
                          physics: const FixedExtentScrollPhysics(parent: BouncingScrollPhysics()),
                          onSelectedItemChanged: _changed,
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: _count,
                            builder: (_, i) {
                              final on = i == _index;
                              return Center(
                                child: Text(
                                  widget.text(_value(i)),
                                  style: on ? display(32, color: pine) : body(22, color: muted, weight: 500),
                                ),
                              );
                            },
                          ),
                        ),
                      )),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SweepButton(label: 'Done', icon: Icons.check, onPressed: () => Navigator.of(context).pop(_value(_index))),
          ],
        ),
      ),
    );
  }
}
