/// Pagination metadata matching `PaginationMeta` in `openapi.yaml` (v0.2.0).
class PaginationMeta {
  const PaginationMeta({
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  bool get hasNextPage => page + 1 < totalPages;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: json['page'] as int,
      size: json['size'] as int,
      totalElements: json['totalElements'] as int,
      totalPages: json['totalPages'] as int,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'page': page,
        'size': size,
        'totalElements': totalElements,
        'totalPages': totalPages,
      };
}

/// Standard success response wrapper matching `openapi.yaml` (v0.2.0):
/// `{ success, message, data, meta }`.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    required this.data,
    this.meta,
  });

  final bool success;
  final String message;
  final T data;
  final PaginationMeta? meta;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? rawData) fromData,
  ) {
    final rawMeta = json['meta'];
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: fromData(json['data']),
      meta: rawMeta is Map<String, dynamic>
          ? PaginationMeta.fromJson(rawMeta)
          : null,
    );
  }
}
