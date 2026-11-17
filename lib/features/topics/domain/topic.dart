/// Domain model for a Topic.
class Topic {
  final String id;
  final String? parentId;
  final String title;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Topic({
    required this.id,
    this.parentId,
    required this.title,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  Topic copyWith({
    String? id,
    Object? parentId = _sentinel,
    String? title,
    Object? description = _sentinel,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Topic(
      id: id ?? this.id,
      parentId: parentId == _sentinel ? this.parentId : parentId as String?,
      title: title ?? this.title,
      description: description == _sentinel ? this.description : description as String?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Topic && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

const _sentinel = Object();
