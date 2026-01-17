import 'package:flutter/material.dart';
import '../models/tree_node.dart';
import '../services/tree_service.dart';

class TreeItemWidget extends StatelessWidget {
  final TreeNode node;
  final int depth;
  final TreeService treeService;
  final VoidCallback onChanged;
  final bool isLastChild;
  final List<bool> ancestorIsLastChild;

  const TreeItemWidget({
    super.key,
    required this.node,
    required this.depth,
    required this.treeService,
    required this.onChanged,
    this.isLastChild = false,
    this.ancestorIsLastChild = const [],
  });

  @override
  Widget build(BuildContext context) {
    final hasChildren = node.hasChildren;
    final indentWidth = 28.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Threading guide lines
              ...List.generate(depth, (index) {
                final isLast = index < ancestorIsLastChild.length && ancestorIsLastChild[index];
                return CustomPaint(
                  size: Size(indentWidth, double.infinity),
                  painter: ThreadLinePainter(
                    showVerticalLine: !isLast,
                    showHorizontalLine: false,
                  ),
                );
              }),
              
              // Collapse/expand indicator or connector
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: hasChildren
                    ? () async {
                        await treeService.toggleCollapse(node.id);
                        onChanged();
                      }
                    : null,
                child: SizedBox(
                  width: indentWidth,
                  child: CustomPaint(
                    painter: ThreadLinePainter(
                      showVerticalLine: !isLastChild,
                      showHorizontalLine: true,
                      isConnector: true,
                    ),
                    child: hasChildren
                        ? Center(
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1a1a1a),
                                borderRadius: BorderRadius.circular(2),
                                border: Border.all(
                                  color: const Color(0xFF333333),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                node.isCollapsed
                                    ? Icons.chevron_right
                                    : Icons.expand_more,
                                size: 12,
                                color: const Color(0xFF999999),
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              
              // Content area
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    // Tapping anywhere on the content area toggles collapse, Reddit-style
                    await treeService.toggleCollapse(node.id);
                    onChanged();
                  },
                  onLongPress: () {
                    _showContextMenu(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    child: Text(
                      node.text.isEmpty ? '(empty)' : node.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                        color: node.text.isEmpty
                            ? const Color(0xFF4d4d4d)
                            : const Color(0xFFFFFFFF),
                        fontStyle: node.text.isEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showEditDialog(BuildContext context) {
    final controller = TextEditingController(text: node.text);
    
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0C0C0C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        title: const Text(
          'Edit Item',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 1, color: const Color(0xFF1C1C1C)),
              const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: null,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 15,
                fontWeight: FontWeight.w300,
              ),
              decoration: InputDecoration(
                hintText: 'Enter text...',
                hintStyle: const TextStyle(
                  color: Color(0xFF8C8C8C),
                  fontWeight: FontWeight.w300,
                ),
                filled: true,
                fillColor: const Color(0xFF0C0C0C),
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0xFF1C1C1C),
                    width: 0.7,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0xFF1C1C1C),
                    width: 0.7,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0x4DFFFFFF),
                    width: 0.7,
                  ),
                ),
              ),
            ),
          ],
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Color(0xFF8C8C8C),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    await treeService.updateNodeText(node.id, controller.text);
                    if (context.mounted) {
                      Navigator.pop(context);
                      onChanged();
                    }
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0C0C0C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        title: const Text(
          'Options',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        content: SizedBox(
          width: 320,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(height: 1, color: const Color(0xFF1C1C1C)),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showEditDialog(context);
                },
                style: TextButton.styleFrom(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  overlayColor: Colors.transparent,
                ),
                child: const Text(
                  'Edit',
                  style: TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 13,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _addChild(context);
                },
                style: TextButton.styleFrom(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  overlayColor: Colors.transparent,
                ),
                child: const Text(
                  'Add Child',
                  style: TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 13,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _deleteNode(context);
                },
                style: TextButton.styleFrom(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  overlayColor: Colors.transparent,
                ),
                child: const Text(
                  'Delete',
                  style: TextStyle(
                    color: Color(0xFF8b6b6b),
                    fontSize: 13,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  void _addChild(BuildContext context) async {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0C0C0C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        title: const Text(
          'Add Child Item',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 1, color: const Color(0xFF1C1C1C)),
              const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: null,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 14,
                fontWeight: FontWeight.w300,
              ),
              decoration: InputDecoration(
                hintText: 'Enter text...',
                hintStyle: const TextStyle(
                  color: Color(0xFF8C8C8C),
                  fontWeight: FontWeight.w300,
                ),
                filled: true,
                fillColor: const Color(0xFF0C0C0C),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0xFF1C1C1C),
                    width: 0.7,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0xFF1C1C1C),
                    width: 0.7,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: Color(0x4DFFFFFF),
                    width: 0.7,
                  ),
                ),
              ),
            ),
          ],
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Color(0xFF8C8C8C),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    if (controller.text.trim().isNotEmpty) {
                      await treeService.createNode(
                        text: controller.text.trim(),
                        parentId: node.id,
                      );
                      
                      // Auto-expand parent if collapsed
                      if (node.isCollapsed) {
                        await treeService.toggleCollapse(node.id);
                      }
                      
                      if (context.mounted) {
                        Navigator.pop(context);
                        onChanged();
                      }
                    }
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _deleteNode(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0C0C0C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        title: const Text(
          'Delete Item',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(height: 1, color: const Color(0xFF1C1C1C)),
              const SizedBox(height: 12),
              Text(
                node.hasChildren
                    ? 'This will delete the item and all its children. Continue?'
                    : 'Delete this item?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF8C8C8C),
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Color(0xFF8C8C8C),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    await treeService.deleteNode(node.id);
                    if (context.mounted) {
                      Navigator.pop(context);
                      onChanged();
                    }
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(
                      color: Color(0xFF8b6b6b),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ThreadLinePainter extends CustomPainter {
  final bool showVerticalLine;
  final bool showHorizontalLine;
  final bool isConnector; // true for the item's own connector column

  ThreadLinePainter({
    required this.showVerticalLine,
    required this.showHorizontalLine,
    this.isConnector = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF333333)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Vertical line (sibling connection)
    if (showVerticalLine) {
      if (isConnector) {
        // For the connector column: draw from center down (to connect to next sibling)
        canvas.drawLine(
          Offset(size.width / 2, size.height / 2),
          Offset(size.width / 2, size.height),
          paint,
        );
      } else {
        // For ancestor columns: draw full height
        canvas.drawLine(
          Offset(size.width / 2, 0),
          Offset(size.width / 2, size.height),
          paint,
        );
      }
    }

    // Horizontal line (to content)
    if (showHorizontalLine) {
      // Draw from left edge to center, then from center to right
      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height / 2),
        paint,
      );
      canvas.drawLine(
        Offset(size.width / 2, size.height / 2),
        Offset(size.width, size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ThreadLinePainter oldDelegate) {
    return oldDelegate.showVerticalLine != showVerticalLine ||
           oldDelegate.showHorizontalLine != showHorizontalLine ||
           oldDelegate.isConnector != isConnector;
  }
}
