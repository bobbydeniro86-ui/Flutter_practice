import 'package:hive/hive.dart';

part 'tree_node.g.dart';

@HiveType(typeId: 0)
class TreeNode extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String text;

  @HiveField(2)
  String? parentId;

  @HiveField(3)
  List<String> childrenIds;

  @HiveField(4)
  bool isCollapsed;

  @HiveField(5)
  int orderIndex;

  @HiveField(6)
  DateTime createdAt;

  @HiveField(7)
  DateTime modifiedAt;

  TreeNode({
    required this.id,
    required this.text,
    this.parentId,
    List<String>? childrenIds,
    this.isCollapsed = false,
    this.orderIndex = 0,
    DateTime? createdAt,
    DateTime? modifiedAt,
  }) : childrenIds = childrenIds ?? [],
       createdAt = createdAt ?? DateTime.now(),
       modifiedAt = modifiedAt ?? DateTime.now();

  // Computed properties
  bool get hasChildren => childrenIds.isNotEmpty;
  bool get isRoot => parentId == null;
  int get depth {
    // Depth is computed by traversing up the tree
    // This will be calculated by the service layer
    return 0;
  }

  // Update text
  void updateText(String newText) {
    text = newText;
    modifiedAt = DateTime.now();
  }

  // Toggle collapse state
  void toggleCollapse() {
    isCollapsed = !isCollapsed;
    modifiedAt = DateTime.now();
  }

  // Add child
  void addChild(String childId) {
    if (!childrenIds.contains(childId)) {
      childrenIds.add(childId);
      modifiedAt = DateTime.now();
    }
  }

  // Remove child
  void removeChild(String childId) {
    childrenIds.remove(childId);
    modifiedAt = DateTime.now();
  }

  // Reorder children
  void reorderChildren(List<String> newOrder) {
    childrenIds = newOrder;
    modifiedAt = DateTime.now();
  }

  TreeNode copyWith({
    String? id,
    String? text,
    String? parentId,
    List<String>? childrenIds,
    bool? isCollapsed,
    int? orderIndex,
    DateTime? createdAt,
    DateTime? modifiedAt,
  }) {
    return TreeNode(
      id: id ?? this.id,
      text: text ?? this.text,
      parentId: parentId ?? this.parentId,
      childrenIds: childrenIds ?? List.from(this.childrenIds),
      isCollapsed: isCollapsed ?? this.isCollapsed,
      orderIndex: orderIndex ?? this.orderIndex,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
    );
  }

  @override
  String toString() {
    return 'TreeNode(id: $id, text: $text, parent: $parentId, children: ${childrenIds.length}, collapsed: $isCollapsed)';
  }
}
