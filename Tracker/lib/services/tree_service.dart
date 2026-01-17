import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/tree_node.dart';

class TreeService {
  static const String _boxName = 'tree_nodes';
  static const String _metaBoxName = 'tree_meta';

  static Future<void> initHive() async {
    await Hive.initFlutter();
    Hive.registerAdapter(TreeNodeAdapter());
    await Hive.openBox<TreeNode>(_boxName);
    await Hive.openBox(_metaBoxName);
  }

  Box<TreeNode> _getBox() {
    return Hive.box<TreeNode>(_boxName);
  }

  Box _getMetaBox() {
    return Hive.box(_metaBoxName);
  }

  // Get all nodes as a flat list
  List<TreeNode> getAllNodes() {
    return _getBox().values.toList();
  }

  // Get node by ID
  TreeNode? getNode(String id) {
    return _getBox().get(id);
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

    final children = parent.childrenIds
        .map((id) => getNode(id))
        .where((node) => node != null)
        .cast<TreeNode>()
        .toList();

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
    final roots = getRootNodes();

    for (var root in roots) {
      _flattenNode(root, result);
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
    if (parentId != null) {
      final siblings = getChildren(parentId);
      orderIndex = siblings.length;
    } else {
      final roots = getRootNodes();
      orderIndex = roots.length;
    }

    final node = TreeNode(
      id: id,
      text: text,
      parentId: parentId,
      orderIndex: orderIndex,
    );

    await _getBox().put(id, node);

    // Update parent's children list
    if (parentId != null) {
      final parent = getNode(parentId);
      if (parent != null) {
        parent.addChild(id);
        await _getBox().put(parentId, parent);
      }
    }

    return node;
  }

  // Update node text
  Future<void> updateNodeText(String nodeId, String newText) async {
    final node = getNode(nodeId);
    if (node != null) {
      node.updateText(newText);
      await _getBox().put(nodeId, node);
    }
  }

  // Toggle collapse state
  Future<void> toggleCollapse(String nodeId) async {
    final node = getNode(nodeId);
    if (node != null) {
      node.toggleCollapse();
      await _getBox().put(nodeId, node);
    }
  }

  // Delete node and all descendants
  Future<void> deleteNode(String nodeId) async {
    final node = getNode(nodeId);
    if (node == null) return;

    // Recursively delete all children
    for (var childId in List.from(node.childrenIds)) {
      await deleteNode(childId);
    }

    // Remove from parent's children list
    if (node.parentId != null) {
      final parent = getNode(node.parentId!);
      if (parent != null) {
        parent.removeChild(nodeId);
        await _getBox().put(node.parentId!, parent);
      }
    }

    // Delete the node itself
    await _getBox().delete(nodeId);
  }

  // Move node to a new parent
  Future<void> moveNode(String nodeId, String? newParentId) async {
    final node = getNode(nodeId);
    if (node == null) return;

    // Prevent moving a node to be a child of itself or its descendants
    if (newParentId != null && _isDescendant(nodeId, newParentId)) {
      return;
    }

    // Remove from old parent
    if (node.parentId != null) {
      final oldParent = getNode(node.parentId!);
      if (oldParent != null) {
        oldParent.removeChild(nodeId);
        await _getBox().put(node.parentId!, oldParent);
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
        await _getBox().put(newParentId, newParent);
      }
    } else {
      final roots = getRootNodes();
      node.orderIndex = roots.length;
    }

    node.modifiedAt = DateTime.now();
    await _getBox().put(nodeId, node);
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
        await _getBox().put(nodeIds[i], node);
      }
    }
  }

  // Clear all data
  Future<void> clearAll() async {
    await _getBox().clear();
    await _getMetaBox().clear();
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
    if (getAllNodes().isNotEmpty) return;

    final root1 = await createNode(text: 'Root Item 1');
    final root2 = await createNode(text: 'Root Item 2');

    final child1_1 = await createNode(text: 'Child 1.1', parentId: root1.id);
    await createNode(text: 'Child 1.2', parentId: root1.id);

    await createNode(text: 'Grandchild 1.1.1', parentId: child1_1.id);
    await createNode(text: 'Grandchild 1.1.2', parentId: child1_1.id);

    await createNode(text: 'Child 2.1', parentId: root2.id);
  }
}
