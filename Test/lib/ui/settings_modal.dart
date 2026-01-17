import 'package:flutter/cupertino.dart';

import '../design/design.dart';
import '../generator/expression.dart';
import '../generator/expression_generator.dart';
import '../state/app_state.dart';

class SettingsModal extends StatelessWidget {
  final VoidCallback onConfigChanged;
  final AppState state;
  const SettingsModal({super.key, required this.onConfigChanged, required this.state});

  @override
  Widget build(BuildContext context) {
    return CupertinoPopupSurface(child: _Container(child: _Content(state: state, onConfigChanged: onConfigChanged)));
  }
}

class _Container extends StatelessWidget {
  final Widget child;
  const _Container({required this.child});

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: insets + 12),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          decoration: BoxDecoration(color: Design.card, border: Border.all(color: Design.cardOutline, width: 1)),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 270), child: child),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final AppState state;
  final VoidCallback onConfigChanged;
  const _Content({required this.state, required this.onConfigChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text('Settings', style: Design.title),
        ),
        Container(height: 1, color: Design.cardOutline),
        const SizedBox(height: 8),

        // Mode
        _Row(
          child: Row(children: [
            Expanded(child: Text('Mode', style: Design.body)),
            _Segmented(
              segments: const ['Manual', 'Paced'],
              index: state.mode == UsageMode.manual ? 0 : 1,
              onChanged: (i) {
                state.setMode(i == 0 ? UsageMode.manual : UsageMode.paced);
                onConfigChanged();
              },
            ),
          ]),
        ),

        if (state.mode == UsageMode.paced)
          _Row(
            child: Row(children: [
              Expanded(child: Text('Interval', style: Design.body)),
              _Segmented(
                segments: const ['0.75s', '1s', '1.5s', '2s'],
                index: _intervalIndex(state.interval),
                onChanged: (i) {
                  state.setInterval(_intervalFromIndex(i));
                  onConfigChanged();
                },
              ),
            ]),
          ),

        const SizedBox(height: 8),
        Text('Operators', style: Design.title),
        const SizedBox(height: 6),
        Wrap(spacing: 10, runSpacing: 8, children: [
          _CheckboxLabel(
            label: '+',
            checked: state.operators.contains(Operator.add),
            onChanged: (v) => _toggleOperator(state, Operator.add, v),
          ),
          _CheckboxLabel(
            label: '−',
            checked: state.operators.contains(Operator.subtract),
            onChanged: (v) => _toggleOperator(state, Operator.subtract, v),
          ),
          _CheckboxLabel(
            label: '×',
            checked: state.operators.contains(Operator.multiply),
            onChanged: (v) => _toggleOperator(state, Operator.multiply, v),
          ),
          _CheckboxLabel(
            label: '÷',
            checked: state.operators.contains(Operator.divide),
            onChanged: (v) => _toggleOperator(state, Operator.divide, v),
          ),
        ]),

        if (state.operators.contains(Operator.subtract)) ...[
          const SizedBox(height: 8),
          _Row(
            child: Row(children: [
              Expanded(child: Text('Result must be non-negative', style: Design.body)),
              _Checkbox(
                checked: state.subtractionNonNegative,
                onChanged: (v) => state.setSubtractionNonNegative(v),
              ),
            ]),
          ),
        ],

        const SizedBox(height: 8),
        Text('Operand Digit Ranges', style: Design.title),
        const SizedBox(height: 6),
        _Row(
          child: Row(children: [
            Expanded(child: Text('Same range for both operands', style: Design.body)),
            _Checkbox(checked: state.sameRange, onChanged: (v) => state.setSameRange(v)),
          ]),
        ),
        const SizedBox(height: 6),
        Text(state.sameRange ? 'Digits' : 'Operand A Digits', style: Design.body),
        const SizedBox(height: 6),
        Wrap(spacing: 10, runSpacing: 8, children: _digitOptions(state.aDigits, (Set<DigitSize> s) => state.setADigits(s))),
        if (!state.sameRange) ...[
          const SizedBox(height: 8),
          Text('Operand B Digits', style: Design.body),
          const SizedBox(height: 6),
          Wrap(spacing: 10, runSpacing: 8, children: _digitOptions(state.bDigits, (Set<DigitSize> s) => state.setBDigits(s))),
        ],

        const SizedBox(height: 8),
        Text('Solution Visibility', style: Design.title),
        const SizedBox(height: 6),
        _Row(
          child: Row(children: [
            Expanded(child: Text('Brief solution fade', style: Design.body)),
            _Checkbox(
              checked: state.solutionMode == SolutionMode.briefFade,
              onChanged: (v) => state.setSolutionMode(v ? SolutionMode.briefFade : SolutionMode.none),
            ),
          ]),
        ),
      ],
    );
  }

  static void _toggleOperator(AppState state, Operator op, bool v) {
    final ops = state.operators.toSet();
    if (v) {
      ops.add(op);
    } else {
      ops.remove(op);
    }
    state.setOperators(ops);
  }

  static int _intervalIndex(PaceInterval i) {
    if (i.duration.inMilliseconds == 750) return 0;
    if (i.duration.inMilliseconds == 1000) return 1;
    if (i.duration.inMilliseconds == 1500) return 2;
    return 3;
  }

  static PaceInterval _intervalFromIndex(int i) {
    switch (i) {
      case 0:
        return PaceInterval(const Duration(milliseconds: 750));
      case 1:
        return PaceInterval(const Duration(milliseconds: 1000));
      case 2:
        return PaceInterval(const Duration(milliseconds: 1500));
      default:
        return PaceInterval(const Duration(milliseconds: 2000));
    }
  }

  List<Widget> _digitOptions(Set<DigitSize> selected, void Function(Set<DigitSize>) onChanged) {
    List<(String, DigitSize)> opts = [
      ('1-digit', DigitSize.d1),
      ('2-digit', DigitSize.d2),
      ('3-digit', DigitSize.d3),
      ('4-digit', DigitSize.d4),
    ];
    return opts
        .map((e) => _CheckboxLabel(
              label: e.$1,
              checked: selected.contains(e.$2),
              onChanged: (v) {
                final s = selected.toSet();
                if (v) {
                  s.add(e.$2);
                } else {
                  s.remove(e.$2);
                }
                // Auto-expand internally handled by generator; here just pass raw selection.
                onChanged(s);
              },
            ))
        .toList();
  }
}

class _Row extends StatelessWidget {
  final Widget child;
  const _Row({required this.child});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: child,
    );
  }
}

class _Checkbox extends StatelessWidget {
  final bool checked;
  final ValueChanged<bool> onChanged;
  const _Checkbox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!checked),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 10),
          Container(
            width: 19,
            height: 19,
            decoration: BoxDecoration(
              color: checked ? Design.card : Design.background,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: Design.primaryText, width: 0.8),
            ),
            child: checked
                ? const Center(child: Icon(CupertinoIcons.check_mark, size: 14, color: Design.primaryText))
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _CheckboxLabel extends StatelessWidget {
  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;
  const _CheckboxLabel({required this.label, required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!checked),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Design.body),
          _Checkbox(checked: checked, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  final List<String> segments;
  final int index;
  final ValueChanged<int> onChanged;
  const _Segmented({required this.segments, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return CupertinoSlidingSegmentedControl<int>(
      groupValue: index,
      children: {
        for (int i = 0; i < segments.length; i++) i: Text(segments[i], style: Design.body.copyWith(color: Design.primaryText)),
      },
      onValueChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
