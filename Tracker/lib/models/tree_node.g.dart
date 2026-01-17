// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tree_node.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TreeNodeAdapter extends TypeAdapter<TreeNode> {
  @override
  final int typeId = 0;

  @override
  TreeNode read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TreeNode(
      id: fields[0] as String,
      text: fields[1] as String,
      parentId: fields[2] as String?,
      childrenIds: (fields[3] as List?)?.cast<String>(),
      isCollapsed: fields[4] as bool,
      orderIndex: fields[5] as int,
      createdAt: fields[6] as DateTime?,
      modifiedAt: fields[7] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, TreeNode obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.text)
      ..writeByte(2)
      ..write(obj.parentId)
      ..writeByte(3)
      ..write(obj.childrenIds)
      ..writeByte(4)
      ..write(obj.isCollapsed)
      ..writeByte(5)
      ..write(obj.orderIndex)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.modifiedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TreeNodeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
