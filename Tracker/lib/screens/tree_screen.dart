import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import '../models/tree_node.dart';
import '../services/tree_service.dart';
import '../widgets/tree_item_widget.dart';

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
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        titleSpacing: 16,
        title: const Text(
          'Lists',
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 18,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, size: 20, color: Color(0xFF999999)),
            onPressed: _showMainMenu,
            style: IconButton.styleFrom(
              overlayColor: Colors.transparent,
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _visibleNodes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.account_tree_outlined,
                    size: 48,
                    color: Color(0xFF333333),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No items yet',
                    style: TextStyle(
                      color: Color(0xFF666666),
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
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
                // Calculate max depth among visible nodes
                int maxDepth = 0;
                for (var node in _visibleNodes) {
                  final depth = _treeService.getDepth(node.id);
                  if (depth > maxDepth) maxDepth = depth;
                }
                
                // Calculate minimum width needed:
                // - Left padding (16px from ListView)
                // - Indent columns: (maxDepth + 1) * 30px (ancestors + connector)
                // - Content area: ~120px minimum for readable text
                // - Small buffer: 20px
                final indentWidth = (maxDepth + 1) * 30.0;
                final contentMinWidth = 120.0;
                final totalMinWidth = 16.0 + indentWidth + contentMinWidth + 20.0;
                
                // Use screen width if tree fits, otherwise use calculated minimum
                final scrollableWidth = totalMinWidth > constraints.maxWidth 
                    ? totalMinWidth 
                    : constraints.maxWidth;
                
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: scrollableWidth,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80, left: 16, top: 8),
                      itemCount: _visibleNodes.length,
                      itemBuilder: (context, index) {
                final node = _visibleNodes[index];
                final depth = _treeService.getDepth(node.id);
                
                // Determine if this is the last child of its parent
                bool isLastChild = false;
                if (node.parentId != null) {
                  final parent = _treeService.getNode(node.parentId!);
                  if (parent != null) {
                    final siblings = _treeService.getChildren(parent.id);
                    isLastChild = siblings.isNotEmpty && 
                                  siblings.last.id == node.id;
                  }
                } else {
                  // Root node - check if last root
                  final roots = _treeService.getRootNodes();
                  isLastChild = roots.isNotEmpty && roots.last.id == node.id;
                }
                
                // Build ancestor isLastChild list for proper line drawing
                final ancestorIsLastChild = <bool>[];
                
                // Traverse from node to root, building the list
                TreeNode? current = node;
                final ancestors = <TreeNode>[];
                
                // Collect all ancestors first
                while (current != null && current.parentId != null) {
                  current = _treeService.getNode(current.parentId!);
                  if (current != null) {
                    ancestors.insert(0, current);
                  }
                }
                
                // Now determine isLastChild for each ancestor
                for (final ancestor in ancestors) {
                  if (ancestor.parentId != null) {
                    final grandparent = _treeService.getNode(ancestor.parentId!);
                    if (grandparent != null) {
                      final siblings = _treeService.getChildren(grandparent.id);
                      ancestorIsLastChild.add(
                        siblings.isNotEmpty && siblings.last.id == ancestor.id,
                      );
                    }
                  } else {
                    // Ancestor is a root
                    final roots = _treeService.getRootNodes();
                    ancestorIsLastChild.add(
                      roots.isNotEmpty && roots.last.id == ancestor.id,
                    );
                  }
                }
                
                return TreeItemWidget(
                  key: ValueKey('${node.id}_${isLastChild}_${ancestorIsLastChild.join('_')}'),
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
      floatingActionButton: SizedBox(
        width: 48,
        height: 48,
        child: FloatingActionButton(
          onPressed: _addRootItem,
          backgroundColor: const Color(0xFF1a1a1a),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(
              color: Color(0xFF333333),
              width: 1,
            ),
          ),
          child: const Icon(
            Icons.add,
            color: Color(0xFFFFFFFF),
            size: 20,
          ),
        ),
      ),
    );
  }

  void _addRootItem() {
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
          'Add Root Item',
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
                      await _treeService.createNode(text: controller.text.trim());
                      if (context.mounted) {
                        Navigator.pop(context);
                        _loadTree();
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

  void _showMainMenu() {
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
          'Menu',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        content: SizedBox(
          width: 300,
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
                    _showStats();
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Statistics',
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
                    _importData();
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Import',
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
                    _exportData();
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Export',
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
                    _clearAll();
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Delete All',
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

  void _showStats() {
    final stats = _treeService.getStats();
    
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
          'Statistics',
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
            _buildStatRow('Total Items', stats['totalNodes'].toString()),
            _buildStatRow('Root Items', stats['rootNodes'].toString()),
            _buildStatRow('Max Depth', stats['maxDepth'].toString()),
            _buildStatRow('Visible Items', _visibleNodes.length.toString()),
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
                    'Close',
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

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8C8C8C),
              fontSize: 14,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.3,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 14,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  void _importData() async {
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
          'Import Data',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        content: SizedBox(
          width: 340,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 1, color: const Color(0xFF1C1C1C)),
            const SizedBox(height: 12),
            const Text(
              'Paste exported data below:',
              style: TextStyle(
                color: Color(0xFF8C8C8C),
                fontSize: 13,
                fontWeight: FontWeight.w300,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 4,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 12,
                fontWeight: FontWeight.w300,
                fontFamily: 'monospace',
              ),
              decoration: InputDecoration(
                hintText: 'Paste JSON data...',
                hintStyle: const TextStyle(
                  color: Color(0xFF8C8C8C),
                  fontWeight: FontWeight.w300,
                  fontSize: 12,
                ),
                filled: true,
                fillColor: const Color(0xFF0C0C0C),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                    try {
                      final jsonData = controller.text.trim();
                      if (jsonData.isEmpty) {
                        throw Exception('No data provided');
                      }
                      
                      final List<dynamic> decoded = jsonDecode(jsonData);
                      
                      // Clear existing data
                      await _treeService.clearAll();
                      
                      // Get Hive box and import nodes
                      final box = Hive.box<TreeNode>('tree_nodes');
                      for (final nodeData in decoded) {
                        final node = TreeNode(
                          id: nodeData['id'],
                          text: nodeData['text'],
                          parentId: nodeData['parentId'],
                          childrenIds: List<String>.from(nodeData['childrenIds'] ?? []),
                          isCollapsed: nodeData['isCollapsed'] ?? false,
                          orderIndex: nodeData['orderIndex'] ?? 0,
                          createdAt: DateTime.parse(nodeData['createdAt']),
                          modifiedAt: DateTime.parse(nodeData['modifiedAt']),
                        );
                        
                        await box.put(node.id, node);
                      }
                      
                      if (context.mounted) {
                        Navigator.pop(context);
                        _loadTree();
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Data imported successfully',
                              style: TextStyle(
                                color: Color(0xFFFFFFFF),
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            backgroundColor: Color(0xFF1C1C1C),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        Navigator.pop(context);
                        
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
                              'Import Failed',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFFFFFFF),
                                fontSize: 15,
                                fontWeight: FontWeight.w300,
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
                                    'Invalid data format: ${e.toString()}',
                                    style: const TextStyle(
                                      color: Color(0xFF8C8C8C),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w300,
                                      letterSpacing: 0.3,
                                    ),
                                    textAlign: TextAlign.center,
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
                                        'OK',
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
                    }
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Import',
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

  void _exportData() async {
    try {
      final nodes = _treeService.getAllNodes();
      
      // Convert to JSON
      final List<Map<String, dynamic>> data = nodes.map((node) => {
        'id': node.id,
        'text': node.text,
        'parentId': node.parentId,
        'childrenIds': node.childrenIds,
        'isCollapsed': node.isCollapsed,
        'orderIndex': node.orderIndex,
        'createdAt': node.createdAt.toIso8601String(),
        'modifiedAt': node.modifiedAt.toIso8601String(),
      }).toList();
      
      final jsonString = jsonEncode(data);
      
      // Copy to clipboard
      await Clipboard.setData(ClipboardData(text: jsonString));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Data copied to clipboard',
              style: TextStyle(
                color: Color(0xFFFFFFFF),
                fontWeight: FontWeight.w300,
              ),
            ),
            backgroundColor: Color(0xFF1C1C1C),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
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
              'Export Failed',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 15,
                fontWeight: FontWeight.w300,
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
                  const Text(
                    'Error: unexpected issue while exporting',
                    style: TextStyle(
                      color: Color(0xFF8C8C8C),
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.center,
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
                        'OK',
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
    }
  }


  void _clearAll() {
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
          'Clear All Data',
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
            children: const [
              Divider(height: 1, thickness: 1, color: Color(0xFF1C1C1C)),
              SizedBox(height: 12),
              Text(
                'This will permanently delete all items. This cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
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
                    await _treeService.clearAll();
                    if (context.mounted) {
                      Navigator.pop(context);
                      _loadTree();
                    }
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text(
                    'Delete All',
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
