import 'package:flutter/cupertino.dart';

import '../design/design.dart';
import '../state/app_state.dart';
import '../generator/expression.dart';
import 'settings_page.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final Set<int> _activePointers = {};
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _activePointers.clear();
    super.dispose();
  }

  void _handleTwoFingerTapIfApplicable() {
    if (_disposed || !mounted) return;
    final inherited = InheritedAppState.maybeOf(context);
    if (inherited == null) return; // Guard: no state available
    if (_activePointers.length == 2) {
      inherited.state.togglePauseByTwoFingerTap();
      inherited.onTickConfigChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final inherited = InheritedAppState.maybeOf(context);
    if (inherited == null) {
      // Defensive: show loading state if inherited state not yet available
      return const CupertinoPageScaffold(
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    final state = inherited.state;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        backgroundColor: Design.background,
        border: const Border(bottom: Design.hairline),
        middle: const SizedBox.shrink(),
        trailing: Padding(
          padding: const EdgeInsets.only(right: 6, top: 2),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () async {
              await Navigator.of(context).push(
                FadePageRoute(child: SettingsPage(state: state, onConfigChanged: inherited.onTickConfigChanged)),
              );
              state.refreshAfterSettings();
              inherited.onTickConfigChanged();
            },
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                children: const [
                  Positioned(
                    right: 0,
                    top: 13,
                    child: Icon(CupertinoIcons.ellipsis_vertical, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      child: Listener(
        onPointerDown: (e) {
          _activePointers.add(e.pointer);
        },
        onPointerUp: (e) {
          _handleTwoFingerTapIfApplicable();
          _activePointers.remove(e.pointer);
        },
        onPointerCancel: (e) {
          // Clear stale pointer if cancelled without up event
          _activePointers.remove(e.pointer);
        },
        child: GestureDetector(
          onVerticalDragEnd: (_) {
            if (_disposed || state.isDisposed) return;
            if (state.mode == UsageMode.manual) {
              state.advance();
            }
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: state,
            builder: (context, _) {
              final Expression? current = state.current;
              final Expression? prev = state.previous;
              final showingSolution = state.showingSolution;
              return SafeArea(
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(0, -20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (current != null && !showingSolution)
                            Text(
                              '${current.a} ${current.symbol} ${current.b}',
                              style: Design.content,
                              textAlign: TextAlign.center,
                            ),
                          if (showingSolution && prev != null)
                            Text(
                              '${prev.solution}',
                              style: Design.content.copyWith(color: Design.secondaryText),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
