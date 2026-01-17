class EventRecord {
  final String id;
  final String name;
  final DateTime date;
  final DateTime createdAt;
  final int order;

  const EventRecord({
    required this.id,
    required this.name,
    required this.date,
    required this.createdAt,
    this.order = 0,
  });

  EventRecord copyWith(
      {String? name, DateTime? date, DateTime? createdAt, int? order}) {
    return EventRecord(
      id: id,
      name: name ?? this.name,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      order: order ?? this.order,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'date': date.toIso8601String().split('T').first,
      'createdAt': createdAt.toIso8601String(),
      'order': order,
    };
  }

  static EventRecord fromJson(Map<String, dynamic> json) {
    final String id = json['id'] as String? ?? '';
    final String name = json['name'] as String? ?? '';
    final String dateStr = json['date'] as String? ?? '';
    final String? createdStr = json['createdAt'] as String?;
    final int order = json['order'] as int? ?? 0;

    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(dateStr);
    } catch (_) {
      parsedDate = DateTime.now();
    }

    DateTime parsedCreated;
    try {
      parsedCreated =
          createdStr != null ? DateTime.parse(createdStr) : DateTime.now();
    } catch (_) {
      parsedCreated = DateTime.now();
    }

    return EventRecord(
      id: id,
      name: name,
      date: parsedDate,
      createdAt: parsedCreated,
      order: order,
    );
  }

  static List<EventRecord> listFromJson(List<dynamic> data) {
    return data
        .whereType<Map<String, dynamic>>()
        .map(EventRecord.fromJson)
        .toList();
  }

  static List<Map<String, dynamic>> listToJson(List<EventRecord> events) {
    return events.map((event) => event.toJson()).toList();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EventRecord &&
        other.id == id &&
        other.name == name &&
        other.date == date &&
        other.createdAt == createdAt &&
        other.order == order;
  }

  @override
  int get hashCode => Object.hash(id, name, date, createdAt, order);

  @override
  String toString() =>
      'EventRecord(id: $id, name: $name, date: ${date.toIso8601String()}, createdAt: ${createdAt.toIso8601String()}, order: $order)';
}
