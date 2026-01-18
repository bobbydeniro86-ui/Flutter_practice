import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/tree_node.dart';

class TreeService {
  static const String _boxName = 'tree_nodes';
  static const String _metaBoxName = 'tree_meta';

  static Future<void> initHive() async {
    try {
      await Hive.initFlutter();
      Hive.registerAdapter(TreeNodeAdapter());
      if (!Hive.isBoxOpen(_boxName)) {
        await Hive.openBox<TreeNode>(_boxName);
      }
      if (!Hive.isBoxOpen(_metaBoxName)) {
        await Hive.openBox(_metaBoxName);
      }
    } catch (e) {
      // Fail-safe: ensure boxes exist or app can still run read-only
      // In case of initialization failure, subsequent guards will avoid crashes.
    }
  }

  Box<TreeNode> _getBox() {
    if (!Hive.isBoxOpen(_boxName)) {
      try {
        Hive.openBox<TreeNode>(_boxName);
      } catch (_) {}
    }
    return Hive.box<TreeNode>(_boxName);
  }

  Box _getMetaBox() {
    if (!Hive.isBoxOpen(_metaBoxName)) {
      try {
        Hive.openBox(_metaBoxName);
      } catch (_) {}
    }
    return Hive.box(_metaBoxName);
  }

  // Get all nodes as a flat list
  List<TreeNode> getAllNodes() {
    try {
      return _getBox().values.toList();
    } catch (_) {
      return const <TreeNode>[];
    }
  }

  // Get node by ID
  TreeNode? getNode(String id) {
    try {
      return _getBox().get(id);
    } catch (_) {
      return null;
    }
  }

  // Get root nodes (nodes without parents)
  List<TreeNode> getRootNodes() {
    final nodes = getAllNodes();
    final roots = nodes.where((n) => n.isRoot).toList();
    roots.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    return roots;
  }

  // Get children of a node
  List<TreeNode> getChildren(String parentId) {
    final parent = getNode(parentId);
    if (parent == null) return [];

    final children = <TreeNode>[];
    for (final id in List<String>.from(parent.childrenIds)) {
      final child = getNode(id);
      if (child != null) {
        children.add(child);
      }
    }

    children.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    return children;
  }

  // Calculate depth of a node
  int getDepth(String nodeId) {
    int depth = 0;
    TreeNode? current = getNode(nodeId);

    while (current != null && current.parentId != null) {
      depth++;
      current = getNode(current.parentId!);

      // Safety check to prevent infinite loops
      if (depth > 100) break;
    }

    return depth;
  }

  // Get flattened visible tree (respecting collapse states)
  List<TreeNode> getFlattenedVisibleTree() {
    final result = <TreeNode>[];
    try {
      final roots = getRootNodes();
      for (var root in roots) {
        _flattenNode(root, result);
      }
    } catch (_) {
      // Return whatever we have accumulated; avoid crashing UI
    }
    return result;
  }

  void _flattenNode(TreeNode node, List<TreeNode> result) {
    result.add(node);

    // Only add children if node is not collapsed
    if (!node.isCollapsed) {
      final children = getChildren(node.id);
      for (var child in children) {
        _flattenNode(child, result);
      }
    }
  }

  // Create a new node
  Future<TreeNode> createNode({required String text, String? parentId}) async {
    final id = const Uuid().v4();

    // Calculate order index
    int orderIndex = 0;
    try {
      if (parentId != null && getNode(parentId) != null) {
        final siblings = getChildren(parentId);
        orderIndex = siblings.length;
      } else {
        // Parent invalid → treat as root
        parentId = null;
        final roots = getRootNodes();
        orderIndex = roots.length;
      }
    } catch (_) {
      parentId = null;
      orderIndex = 0;
    }

    final node = TreeNode(
      id: id,
      text: text.trim(),
      parentId: parentId,
      orderIndex: orderIndex,
    );

    try {
      await _getBox().put(id, node);
    } catch (_) {}

    // Update parent's children list
    if (parentId != null) {
      final parent = getNode(parentId);
      if (parent != null) {
        parent.addChild(id);
        try {
          await _getBox().put(parentId, parent);
        } catch (_) {}
      }
    }

    return node;
  }

  // Update node text
  Future<void> updateNodeText(String nodeId, String newText) async {
    final node = getNode(nodeId);
    if (node != null) {
      node.updateText(newText.trim());
      try {
        await _getBox().put(nodeId, node);
      } catch (_) {}
    }
  }

  // Toggle collapse state
  Future<void> toggleCollapse(String nodeId) async {
    final node = getNode(nodeId);
    if (node != null) {
      node.toggleCollapse();
      try {
        await _getBox().put(nodeId, node);
      } catch (_) {}
    }
  }

  // Delete node and all descendants
  Future<void> deleteNode(String nodeId) async {
    await _deleteNodeRecursive(nodeId, <String>{});
  }

  Future<void> _deleteNodeRecursive(String nodeId, Set<String> visited) async {
    if (visited.contains(nodeId)) return; // prevent cycles
    visited.add(nodeId);

    final node = getNode(nodeId);
    if (node == null) return;

    // Recursively delete all children
    for (var childId in List<String>.from(node.childrenIds)) {
      await _deleteNodeRecursive(childId, visited);
    }

    // Remove from parent's children list
    if (node.parentId != null) {
      final parent = getNode(node.parentId!);
      if (parent != null) {
        parent.removeChild(nodeId);
        try {
          await _getBox().put(node.parentId!, parent);
        } catch (_) {}
      }
    }

    // Delete the node itself
    try {
      await _getBox().delete(nodeId);
    } catch (_) {}
  }

  // Move node to a new parent
  Future<void> moveNode(String nodeId, String? newParentId) async {
    final node = getNode(nodeId);
    if (node == null) return;

    // Prevent moving a node to be a child of itself or its descendants
    if (newParentId != null && (newParentId == nodeId || _isDescendant(nodeId, newParentId))) {
      return;
    }

    // Remove from old parent
    if (node.parentId != null) {
      final oldParent = getNode(node.parentId!);
      if (oldParent != null) {
        oldParent.removeChild(nodeId);
        try {
          await _getBox().put(node.parentId!, oldParent);
        } catch (_) {}
      }
    }

    // Update node's parent
    node.parentId = newParentId;

    // Calculate new order index
    if (newParentId != null) {
      final siblings = getChildren(newParentId);
      node.orderIndex = siblings.length;

      // Add to new parent
      final newParent = getNode(newParentId);
      if (newParent != null) {
        newParent.addChild(nodeId);
        try {
          await _getBox().put(newParentId, newParent);
        } catch (_) {}
      }
    } else {
      final roots = getRootNodes();
      node.orderIndex = roots.length;
    }

    node.modifiedAt = DateTime.now();
    try {
      await _getBox().put(nodeId, node);
    } catch (_) {}
  }

  // Check if targetId is a descendant of ancestorId
  bool _isDescendant(String ancestorId, String targetId) {
    TreeNode? current = getNode(targetId);

    while (current != null && current.parentId != null) {
      if (current.parentId == ancestorId) return true;
      current = getNode(current.parentId!);
    }

    return false;
  }

  // Reorder nodes at the same level
  Future<void> reorderNodes(List<String> nodeIds) async {
    for (int i = 0; i < nodeIds.length; i++) {
      final node = getNode(nodeIds[i]);
      if (node != null) {
        node.orderIndex = i;
        try {
          await _getBox().put(nodeIds[i], node);
        } catch (_) {}
      }
    }
  }

  // Clear all data
  Future<void> clearAll() async {
    try {
      await _getBox().clear();
      await _getMetaBox().clear();
    } catch (_) {}
  }

  // Get statistics
  Map<String, dynamic> getStats() {
    final nodes = getAllNodes();
    final roots = getRootNodes();

    int maxDepth = 0;
    for (var node in nodes) {
      final depth = getDepth(node.id);
      if (depth > maxDepth) maxDepth = depth;
    }

    return {
      'totalNodes': nodes.length,
      'rootNodes': roots.length,
      'maxDepth': maxDepth,
    };
  }

  // Initialize with sample data (for testing)
  Future<void> initializeSampleData() async {
    try {
      if (getAllNodes().isNotEmpty) return;

      final root1 = await createNode(text: 'Root Item 1');
      final root2 = await createNode(text: 'Root Item 2');

      final child1_1 = await createNode(text: 'Child 1.1', parentId: root1.id);
      await createNode(text: 'Child 1.2', parentId: root1.id);

      await createNode(text: 'Grandchild 1.1.1', parentId: child1_1.id);
      await createNode(text: 'Grandchild 1.1.2', parentId: child1_1.id);

      await createNode(text: 'Child 2.1', parentId: root2.id);
    } catch (_) {
      // Ignore sample data failures
    }
  }
}
