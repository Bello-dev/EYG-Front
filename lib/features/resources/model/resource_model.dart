/// Resource Model
///
/// Represents educational resources (articles, videos, documents).
class ResourceModel {
  const ResourceModel({
    required this.id,
    required this.title,
    this.description,
    required this.type,
    this.url,
    this.thumbnailUrl,
    this.content,
    required this.authorId,
    this.authorName,
    this.tags = const [],
    this.category = ResourceCategory.general,
    this.viewCount = 0,
    this.likeCount = 0,
    this.isFeatured = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ResourceModel.fromJson(Map<String, dynamic> json) => ResourceModel(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    type: ResourceType.fromString(json['type'] as String),
    url: json['url'] as String?,
    thumbnailUrl: json['thumbnailUrl'] as String?,
    content: json['content'] as String?,
    authorId: json['authorId'] as String,
    authorName: json['authorName'] as String?,
    tags:
        (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
        [],
    category: ResourceCategory.fromString(
      json['category'] as String? ?? 'general',
    ),
    viewCount: json['viewCount'] as int? ?? 0,
    likeCount: json['likeCount'] as int? ?? 0,
    isFeatured: json['isFeatured'] as bool? ?? false,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
  final String id;
  final String title;
  final String? description;
  final ResourceType type;
  final String? url;
  final String? thumbnailUrl;
  final String? content;
  final String authorId;
  final String? authorName;
  final List<String> tags;
  final ResourceCategory category;
  final int viewCount;
  final int likeCount;
  final bool isFeatured;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'type': type.value,
    'url': url,
    'thumbnailUrl': thumbnailUrl,
    'content': content,
    'authorId': authorId,
    'authorName': authorName,
    'tags': tags,
    'category': category.value,
    'viewCount': viewCount,
    'likeCount': likeCount,
    'isFeatured': isFeatured,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  ResourceModel copyWith({
    String? id,
    String? title,
    String? description,
    ResourceType? type,
    String? url,
    String? thumbnailUrl,
    String? content,
    String? authorId,
    String? authorName,
    List<String>? tags,
    ResourceCategory? category,
    int? viewCount,
    int? likeCount,
    bool? isFeatured,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ResourceModel(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    type: type ?? this.type,
    url: url ?? this.url,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    content: content ?? this.content,
    authorId: authorId ?? this.authorId,
    authorName: authorName ?? this.authorName,
    tags: tags ?? this.tags,
    category: category ?? this.category,
    viewCount: viewCount ?? this.viewCount,
    likeCount: likeCount ?? this.likeCount,
    isFeatured: isFeatured ?? this.isFeatured,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

enum ResourceType {
  article('article'),
  video('video'),
  document('document'),
  podcast('podcast'),
  course('course');

  const ResourceType(this.value);

  final String value;

  static ResourceType fromString(String value) => ResourceType.values
      .firstWhere((t) => t.value == value, orElse: () => ResourceType.article);
}

enum ResourceCategory {
  general('general'),
  academic('academic'),
  leadership('leadership'),
  career('career'),
  wellness('wellness'),
  skills('skills');

  const ResourceCategory(this.value);

  final String value;

  static ResourceCategory fromString(String value) =>
      ResourceCategory.values.firstWhere(
        (c) => c.value == value,
        orElse: () => ResourceCategory.general,
      );
}
