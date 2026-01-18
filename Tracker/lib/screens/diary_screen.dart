import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/tree_node.dart';
import '../services/diary_service.dart';
import '../widgets/tree_item_widget.dart';
import '../styles/app_colors.dart';
import '../components/action_row.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  final DiaryService _diaryService = DiaryService();
  final ScrollController _scrollController = ScrollController();
  List<TreeNode> _visibleNodes = [];
  bool _isLoading = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    // Expand to today FIRST, then load and show
    Future.microtask(() async {
      await _diaryService.expandToToday();
      if (mounted) {
        _loadDiary();
        setState(() => _isInitialized = true);
        await _scrollToToday(animated: false);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadDiary() {
    if (!mounted) return;
    setState(() {
      _visibleNodes = _diaryService.getFlattenedVisibleTree();
    });
  }

  Future<void> _jumpToToday() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await _diaryService.expandToToday();
      _loadDiary();
      await _scrollToToday(animated: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _scrollToToday({required bool animated}) async {
    // Wait longer for the ListView to render and calculate sizes
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    final todayId = _diaryService.getTodayNodeId();
    final index = _visibleNodes.indexWhere((n) => n.id == todayId);
    if (index < 0) return;

    final rowHeight = 46.0; // Row height with padding
    
    // Center today's date in the viewport
    // Calculate offset to place today's row roughly in the middle
    final viewportHeight = _scrollController.position.viewportDimension;
    final centerOffset = (viewportHeight / 2) - (rowHeight / 2);
    final targetOffset = (index * rowHeight) - centerOffset;
    
    final maxScroll = _scrollController.position.maxScrollExtent;
    final clampedOffset = targetOffset.clamp(0.0, maxScroll);

    if (animated) {
      await _scrollController.animateTo(
        clampedOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(clampedOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.pop(context),
          child: const Icon(
            CupertinoIcons.back,
            size: 14,
            color: AppColors.primaryText,
          ),
        ),
        titleSpacing: 0,
        title: const Text(
          'Diary',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 18,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        actions: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _isLoading ? null : _jumpToToday,
            child: Icon(
              CupertinoIcons.calendar_today,
              size: 18,
              color: _isLoading ? AppColors.accent : AppColors.secondaryText,
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _showDiaryMenu,
            child: const Icon(
              CupertinoIcons.ellipsis_vertical,
              size: 18,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: !_isInitialized
          ? const SizedBox.shrink() // Empty until ready
          : _visibleNodes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    CupertinoIcons.book,
                    size: 48,
                    color: AppColors.accent,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Your diary is ready',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap calendar icon to go to today',
                    style: TextStyle(
                      color: Color(0xFF4d4d4d),
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                int maxDepth = 0;
                for (var node in _visibleNodes) {
                  final depth = _diaryService.getDepth(node.id);
                  if (depth > maxDepth) maxDepth = depth;
                }

                final indentWidth = (maxDepth + 1) * 30.0;
                final contentMinWidth = 120.0;
                final totalMinWidth = 16.0 + indentWidth + contentMinWidth + 20.0;

                final scrollableWidth = totalMinWidth > constraints.maxWidth
                    ? totalMinWidth
                    : constraints.maxWidth;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: scrollableWidth,
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(bottom: 40, left: 16, top: 8),
                      itemCount: _visibleNodes.length,
                      itemBuilder: (context, index) {
                        final node = _visibleNodes[index];
                        final depth = _diaryService.getDepth(node.id);
                        final isFixed = _diaryService.isFixedNode(node.id);

                        bool isLastChild = false;
                        if (node.parentId != null) {
                          final parent = _diaryService.getNode(node.parentId!);
                          if (parent != null) {
                            final siblings = _diaryService.getChildren(parent.id);
                            isLastChild = siblings.isNotEmpty && siblings.last.id == node.id;
                          }
                        } else {
                          final years = _diaryService.getYearNodes();
                          isLastChild = years.isNotEmpty && years.last.id == node.id;
                        }

                        final ancestorIsLastChild = <bool>[];
                        TreeNode? current = node;
                        final ancestors = <TreeNode>[];

                        while (current != null && current.parentId != null) {
                          current = _diaryService.getNode(current.parentId!);
                          if (current != null) {
                            ancestors.insert(0, current);
                          }
                        }

                        for (final ancestor in ancestors) {
                          if (ancestor.parentId != null) {
                            final grandparent = _diaryService.getNode(ancestor.parentId!);
                            if (grandparent != null) {
                              final siblings = _diaryService.getChildren(grandparent.id);
                              ancestorIsLastChild.add(
                                siblings.isNotEmpty && siblings.last.id == ancestor.id,
                              );
                            }
                          } else {
                            final years = _diaryService.getYearNodes();
                            ancestorIsLastChild.add(
                              years.isNotEmpty && years.last.id == ancestor.id,
                            );
                          }
                        }

                        return DiaryItemWidget(
                          key: ValueKey('${node.id}_${isLastChild}_${ancestorIsLastChild.join('_')}'),
                          node: node,
                          depth: depth,
                          diaryService: _diaryService,
                          onChanged: _loadDiary,
                          isLastChild: isLastChild,
                          ancestorIsLastChild: ancestorIsLastChild,
                          isFixed: isFixed,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _showDiaryMenu() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 270),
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
                        'Diary Menu',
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
                    const SizedBox(height: 8),
                    ActionRow(
                      label: 'Statistics',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _showStats();
                      },
                    ),
                    ActionRow(
                      label: 'Clear All Entries',
                      color: AppColors.destructive,
                      onTap: () {
                        Navigator.pop(ctx);
                        _clearAllEntries();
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

  void _showStats() {
    final stats = _diaryService.getStats();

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
                        'Diary Statistics',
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
                    _buildStatRow('Total Entries', stats['totalEntries'].toString()),
                    _buildStatRow('Max Depth', stats['maxDepth'].toString()),
                    const SizedBox(height: 8),
                    ActionRow(
                      label: 'Close',
                      color: AppColors.primaryText,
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

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 14,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.3,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 14,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  void _clearAllEntries() {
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
                        'Clear All Entries',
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
                    const Text(
                      'This will permanently delete all your diary entries. Date structure will remain. This cannot be undone.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ActionRow(
                      label: 'Delete All',
                      color: AppColors.destructive,
                      onTap: () async {
                        await _diaryService.clearAll();
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          _loadDiary();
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

/// Diary-specific tree item widget with fixed node handling
class DiaryItemWidget extends StatelessWidget {
  final TreeNode node;
  final int depth;
  final DiaryService diaryService;
  final VoidCallback onChanged;
  final bool isLastChild;
  final List<bool> ancestorIsLastChild;
  final bool isFixed;

  const DiaryItemWidget({
    super.key,
    required this.node,
    required this.depth,
    required this.diaryService,
    required this.onChanged,
    required this.isLastChild,
    required this.ancestorIsLastChild,
    required this.isFixed,
  });

  @override
  Widget build(BuildContext context) {
    final hasChildren = node.hasChildren;
    final indentWidth = 28.0;
    const double dashLength = 16.0;
    const double desiredGap = 8.0;

    double gapPaddingLeft = desiredGap - (indentWidth / 2 - dashLength);
    if (gapPaddingLeft < 0) gapPaddingLeft = 0;

    // Hierarchy: Years/Months (dim, no menu), Dates (dim, add-child only), User entries (white, full menu)
    final isYear = diaryService.isYearNode(node.id);
    final isMonth = diaryService.isMonthNode(node.id);
    final isDate = diaryService.isDateNode(node.id);
    final isUserEntry = !isFixed; // depth >= 4
    
    // Show expand button rules:
    // - Year/Month: always (they lazy-load children)
    // - Date: only if it already has children
    // - User entries: only if they have children
    final canExpand = isYear || isMonth || (isDate && hasChildren) || (!isFixed && hasChildren);
    
    // All text white, same styling throughout
    final textColor = node.text.isEmpty ? const Color(0xFF4d4d4d) : AppColors.primaryText;
    
    final showFullMenu = isUserEntry && depth >= 4; // Full edit/add/delete
    final showAddChildOnly = isDate; // Date: add child only
    final showNoMenu = isYear || isMonth; // No menu for years/months

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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

              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: canExpand
                    ? () async {
                        await diaryService.toggleCollapse(node.id);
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
                    child: canExpand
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

              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await diaryService.toggleCollapse(node.id);
                    onChanged();
                  },
                  onLongPress: showNoMenu ? null : () => _showContextMenu(context),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(gapPaddingLeft, 10, 8, 10),
                    child: Text(
                      node.text.isEmpty ? '(empty)' : node.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                        color: textColor,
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
    final isYear = diaryService.isYearNode(node.id);
    final isMonth = diaryService.isMonthNode(node.id);
    final isDate = diaryService.isDateNode(node.id);
    
    // Years/Months: no context menu
    if (isYear || isMonth) return;
    
    // Dates: only "Add Child"
    if (isDate) {
      _addChild(context);
      return;
    }
    
    // User entries: full menu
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
                        _deleteEntry(context);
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
                            'Edit Entry',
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
                              await diaryService.updateEntryText(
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
                              await diaryService.createEntry(
                                text: controller.text.trim(),
                                parentId: node.id,
                              );
                              if (node.isCollapsed) {
                                await diaryService.toggleCollapse(node.id);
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

  void _deleteEntry(BuildContext context) {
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
                        'Delete Entry',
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
                          ? 'This will delete the entry and all its children. Continue?'
                          : 'Delete this entry?',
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
                        await diaryService.deleteEntry(node.id);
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

/// Copy of ThreadLinePainter for diary screen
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

    if (showVerticalLine) {
      if (isConnector) {
        canvas.drawLine(
          Offset(size.width / 2, size.height / 2),
          Offset(size.width / 2, size.height),
          paint,
        );
      } else {
        canvas.drawLine(
          Offset(size.width / 2, 0),
          Offset(size.width / 2, size.height),
          paint,
        );
      }
    }

    if (showHorizontalLine) {
      final double dashStart = size.width / 2;
      final double dashEnd = dashStart + dashLength;

      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height / 2),
        paint,
      );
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
