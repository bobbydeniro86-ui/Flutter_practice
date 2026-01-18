import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import '../models/tree_node.dart';
import '../services/tree_service.dart';
import '../widgets/tree_item_widget.dart';
import '../styles/app_colors.dart';
import '../components/action_row.dart';
import 'diary_screen.dart';

class TreeScreen extends StatefulWidget {
  const TreeScreen({super.key});

  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _TreeScreenState extends State<TreeScreen> {
  final TreeService _treeService = TreeService();
  List<TreeNode> _visibleNodes = [];

  @override
  void initState() {
    super.initState();
    _loadTree();
  }

  void _loadTree() {
    setState(() {
      _visibleNodes = _treeService.getFlattenedVisibleTree();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 24,
        title: const Text(
          'Lists',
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
            onPressed: _showMainMenu,
            child: const Icon(
              CupertinoIcons.ellipsis_vertical,
              size: 18,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _visibleNodes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    CupertinoIcons.list_bullet_indent,
                    size: 48,
                    color: AppColors.accent,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No items yet',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap + to add your first item',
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
                  final depth = _treeService.getDepth(node.id);
                  if (depth > maxDepth) maxDepth = depth;
                }

                final indentWidth = (maxDepth + 1) * 30.0;
                final contentMinWidth = 120.0;
                final totalMinWidth =
                    16.0 + indentWidth + contentMinWidth + 20.0;

                final scrollableWidth = totalMinWidth > constraints.maxWidth
                    ? totalMinWidth
                    : constraints.maxWidth;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: scrollableWidth,
                    child: ListView.builder(
                      padding:
                          const EdgeInsets.only(bottom: 80, left: 16, top: 8),
                      itemCount: _visibleNodes.length,
                      itemBuilder: (context, index) {
                        final node = _visibleNodes[index];
                        final depth = _treeService.getDepth(node.id);

                        bool isLastChild = false;
                        if (node.parentId != null) {
                          final parent = _treeService.getNode(node.parentId!);
                          if (parent != null) {
                            final siblings =
                                _treeService.getChildren(parent.id);
                            isLastChild = siblings.isNotEmpty &&
                                siblings.last.id == node.id;
                          }
                        } else {
                          final roots = _treeService.getRootNodes();
                          isLastChild =
                              roots.isNotEmpty && roots.last.id == node.id;
                        }

                        final ancestorIsLastChild = <bool>[];
                        TreeNode? current = node;
                        final ancestors = <TreeNode>[];

                        while (current != null && current.parentId != null) {
                          current = _treeService.getNode(current.parentId!);
                          if (current != null) {
                            ancestors.insert(0, current);
                          }
                        }

                        for (final ancestor in ancestors) {
                          if (ancestor.parentId != null) {
                            final grandparent =
                                _treeService.getNode(ancestor.parentId!);
                            if (grandparent != null) {
                              final siblings =
                                  _treeService.getChildren(grandparent.id);
                              ancestorIsLastChild.add(
                                siblings.isNotEmpty &&
                                    siblings.last.id == ancestor.id,
                              );
                            }
                          } else {
                            final roots = _treeService.getRootNodes();
                            ancestorIsLastChild.add(
                              roots.isNotEmpty && roots.last.id == ancestor.id,
                            );
                          }
                        }

                        return TreeItemWidget(
                          key: ValueKey(
                              '${node.id}_${isLastChild}_${ancestorIsLastChild.join('_')}'),
                          node: node,
                          depth: depth,
                          treeService: _treeService,
                          onChanged: _loadTree,
                          isLastChild: isLastChild,
                          ancestorIsLastChild: ancestorIsLastChild,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _addRootItem() {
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
                            'Add Root',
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
                              await _treeService.createNode(
                                  text: controller.text.trim());
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                _loadTree();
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

  void _showMainMenu() {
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
                        'Menu',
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
                      label: 'Add Root',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _addRootItem();
                      },
                    ),
                    ActionRow(
                      label: 'Diary',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          CupertinoPageRoute(
                            builder: (context) => const DiaryScreen(),
                          ),
                        );
                      },
                    ),
                    ActionRow(
                      label: 'Statistics',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _showStats();
                      },
                    ),
                    ActionRow(
                      label: 'Import',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _importData();
                      },
                    ),
                    ActionRow(
                      label: 'Export',
                      color: AppColors.primaryText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _exportData();
                      },
                    ),
                    ActionRow(
                      label: 'Delete All',
                      color: AppColors.destructive,
                      onTap: () {
                        Navigator.pop(ctx);
                        _clearAll();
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
    final stats = _treeService.getStats();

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
                        'Statistics',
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
                    _buildStatRow('Total Items', stats['totalNodes'].toString()),
                    _buildStatRow('Root Items', stats['rootNodes'].toString()),
                    _buildStatRow('Max Depth', stats['maxDepth'].toString()),
                    _buildStatRow(
                        'Visible Items', _visibleNodes.length.toString()),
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

  void _importData() {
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
              constraints: const BoxConstraints(maxWidth: 340),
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
                            'Import Data',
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
                          'Paste exported data below:',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 100,
                          child: CupertinoTextField(
                            controller: controller,
                            placeholder: 'Paste JSON data...',
                            autofocus: true,
                            maxLines: null,
                            textAlignVertical: TextAlignVertical.top,
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 12,
                              fontWeight: FontWeight.w300,
                              fontFamily: 'monospace',
                            ),
                            placeholderStyle: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                              fontWeight: FontWeight.w300,
                            ),
                            cursorColor: AppColors.primaryText,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.cardOutline),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ActionRow(
                          label: 'Import',
                          color: AppColors.primaryText,
                          onTap: () async {
                            try {
                              final jsonData = controller.text.trim();
                              if (jsonData.isEmpty) {
                                throw Exception('No data provided');
                              }

                              final decoded = jsonDecode(jsonData);
                              if (decoded is! List) {
                                throw Exception('Invalid format: expected a list');
                              }

                              // Clear existing data first
                              await _treeService.clearAll();

                              final box = Hive.box<TreeNode>('tree_nodes');

                              for (final item in decoded) {
                                if (item is! Map) continue;

                                final id = item['id'];
                                final text = (item['text'] ?? '').toString();
                                final parentId = item['parentId'];
                                final childrenRaw = item['childrenIds'];

                                if (id is! String) continue; // require valid id

                                final childrenIds = (childrenRaw is List)
                                    ? childrenRaw.whereType<String>().toList()
                                    : <String>[];

                                bool isCollapsed = false;
                                final collapsedRaw = item['isCollapsed'];
                                if (collapsedRaw is bool) {
                                  isCollapsed = collapsedRaw;
                                }

                                int orderIndex = 0;
                                final orderRaw = item['orderIndex'];
                                if (orderRaw is int) {
                                  orderIndex = orderRaw;
                                } else if (orderRaw is String) {
                                  orderIndex = int.tryParse(orderRaw) ?? 0;
                                }

                                DateTime? createdAt;
                                DateTime? modifiedAt;
                                try {
                                  final c = item['createdAt'];
                                  if (c is String) createdAt = DateTime.tryParse(c);
                                } catch (_) {}
                                try {
                                  final m = item['modifiedAt'];
                                  if (m is String) modifiedAt = DateTime.tryParse(m);
                                } catch (_) {}

                                final node = TreeNode(
                                  id: id,
                                  text: text,
                                  parentId: parentId is String ? parentId : null,
                                  childrenIds: childrenIds,
                                  isCollapsed: isCollapsed,
                                  orderIndex: orderIndex,
                                  createdAt: createdAt,
                                  modifiedAt: modifiedAt,
                                );

                                try {
                                  await box.put(node.id, node);
                                } catch (_) {}
                              }

                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                _loadTree();
                                _showMessage('Data imported successfully');
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                _showMessage('Import failed');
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

  void _exportData() async {
    try {
      final nodes = _treeService.getAllNodes();

      final List<Map<String, dynamic>> data = nodes
          .map((node) => {
                'id': node.id,
                'text': node.text,
                'parentId': node.parentId,
                'childrenIds': node.childrenIds,
                'isCollapsed': node.isCollapsed,
                'orderIndex': node.orderIndex,
                'createdAt': node.createdAt.toIso8601String(),
                'modifiedAt': node.modifiedAt.toIso8601String(),
              })
          .toList();

      final jsonString = jsonEncode(data);

      await Clipboard.setData(ClipboardData(text: jsonString));

      if (mounted) {
        _showMessage('Data copied to clipboard');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Export failed');
      }
    }
  }

  void _clearAll() {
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
                        'Clear All Data',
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
                      'This will permanently delete all items. This cannot be undone.',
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
                        await _treeService.clearAll();
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          _loadTree();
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

  Future<void> _showMessage(String text) {
    if (!mounted) return Future.value();

    final safeText = text.length > 500 ? '${text.substring(0, 500)}...' : text;

    return showCupertinoModalPopup<void>(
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
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        safeText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1, color: AppColors.cardOutline),
                    const SizedBox(height: 8),
                    ActionRow(
                      label: 'OK',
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
}
