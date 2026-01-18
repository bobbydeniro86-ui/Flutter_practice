import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../models/tree_node.dart';
import '../services/tree_service.dart';
import '../styles/app_colors.dart';
import '../components/action_row.dart';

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
    final indentWidth = 30.0;
    // Explicit controls for connector dash and gap
    const double dashLength = 16.0; // horizontal dash length inside connector column
    const double desiredGap = 10.0; // visual gap between dash end and start of text

    // Compute padding so that the visual gap stays constant regardless of dash length.
    // gapPaddingLeft = desiredGap - (space remaining in connector column after dash)
    // remaining = indentWidth/2 - dashLength
    double gapPaddingLeft = desiredGap - (indentWidth / 2 - dashLength);
    if (gapPaddingLeft < 0) gapPaddingLeft = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Threading guide lines for ancestors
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
                      dashLength: dashLength,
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
                                  color: AppColors.accent,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                node.isCollapsed
                                    ? Icons.chevron_right
                                    : Icons.expand_more,
                                size: 12,
                                color: AppColors.secondaryText,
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
                    // Tapping anywhere on the content area toggles collapse
                    await treeService.toggleCollapse(node.id);
                    onChanged();
                  },
                  onLongPress: () {
                    _showContextMenu(context);
                  },
                  child: Container(
                    padding: EdgeInsets.fromLTRB(gapPaddingLeft, 10, 8, 8),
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
                            : AppColors.primaryText,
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

  void _showContextMenu(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: CupertinoPopupSurface(
            isSurfacePainted: true,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        node.text.length > 30
                            ? '${node.text.substring(0, 30)}...'
                            : node.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    ActionRow(
                      label: 'Edit',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _showEditDialog(context);
                      },
                    ),
                    ActionRow(
                      label: 'Add Child',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _addChild(context);
                      },
                    ),
                    ActionRow(
                      label: 'Delete',
                      color: AppColors.destructive,
                      onTap: () {
                        Navigator.pop(ctx);
                        _deleteNode(context);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final controller = TextEditingController(text: node.text);

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        final viewInsets = MediaQuery.viewInsetsOf(ctx);
        return AnimatedPadding(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: viewInsets.bottom + 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: CupertinoPopupSurface(
                isSurfacePainted: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    color: AppColors.card,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            'Edit Item',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(height: 1, color: AppColors.cardOutline),
                        const SizedBox(height: 12),
                        CupertinoTextField(
                          controller: controller,
                          placeholder: 'Enter text...',
                          autofocus: true,
                          maxLines: null,
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                          ),
                          placeholderStyle: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                          ),
                          cursorColor: AppColors.primaryText,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.cardOutline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ActionRow(
                          label: 'Save',
                          color: AppColors.primaryText,
                          onTap: () async {
                            if (controller.text.trim().isNotEmpty) {
                              await treeService.updateNodeText(
                                node.id,
                                controller.text.trim(),
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                onChanged();
                              }
                            }
                          },
                        ),
                        const SizedBox(height: 4),
                        ActionRow(
                          label: 'Cancel',
                          color: AppColors.secondaryText,
                          onTap: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _addChild(BuildContext context) {
    final controller = TextEditingController();

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        final viewInsets = MediaQuery.viewInsetsOf(ctx);
        return AnimatedPadding(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: viewInsets.bottom + 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: CupertinoPopupSurface(
                isSurfacePainted: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    color: AppColors.card,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            'Add Child',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(height: 1, color: AppColors.cardOutline),
                        const SizedBox(height: 12),
                        CupertinoTextField(
                          controller: controller,
                          placeholder: 'Enter text...',
                          autofocus: true,
                          maxLines: null,
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                          ),
                          placeholderStyle: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                          ),
                          cursorColor: AppColors.primaryText,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.cardOutline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ActionRow(
                          label: 'Add',
                          color: AppColors.primaryText,
                          onTap: () async {
                            if (controller.text.trim().isNotEmpty) {
                              await treeService.createNode(
                                text: controller.text.trim(),
                                parentId: node.id,
                              );
                              // Auto-expand parent if collapsed
                              if (node.isCollapsed) {
                                await treeService.toggleCollapse(node.id);
                              }
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                onChanged();
                              }
                            }
                          },
                        ),
                        const SizedBox(height: 4),
                        ActionRow(
                          label: 'Cancel',
                          color: AppColors.secondaryText,
                          onTap: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _deleteNode(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: CupertinoPopupSurface(
            isSurfacePainted: true,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Delete Item',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 12),
                    Text(
                      node.hasChildren
                          ? 'This will delete the item and all its children. Continue?'
                          : 'Delete this item?',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ActionRow(
                      label: 'Delete',
                      color: AppColors.destructive,
                      onTap: () async {
                        await treeService.deleteNode(node.id);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          onChanged();
                        }
                      },
                    ),
                    const SizedBox(height: 4),
                    ActionRow(
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ThreadLinePainter extends CustomPainter {
  final bool showVerticalLine;
  final bool showHorizontalLine;
  final bool isConnector;
  final double dashLength;

  ThreadLinePainter({
    required this.showVerticalLine,
    required this.showHorizontalLine,
    this.isConnector = false,
    this.dashLength = 16.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accent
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
      final double dashStart = size.width / 2;
      final double dashEnd = dashStart + dashLength;
      
      // Draw vertical part (from top to center)
      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height / 2),
        paint,
      );
      // Draw horizontal part (dash line)
      canvas.drawLine(
        Offset(dashStart, size.height / 2),
        Offset(dashEnd, size.height / 2),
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
