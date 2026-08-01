/// Generic paginated result wrapper
///
/// Matches the Django REST Framework pagination format:
/// ```json
/// { "count": 42, "next": "...?page=2", "previous": null, "results": [...] }
/// ```
class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    required this.totalCount,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  /// Parse a paginated JSON response using a custom item parser
  factory PaginatedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final results = (json['results'] as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedResult(
      items: results,
      totalCount: json['count'] as int? ?? results.length,
      hasNextPage: json['next'] != null,
      hasPreviousPage: json['previous'] != null,
    );
  }

  /// List of items on the current page
  final List<T> items;

  /// Total count across all pages
  final int totalCount;

  /// Whether there's a next page
  final bool hasNextPage;

  /// Whether there's a previous page
  final bool hasPreviousPage;

  /// Whether the result set is empty
  bool get isEmpty => items.isEmpty;

  /// Whether the result set is not empty
  bool get isNotEmpty => items.isNotEmpty;
}
