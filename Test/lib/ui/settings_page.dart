import 'package:flutter/cupertino.dart';

import '../design/design.dart';
import '../generator/expression.dart';
import '../generator/expression_generator.dart';
import '../state/app_state.dart';

class FadePageRoute<T> extends PageRouteBuilder<T> {
  FadePageRoute({required Widget child})
    : super(
        transitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (context, animation, secondaryAnimation) => child,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      );
}

class SettingsPage extends StatefulWidget {
  final AppState state;
  final VoidCallback onConfigChanged;
  const SettingsPage({
    super.key,
    required this.state,
    required this.onConfigChanged,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    _disposed = true;
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (_disposed || !mounted) return;
    setState(() {});
  }

  void _toggleOperator(AppState state, Operator op, bool v) {
    final ops = state.operators.toSet();
    if (v) {
      ops.add(op);
    } else {
      if (ops.length > 1) {
        ops.remove(op);
      }
    }
    state.setOperators(ops);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        backgroundColor: Design.background,
        border: const Border(bottom: Design.hairline),
        leading: Transform.translate(
          offset: const Offset(-12, 0),
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: () => Navigator.of(context).pop(),
            child: const Icon(
              CupertinoIcons.back,
              size: 16,
              color: Design.primaryText,
            ),
          ),
        ),
        middle: const Text('Settings', style: Design.title),
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: ListView(
                physics: const ClampingScrollPhysics(),
                children: [
                  const SizedBox(height: Design.s),
                  _SectionTitle('Pace'),
                  const _SectionDivider(),
                  _RadioOption(
                    'Manual',
                    state.mode == UsageMode.manual,
                    () {
                      state.setMode(UsageMode.manual);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '0.5s',
                    state.mode == UsageMode.paced &&
                        state.interval.duration.inMilliseconds == 500,
                    () {
                      state.setMode(UsageMode.paced);
                      state.setInterval(PaceInterval.s050);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '1s',
                    state.mode == UsageMode.paced &&
                        state.interval.duration.inMilliseconds == 1000,
                    () {
                      state.setMode(UsageMode.paced);
                      state.setInterval(PaceInterval.s100);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '1.5s',
                    state.mode == UsageMode.paced &&
                        state.interval.duration.inMilliseconds == 1500,
                    () {
                      state.setMode(UsageMode.paced);
                      state.setInterval(PaceInterval.s150);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '2s',
                    state.mode == UsageMode.paced &&
                        state.interval.duration.inMilliseconds == 2000,
                    () {
                      state.setMode(UsageMode.paced);
                      state.setInterval(PaceInterval.s200);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: Design.m),
                  _SectionTitle('Operators'),
                  const _SectionDivider(),
                  _RadioOption('+', state.operators.contains(Operator.add), () {
                    _toggleOperator(
                      state,
                      Operator.add,
                      !state.operators.contains(Operator.add),
                    );
                    widget.onConfigChanged();
                    setState(() {});
                  }),
                  _RadioOption(
                    '−',
                    state.operators.contains(Operator.subtract),
                    () {
                      _toggleOperator(
                        state,
                        Operator.subtract,
                        !state.operators.contains(Operator.subtract),
                      );
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '×',
                    state.operators.contains(Operator.multiply),
                    () {
                      _toggleOperator(
                        state,
                        Operator.multiply,
                        !state.operators.contains(Operator.multiply),
                      );
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '÷',
                    state.operators.contains(Operator.divide),
                    () {
                      _toggleOperator(
                        state,
                        Operator.divide,
                        !state.operators.contains(Operator.divide),
                      );
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: Design.m),
                  _SectionTitle('Operand A'),
                  const _SectionDivider(),
                  _RadioOption(
                    '1-digit',
                    state.aDigits.contains(DigitSize.d1),
                    () {
                      final s = state.aDigits.toSet();
                      if (s.contains(DigitSize.d1)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d1);
                        }
                      } else {
                        s.add(DigitSize.d1);
                      }
                      state.setADigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '2-digit',
                    state.aDigits.contains(DigitSize.d2),
                    () {
                      final s = state.aDigits.toSet();
                      if (s.contains(DigitSize.d2)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d2);
                        }
                      } else {
                        s.add(DigitSize.d2);
                      }
                      state.setADigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '3-digit',
                    state.aDigits.contains(DigitSize.d3),
                    () {
                      final s = state.aDigits.toSet();
                      if (s.contains(DigitSize.d3)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d3);
                        }
                      } else {
                        s.add(DigitSize.d3);
                      }
                      state.setADigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '4-digit',
                    state.aDigits.contains(DigitSize.d4),
                    () {
                      final s = state.aDigits.toSet();
                      if (s.contains(DigitSize.d4)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d4);
                        }
                      } else {
                        s.add(DigitSize.d4);
                      }
                      state.setADigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: Design.m),
                  _SectionTitle('Operand B'),
                  const _SectionDivider(),
                  _RadioOption(
                    '1-digit',
                    state.bDigits.contains(DigitSize.d1),
                    () {
                      final s = state.bDigits.toSet();
                      if (s.contains(DigitSize.d1)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d1);
                        }
                      } else {
                        s.add(DigitSize.d1);
                      }
                      state.setBDigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '2-digit',
                    state.bDigits.contains(DigitSize.d2),
                    () {
                      final s = state.bDigits.toSet();
                      if (s.contains(DigitSize.d2)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d2);
                        }
                      } else {
                        s.add(DigitSize.d2);
                      }
                      state.setBDigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '3-digit',
                    state.bDigits.contains(DigitSize.d3),
                    () {
                      final s = state.bDigits.toSet();
                      if (s.contains(DigitSize.d3)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d3);
                        }
                      } else {
                        s.add(DigitSize.d3);
                      }
                      state.setBDigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '4-digit',
                    state.bDigits.contains(DigitSize.d4),
                    () {
                      final s = state.bDigits.toSet();
                      if (s.contains(DigitSize.d4)) {
                        if (s.length > 1) {
                          s.remove(DigitSize.d4);
                        }
                      } else {
                        s.add(DigitSize.d4);
                      }
                      state.setBDigits(s);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: Design.m),
                  _SectionTitle('Brief solution fade'),
                  const _SectionDivider(),
                  _RadioOption(
                    'No solution',
                    state.solutionMode == SolutionMode.none,
                    () {
                      state.setSolutionMode(SolutionMode.none);
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '0.1 seconds',
                    state.solutionMode == SolutionMode.briefFade &&
                        state.solutionFade.inMilliseconds == 100,
                    () {
                      state.setSolutionMode(SolutionMode.briefFade);
                      state.setSolutionFade(const Duration(milliseconds: 100));
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '0.2 seconds',
                    state.solutionMode == SolutionMode.briefFade &&
                        state.solutionFade.inMilliseconds == 200,
                    () {
                      state.setSolutionMode(SolutionMode.briefFade);
                      state.setSolutionFade(const Duration(milliseconds: 200));
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  _RadioOption(
                    '0.3 seconds',
                    state.solutionMode == SolutionMode.briefFade &&
                        state.solutionFade.inMilliseconds == 300,
                    () {
                      state.setSolutionMode(SolutionMode.briefFade);
                      state.setSolutionFade(const Duration(milliseconds: 300));
                      widget.onConfigChanged();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: Design.l),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Design.s),
      child: Text(title, style: Design.title.copyWith(fontSize: 14)),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Design.s),
      child: Container(height: 1, color: Design.cardOutline),
    );
  }
}

class _RadioOption extends StatelessWidget {
  final String label;
  final bool checked;
  final VoidCallback onTap;
  const _RadioOption(this.label, this.checked, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: Design.s,
          horizontal: Design.s,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: checked ? Design.primaryText : Design.secondaryText,
                  width: 0.7,
                ),
              ),
              child: checked
                  ? Center(
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Design.primaryText,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: Design.s),
            Expanded(child: Text(label, style: Design.body.copyWith(fontSize: 13))),
          ],
        ),
      ),
    );
  }
}
