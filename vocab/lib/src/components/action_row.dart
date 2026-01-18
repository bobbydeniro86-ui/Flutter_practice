import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A simple tappable row for action dialogs.
/// 
/// Includes defensive programming to prevent crashes from rapid taps
/// or null callbacks.
class ActionRow extends StatefulWidget {
  const ActionRow({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<ActionRow> {
  bool _isTapping = false;

  void _handleTap() {
    // Debounce rapid taps
    if (_isTapping) return;
    
    _isTapping = true;
    
    try {
      widget.onTap();
    } catch (e) {
      if (kDebugMode) debugPrint('ActionRow.onTap error: $e');
    } finally {
      // Reset after a brief delay to allow for navigation
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _isTapping = false;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sanitize label for display
    final displayLabel = widget.label.isEmpty 
        ? 'Action' 
        : (widget.label.length > 50 
            ? '${widget.label.substring(0, 50)}...' 
            : widget.label);
    
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Align(
          alignment: Alignment.center,
          child: Text(
            displayLabel,
            style: TextStyle(
              color: widget.color,
              fontSize: 13,
              fontWeight: FontWeight.w300,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
