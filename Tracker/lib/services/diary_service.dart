import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/tree_node.dart';

/// Service for managing diary entries with lazy-loaded year/month/date structure
class DiaryService {
  static const String _boxName = 'diary_nodes';
  static const String _metaBoxName = 'diary_meta';

  // Date hierarchy markers for node identification
  static const String _yearPrefix = 'YEAR_';
  static const String _monthPrefix = 'MONTH_';
  static const String _datePrefix = 'DATE_';

  static Future<void> initHive() async {
    try {
      if (!Hive.isBoxOpen(_boxName)) {
        await Hive.openBox<TreeNode>(_boxName);
      }
      if (!Hive.isBoxOpen(_metaBoxName)) {
        await Hive.openBox(_metaBoxName);
      }
    } catch (_) {}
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

  List<TreeNode> getAllNodes() {
    try {
      return _getBox().values.toList();
    } catch (_) {
      return const <TreeNode>[];
    }
  }

  TreeNode? getNode(String id) {
    try {
      return _getBox().get(id);
    } catch (_) {
      return null;
    }
  }

  /// Check if a node is a fixed date hierarchy node (year/month/date)
  bool isFixedNode(String nodeId) {
    return nodeId.startsWith(_yearPrefix) ||
        nodeId.startsWith(_monthPrefix) ||
        nodeId.startsWith(_datePrefix);
  }

  /// Check if node is a year node
  bool isYearNode(String nodeId) {
    return nodeId.startsWith(_yearPrefix);
  }

  /// Check if node is a month node
  bool isMonthNode(String nodeId) {
    return nodeId.startsWith(_monthPrefix);
  }

  /// Check if node is a date node
  bool isDateNode(String nodeId) {
    return nodeId.startsWith(_datePrefix);
  }

  /// Get depth of node in hierarchy
  int getDepth(String nodeId) {
    int depth = 0;
    TreeNode? current = getNode(nodeId);

    while (current != null && current.parentId != null) {
      depth++;
      current = getNode(current.parentId!);
      if (depth > 100) break;
    }
    return depth;
  }

  /// Get year nodes (lazy-created roots)
  List<TreeNode> getYearNodes() {
    final years = <TreeNode>[];
    for (int year = 2002; year <= 2100; year++) {
      final yearId = '$_yearPrefix$year';
      TreeNode? yearNode = getNode(yearId);

      if (yearNode == null) {
        yearNode = TreeNode(
          id: yearId,
          text: year.toString(),
          parentId: null,
          orderIndex: year - 2002,
          isCollapsed: true,
        );
        try {
          _getBox().put(yearId, yearNode);
        } catch (_) {}
      }
      years.add(yearNode);
    }
    return years;
  }

  /// Get month nodes for a year (lazy-created)
  List<TreeNode> getMonthNodes(String yearId) {
    if (!yearId.startsWith(_yearPrefix)) return [];

    final yearStr = yearId.substring(_yearPrefix.length);
    final year = int.tryParse(yearStr);
    if (year == null) return [];

    final months = <TreeNode>[];
    final monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];

    for (int month = 1; month <= 12; month++) {
      final monthId = '$_monthPrefix${year}_${month.toString().padLeft(2, '0')}';
      TreeNode? monthNode = getNode(monthId);

      if (monthNode == null) {
        monthNode = TreeNode(
          id: monthId,
          text: monthNames[month - 1],
          parentId: yearId,
          orderIndex: month - 1,
          isCollapsed: true,
        );
        
        // Add to parent's children list
        final yearNode = getNode(yearId);
        if (yearNode != null && !yearNode.childrenIds.contains(monthId)) {
          yearNode.addChild(monthId);
          try {
            _getBox().put(yearId, yearNode);
          } catch (_) {}
        }

        try {
          _getBox().put(monthId, monthNode);
        } catch (_) {}
      }
      months.add(monthNode);
    }
    return months;
  }

  /// Get date nodes for a month (lazy-created)
  List<TreeNode> getDateNodes(String monthId) {
    if (!monthId.startsWith(_monthPrefix)) return [];

    final parts = monthId.substring(_monthPrefix.length).split('_');
    if (parts.length != 2) return [];

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return [];

    final daysInMonth = _getDaysInMonth(year, month);
    final dates = <TreeNode>[];

    for (int day = 1; day <= daysInMonth; day++) {
      final dateId = '$_datePrefix${year}_${month.toString().padLeft(2, '0')}_${day.toString().padLeft(2, '0')}';
      TreeNode? dateNode = getNode(dateId);

      if (dateNode == null) {
        dateNode = TreeNode(
          id: dateId,
          text: day.toString().padLeft(2, '0'),
          parentId: monthId,
          orderIndex: day - 1,
          isCollapsed: true,
        );

        // Add to parent's children list
        final monthNode = getNode(monthId);
        if (monthNode != null && !monthNode.childrenIds.contains(dateId)) {
          monthNode.addChild(dateId);
          try {
            _getBox().put(monthId, monthNode);
          } catch (_) {}
        }

        try {
          _getBox().put(dateId, dateNode);
        } catch (_) {}
      }
      dates.add(dateNode);
    }
    return dates;
  }

  /// Get proper days in month considering leap years
  int _getDaysInMonth(int year, int month) {
    if (month == 2) {
      return _isLeapYear(year) ? 29 : 28;
    } else if (month == 4 || month == 6 || month == 9 || month == 11) {
      return 30;
    } else {
      return 31;
    }
  }

  bool _isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }

  /// Get children of a node (handles lazy-loading for date hierarchy)
  List<TreeNode> getChildren(String parentId) {
    if (parentId.startsWith(_yearPrefix)) {
      return getMonthNodes(parentId);
    } else if (parentId.startsWith(_monthPrefix)) {
      return getDateNodes(parentId);
    }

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

  /// Get flattened visible tree
  List<TreeNode> getFlattenedVisibleTree() {
    final result = <TreeNode>[];
    try {
      final years = getYearNodes();
      for (var year in years) {
        _flattenNode(year, result);
      }
    } catch (_) {}
    return result;
  }

  void _flattenNode(TreeNode node, List<TreeNode> result) {
    result.add(node);

    if (!node.isCollapsed) {
      final children = getChildren(node.id);
      for (var child in children) {
        _flattenNode(child, result);
      }
    }
  }

  /// Create a new diary entry (only allowed under date nodes)
  Future<TreeNode?> createEntry({required String text, required String parentId}) async {
    // Validate parent is a date node or a user entry
    final parent = getNode(parentId);
    if (parent == null) return null;

    final depth = getDepth(parentId);
    if (depth < 2) {
      // Cannot add entries directly to year/month (depth 0-1)
      // Allow from date level (depth 2) onwards
      return null;
    }

    final id = const Uuid().v4();
    final siblings = getChildren(parentId);
    final orderIndex = siblings.length;

    final node = TreeNode(
      id: id,
      text: text.trim(),
      parentId: parentId,
      orderIndex: orderIndex,
    );

    try {
      await _getBox().put(id, node);
    } catch (_) {
      return null;
    }

    // Update parent's children list
    parent.addChild(id);
    try {
      await _getBox().put(parentId, parent);
    } catch (_) {}

    return node;
  }

  /// Update entry text (only for user entries, not fixed nodes)
  Future<void> updateEntryText(String nodeId, String newText) async {
    if (isFixedNode(nodeId)) return;

    final node = getNode(nodeId);
    if (node != null) {
      node.updateText(newText.trim());
      try {
        await _getBox().put(nodeId, node);
      } catch (_) {}
    }
  }

  /// Toggle collapse state
  Future<void> toggleCollapse(String nodeId) async {
    final node = getNode(nodeId);
    if (node != null) {
      node.toggleCollapse();
      try {
        await _getBox().put(nodeId, node);
      } catch (_) {}
    }
  }

  /// Delete entry (only user entries, not fixed nodes)
  Future<void> deleteEntry(String nodeId) async {
    if (isFixedNode(nodeId)) return;
    await _deleteNodeRecursive(nodeId, <String>{});
  }

  Future<void> _deleteNodeRecursive(String nodeId, Set<String> visited) async {
    if (visited.contains(nodeId) || isFixedNode(nodeId)) return;
    visited.add(nodeId);

    final node = getNode(nodeId);
    if (node == null) return;

    for (var childId in List<String>.from(node.childrenIds)) {
      await _deleteNodeRecursive(childId, visited);
    }

    if (node.parentId != null) {
      final parent = getNode(node.parentId!);
      if (parent != null) {
        parent.removeChild(nodeId);
        try {
          await _getBox().put(node.parentId!, parent);
        } catch (_) {}
      }
    }

    try {
      await _getBox().delete(nodeId);
    } catch (_) {}
  }

  /// Get node ID for today's date
  String getTodayNodeId() {
    final now = DateTime.now();
    return '$_datePrefix${now.year}_${now.month.toString().padLeft(2, '0')}_${now.day.toString().padLeft(2, '0')}';
  }

  /// Navigate to today and expand path
  Future<List<String>> expandToToday() async {
    final now = DateTime.now();
    final yearId = '$_yearPrefix${now.year}';
    final monthId = '$_monthPrefix${now.year}_${now.month.toString().padLeft(2, '0')}';
    final dateId = getTodayNodeId();

    // Ensure nodes exist
    getYearNodes();
    getMonthNodes(yearId);
    getDateNodes(monthId);

    // Collapse other years and months for a clean initial view
    await _collapseAllYearsExcept(yearId);
    await _collapseMonthsExcept(yearId: yearId, keepMonthId: monthId);

    // Expand year and month
    final yearNode = getNode(yearId);
    if (yearNode != null && yearNode.isCollapsed) {
      yearNode.isCollapsed = false;
      try {
        await _getBox().put(yearId, yearNode);
      } catch (_) {}
    }

    final monthNode = getNode(monthId);
    if (monthNode != null && monthNode.isCollapsed) {
      monthNode.isCollapsed = false;
      try {
        await _getBox().put(monthId, monthNode);
      } catch (_) {}
    }

    return [yearId, monthId, dateId];
  }

  /// Collapse all year roots except the specified one
  Future<void> _collapseAllYearsExcept(String keepYearId) async {
    final years = getYearNodes();
    for (final year in years) {
      if (year.id == keepYearId) continue;
      if (!year.isCollapsed) {
        year.isCollapsed = true;
        try {
          await _getBox().put(year.id, year);
        } catch (_) {}
      }
    }
  }

  /// Collapse all months under a year except the specified month
  Future<void> _collapseMonthsExcept({required String yearId, required String keepMonthId}) async {
    final months = getMonthNodes(yearId);
    for (final month in months) {
      if (month.id == keepMonthId) continue;
      if (!month.isCollapsed) {
        month.isCollapsed = true;
        try {
          await _getBox().put(month.id, month);
        } catch (_) {}
      }
    }
  }

  /// Clear all diary data
  Future<void> clearAll() async {
    try {
      await _getBox().clear();
      await _getMetaBox().clear();
    } catch (_) {}
  }

  /// Get statistics
  Map<String, dynamic> getStats() {
    final allNodes = getAllNodes();
    final userEntries = allNodes.where((n) => !isFixedNode(n.id)).toList();

    int maxDepth = 0;
    for (var node in allNodes) {
      final depth = getDepth(node.id);
      if (depth > maxDepth) maxDepth = depth;
    }

    return {
      'totalEntries': userEntries.length,
      'maxDepth': maxDepth > 0 ? maxDepth - 3 : 0, // Subtract fixed levels
    };
  }
}
